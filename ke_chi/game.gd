extends Control
## Màn chơi: thanh trên (về menu, số màn, xu), bàn chơi, thanh dưới (hoàn tác, chơi lại,
## gợi ý, thêm trục), hộp thoại và lớp chặn bấm khi quảng cáo chạy.

signal _popup_chosen(id: String)
signal level_won(level: int)

const HINT_COST := 30
const TUBE_COST := 100
const UNDOS_PER_LEVEL := 5
const HINT_BUDGET := 6000

var level := 1
var puzzle: Puzzle
var original: Puzzle
var history: Array[Puzzle] = []
var undos_left := UNDOS_PER_LEVEL
var extra_used := false
var won := false
var tutorial := false        ## màn 1 lần đầu: tay chỉ từng nước
var _solution: Array = []
var popup_buttons := {}      ## id -> Button của hộp thoại đang mở (để kiểm tra bấm được)

var board: Board
var _level_label: Label
var _coins_label: Label
var _outfit_label: Label
var _undo_btn: Button
var _overlay: Control
var _ad_blocker: ColorRect
var _toast: Label
var _popup: Control


func _ready() -> void:
	_build()
	SaveGame.coins_changed.connect(func(_v): _refresh())
	Lang.changed.connect(_refresh)
	Ads.ad_requested.connect(func(): _ad_blocker.visible = true)
	Ads.ad_finished.connect(func(): _ad_blocker.visible = false)
	Audio.suspend_music(true)
	Music.play("game")
	start_level(SaveGame.level)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if Progress.in_tet(Progress.today()):
		var deco := TetDeco.new()
		deco.lantern_x = [0.2, 0.72]
		add_child(deco)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	margin.add_theme_constant_override("margin_top", 64)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	margin.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	col.add_child(top)
	var menu_btn := UiKit.button("‹", UiKit.WOOD, 56)
	menu_btn.custom_minimum_size = Vector2(110, 100)
	menu_btn.pressed.connect(_to_menu)
	top.add_child(menu_btn)
	_level_label = UiKit.label("", 56)
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_level_label)
	_coins_label = UiKit.label("", 46, UiKit.WOOD_DARK)
	_coins_label.custom_minimum_size = Vector2(220, 0)
	top.add_child(_coins_label)

	_outfit_label = UiKit.label("", 34, UiKit.WOOD_DARK)
	col.add_child(_outfit_label)

	board = Board.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.move_requested.connect(apply_move)
	col.add_child(board)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	col.add_child(bottom)
	_undo_btn = _bar_button(bottom, "", _on_undo)
	_bar_button(bottom, "restart", _on_restart)
	_bar_button(bottom, "hint", _on_hint)
	_bar_button(bottom, "add_tube", _on_add_tube)

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_toast = UiKit.label("", 40, Color.WHITE)
	_toast.add_theme_stylebox_override("normal", UiKit.box(Color(UiKit.INK, 0.9)))
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.position.y -= 260
	_toast.visible = false
	_overlay.add_child(_toast)
	_ad_blocker = ColorRect.new()
	_ad_blocker.color = Color(0, 0, 0, 0.55)
	_ad_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ad_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_ad_blocker.visible = false
	add_child(_ad_blocker)


func _bar_button(parent: Control, key: String, cb: Callable) -> Button:
	var b := UiKit.button("", UiKit.WOOD, 34)
	b.set_meta("key", key)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 120)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh() -> void:
	_level_label.text = Lang.t("level", [level])
	_coins_label.text = "● %d" % SaveGame.coins
	_undo_btn.text = "%s (%d)" % [Lang.t("undo"), undos_left]
	for b in _undo_btn.get_parent().get_children():
		var key: String = b.get_meta("key", "")
		if key != "":
			b.text = Lang.t(key)
	var part := ((level - 1) % 5) + 1
	var outfit := Lang.pick(Lang.OUTFITS[((level - 1) / 5) % Lang.OUTFITS.size()])
	_outfit_label.text = Lang.t("outfit", [part - 1, outfit])


func start_level(n: int) -> void:
	level = n
	original = LevelGen.generate(n)
	puzzle = original.clone()
	history.clear()
	undos_left = UNDOS_PER_LEVEL
	extra_used = false
	won = false
	board.set_puzzle(puzzle)
	board.symbols = bool(SaveGame.data.get("symbols", false))
	tutorial = n == 1 and not bool(SaveGame.data.get("tutorial_done", false))
	_update_guide()
	_close_popup()
	_refresh()
	Ads.level_started()
	Ads.gameplay(true)


## Nút Quay lại của Android (SceneRouter gọi): đang mở bảng thì chọn nút huỷ (hoặc sang màn ở
## bảng thắng), đang chơi thì về menu Kệ chỉ.
func go_back() -> void:
	if not is_inside_tree() or Ads.showing:
		return
	if not popup_buttons.is_empty():
		for id in ["cancel", "next"]:
			if popup_buttons.has(id):
				popup_buttons[id].pressed.emit()
				return
		return
	_to_menu()


func _to_menu() -> void:
	Ads.gameplay(false)
	SceneRouter.go("res://ke_chi/menu.tscn")


## Hướng dẫn: tính lời giải từ trạng thái hiện tại và sáng nước đi đầu tiên.
func _update_guide() -> void:
	board.guide = []
	if not tutorial or puzzle.is_solved():
		return
	var sol: Variant = Solver.solve(puzzle, HINT_BUDGET)
	if sol != null and not (sol as Array).is_empty():
		board.guide = [sol[0][0], sol[0][1]]


func _process(_delta: float) -> void:
	if tutorial and not won and _outfit_label:
		if board.guide.is_empty():
			_outfit_label.text = Lang.t("tut_more")
		else:
			_outfit_label.text = Lang.t("tut_pick") if board.selected == -1 else Lang.t("tut_drop")


func apply_move(a: int, b: int) -> void:
	if won or Ads.showing:
		return
	var before := puzzle.clone()
	var n := puzzle.move(a, b)
	if n == 0:
		return
	history.append(before)
	Sfx.play("drop")
	board.animate_move(a, b, n)
	if puzzle.is_tube_done(b):
		Sfx.play("done")
	if tutorial:
		_update_guide()
	if puzzle.is_solved():
		_on_solved()
	elif not puzzle.has_useful_move():
		toast(Lang.t("stuck"))


func _on_solved() -> void:
	won = true
	var lv := level
	var reward := 10 + lv / 5
	var day := Progress.today()
	var tet_bonus := Progress.tet_bonus(reward) if Progress.in_tet(day) else 0
	var tet_got := SaveGame.record_tet_win(day)
	reward += tet_bonus
	SaveGame.data["levels_played"] = int(SaveGame.data["levels_played"]) + 1
	SaveGame.level = lv + 1
	SaveGame.coins += reward
	var daily_done: Array = Daily.note_ke_chi_win()
	var rare: Dictionary = GameState.add_rare_spool()
	Ads.gameplay(false)
	Sfx.play("win")
	if tutorial:
		tutorial = false
		board.guide = []
		SaveGame.data["tutorial_done"] = true
		SaveGame.save_data()
	if board.animate:
		Confetti.burst(_overlay)
	level_won.emit(lv)
	if board.animate:
		await get_tree().create_timer(0.6).timeout
	var part := ((lv - 1) % 5) + 1
	if part == 5:
		Portal.happytime()
	var outfit := Lang.pick(Lang.OUTFITS[((lv - 1) / 5) % Lang.OUTFITS.size()])
	var cat := Lang.pick(Lang.CATS[((lv - 1) / 5) % Lang.CATS.size()])
	var body := Lang.t("reward", [reward]) + "\n"
	body += Lang.t("outfit_done", [outfit, cat]) if part == 5 else Lang.t("outfit", [part, outfit])
	if tet_bonus > 0:
		body += "\n" + Lang.t("tet_bonus", [tet_bonus])
	if tet_got:
		body += "\n" + Lang.t("tet_got")
	if not rare.is_empty():
		if bool(rare["opened"]):
			body += "\n" + Lang.t("rare_open", [rare["name"]])
		else:
			body += "\n" + Lang.t("rare_spool", [rare["name"], int(rare["count"]), int(rare["need"])])
	for task_text: String in daily_done:
		body += "\n" + Lang.t("daily_done", [task_text])
	var opts := [ad_option("x3", "claim_x3"), ["next", Lang.t("next"), UiKit.ACCENT]]
	var choice := await choose(Lang.t("win"), body, opts)
	if choice == "x3":
		if await Ads.rewarded("win_x3"):
			SaveGame.coins += reward * 2
			Sfx.play("coin")
		else:
			toast(Lang.t("ad_failed"))
	await Ads.after_level(lv)
	start_level(lv + 1)


func _on_undo() -> void:
	if won or history.is_empty() or board.is_busy():
		Sfx.play("error")
		return
	if undos_left <= 0:
		var c := await choose(Lang.t("undo_title"), "", [ad_option("ad", "watch_ad"), ["cancel", Lang.t("cancel"), UiKit.WOOD]])
		if c != "ad":
			return
		if not await Ads.rewarded("undo"):
			toast(Lang.t("ad_failed"))
			return
		undos_left += UNDOS_PER_LEVEL
	undos_left -= 1
	puzzle = history.pop_back()
	board.set_puzzle(puzzle)
	_update_guide()
	_refresh()


func _on_restart() -> void:
	if won or board.is_busy():
		return
	puzzle = original.clone()
	history.clear()
	extra_used = false
	undos_left = UNDOS_PER_LEVEL
	board.set_puzzle(puzzle)
	_update_guide()
	_refresh()


func _on_hint() -> void:
	if won or board.is_busy():
		return
	if not await _pay(Lang.t("hint_title"), HINT_COST, "hint"):
		return
	var sol: Variant = Solver.solve(puzzle, HINT_BUDGET)
	if sol == null or (sol as Array).is_empty():
		toast(Lang.t("no_hint"))
		return
	board.show_hint(sol[0][0], sol[0][1])


func _on_add_tube() -> void:
	if won or board.is_busy():
		return
	if extra_used:
		toast(Lang.t("tube_used"))
		return
	if not await _pay(Lang.t("tube_title"), TUBE_COST, "add_tube"):
		return
	extra_used = true
	puzzle.add_tube()
	for h in history:
		h.add_tube()
	board.set_puzzle(puzzle)
	_update_guide()


## Hỏi người chơi trả bằng quảng cáo hay xu. Trả true nếu đã trả xong.
func _pay(title: String, cost: int, placement: String) -> bool:
	var c := await choose(title, "", [
		ad_option("ad", "watch_ad"),
		["coins", Lang.t("use_coins", [cost]), UiKit.ACCENT],
		["cancel", Lang.t("cancel"), UiKit.WOOD],
	])
	match c:
		"ad":
			if await Ads.rewarded(placement):
				return true
			toast(Lang.t("ad_failed"))
		"coins":
			if SaveGame.spend(cost):
				Sfx.play("coin")
				return true
			toast(Lang.t("no_coins"))
	return false


## Hộp thoại có các lựa chọn [[id, chữ, màu], ...]; trả id được bấm.
## Lựa chọn xem quảng cáo trong bảng hỏi. Có trình chặn quảng cáo thì nút hiện chữ giải thích
## và không bấm được (CrazyGames yêu cầu người chặn quảng cáo vẫn chơi được, không có nút chết).
func ad_option(id: String, key: String) -> Array:
	if Ads.can_offer():
		return [id, Lang.t(key), UiKit.GOLD]
	return [id, Lang.t("ad_blocked"), UiKit.WOOD, true]


func choose(title: String, body: String, options: Array) -> String:
	_close_popup()
	_popup = ColorRect.new()
	(_popup as ColorRect).color = Color(0, 0, 0, 0.45)
	_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(_popup)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM, 40))
	panel.custom_minimum_size = Vector2(820, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_popup.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	panel.add_child(box)
	box.add_child(UiKit.label(title, 60))
	if body != "":
		box.add_child(UiKit.label(body, 40, UiKit.WOOD_DARK))
	popup_buttons = {}
	for o in options:
		var b := UiKit.button(o[1], o[2], 42)
		b.custom_minimum_size = Vector2(0, 120)
		var id: String = o[0]
		b.disabled = o.size() > 3 and bool(o[3])
		b.pressed.connect(func(): _popup_chosen.emit(id))
		box.add_child(b)
		popup_buttons[id] = b
	var chosen: String = await _popup_chosen
	_close_popup()
	return chosen


func _close_popup() -> void:
	if _popup and is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null
	popup_buttons = {}


func toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.reset_size()
	_toast.position.x = (size.x - _toast.size.x) / 2.0
	if is_inside_tree():
		var tw := create_tween()
		_toast.modulate.a = 1.0
		tw.tween_interval(1.8)
		tw.tween_property(_toast, "modulate:a", 0.0, 0.4)
		tw.tween_callback(func(): _toast.visible = false)
