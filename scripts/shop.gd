extends Control
## Màn hình tiệm: khách bước vào, nói yêu cầu, người chơi bấm "Nhận đơn".
## Hết 5 khách thì hiện tổng kết ngày.

var _stage: Control
var _counter: Control
var _boss: CatFigure
var _customer: CatFigure
var _bubble: PanelContainer
var _bubble_label: Label
var _take: Button
var _progress: Label
var _chapter_title: Label
var _chapter_goal: Label
var _chapter_bar: ProgressBar
var _daily_button: Button
## Mèo hiếm đang ghé (để kiểm tra), "" nếu không.
var visitor_id: String = ""


func _ready() -> void:
	UI.background(self, UI.BG)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		top.add_theme_constant_override(side, 24)
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 14)
	top.add_child(top_box)
	top_box.add_child(Hud.new())
	top_box.add_child(_build_chapter_banner())
	col.add_child(top)

	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	_stage.resized.connect(_layout)
	col.add_child(_stage)

	_boss = CatFigure.new()
	_boss.setup_cat(str(Data.owner_cat.get("id", "ong_chu")), false)
	_boss.garment_shape = "apron"
	_boss.garment_color = UI.PINK
	_stage.add_child(_boss)
	_counter = Control.new()
	_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counter.draw.connect(_draw_counter)
	_stage.add_child(_counter)
	_customer = CatFigure.new()
	_customer.visible = false
	_stage.add_child(_customer)
	_bubble = UI.panel(Color.WHITE, 40, 5, UI.PINK)
	_bubble_label = UI.label("", 44, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_bubble.add_child(_bubble_label)
	_bubble.visible = false
	_stage.add_child(_bubble)

	var bottom_margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		bottom_margin.add_theme_constant_override(side, 36)
	col.add_child(bottom_margin)
	var bottom := VBoxContainer.new()
	bottom.add_theme_constant_override("separation", 20)
	bottom_margin.add_child(bottom)
	_progress = UI.label("", 42, UI.TEXT)
	bottom.add_child(_progress)
	_take = UI.button("Nhận đơn", UI.GREEN, 60, 150)
	_take.disabled = true
	_take.pressed.connect(_on_take)
	bottom.add_child(_take)
	var row := UI.hbox(20)
	_daily_button = UI.button("Việc hôm nay", UI.BLUE, 42)
	_daily_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_button.size_flags_stretch_ratio = 1.4
	_daily_button.pressed.connect(func() -> void: DailyPanel.open(self))
	row.add_child(_daily_button)
	var up := UI.button("Nâng cấp", UI.GOLD, 42)
	up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up.pressed.connect(func() -> void: SceneRouter.go("res://scenes/upgrades.tscn"))
	row.add_child(up)
	var menu := UI.button("Menu", UI.GREY, 42)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.size_flags_stretch_ratio = 0.8
	menu.pressed.connect(go_back)
	row.add_child(menu)
	bottom.add_child(row)
	Daily.updated.connect(_refresh_daily_button)
	Stamps.updated.connect(_refresh_daily_button)
	Story.progressed.connect(_refresh_banner)
	_refresh_daily_button()

	await get_tree().process_frame
	_layout()
	_next()


func _floor_y() -> float:
	return _stage.size.y * 0.74


func _layout() -> void:
	var fy := _floor_y()
	var h := minf(_stage.size.y * 0.62, 720.0)
	_boss.size = Vector2(h * 0.55, h)
	_boss.position = Vector2(60, fy - h * 0.62 - 130.0)
	_counter.position = Vector2.ZERO
	_counter.size = _stage.size
	_customer.size = Vector2(h * 0.58, h)
	if not _customer.visible:
		_customer.position = Vector2(_stage.size.x + 40, fy + 90 - h)
	_bubble.position = Vector2(420, 170)
	_bubble.size = Vector2(620, 0)
	_bubble_label.custom_minimum_size = Vector2(560, 0)
	_stage.queue_redraw()
	_counter.queue_redraw()


func _customer_target_x() -> float:
	return _stage.size.x - _customer.size.x - 90


func _next() -> void:
	_refresh_banner()
	_progress.text = "Ngày %d · Khách %d/%d" % [GameState.day, mini(GameState.served_today + 1, GameState.CUSTOMERS_PER_DAY), GameState.CUSTOMERS_PER_DAY]
	# Xong chương: chiếu đoạn kết trước (kể cả khi vừa hết ngày).
	if Story.has_pending("outro"):
		StoryScene.play(self, Story.pop_pending("outro"), _next)
		return
	# Khách quen vừa lên tim: kể chuyện riêng.
	if Friends.has_pending():
		StoryScene.play(self, Friends.pop_pending(), _next)
		return
	# Dịp Tết: lì xì mỗi ngày một lần.
	if Events.lixi_ready():
		_show_lixi()
		return
	if GameState.day_finished():
		_show_day_summary()
		return
	if GameState.coupon_popup_pending:
		_show_coupon_popup()
		return
	# Chương mới: chiếu đoạn mở đầu ngay trước khi khách chính của chương bước vào.
	if Story.has_pending("intro") and not GameState.has_open_order():
		StoryScene.play(self, Story.pop_pending("intro"), _next)
		return
	# Mèo hiếm: mỗi ngày tung một lần trước khách đầu tiên, ghé chơi nếu tiệm bày đúng đồ nó thích.
	if not GameState.has_open_order() and GameState.served_today == 0:
		var vid := Visitors.roll_today(_decor())
		if vid != "":
			_visitor_enters(vid)
			return
	if not GameState.has_open_order():
		GameState.new_order()
	_customer_enters()


## Mèo hiếm bước vào, chào một câu, để lại quà rồi đi.
func _visitor_enters(id: String) -> void:
	var v: Dictionary = Visitors.info(id)
	visitor_id = id
	_customer.setup_cat(id, true)
	_customer.wear("", Color.WHITE)
	_customer.position = Vector2(_stage.size.x + 40, _floor_y() + 90 - _customer.size.y)
	_customer.visible = true
	_bubble.visible = false
	_take.disabled = true
	Audio.play("bell")
	var t := create_tween()
	t.tween_property(_customer, "position:x", _customer_target_x(), 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		_bubble_label.text = "Mèo hiếm ghé chơi!\n%s: “%s”" % [str(v.get("name", "")), str(v.get("line", ""))]
		_bubble.visible = true
		_customer.set_mood("happy")
		_customer.bounce())
	t.tween_interval(1.4)
	t.tween_callback(_visitor_gift.bind(id))


func _visitor_gift(id: String) -> void:
	if not is_inside_tree():
		return
	var v: Dictionary = Visitors.info(id)
	var got := Visitors.welcome(id)
	Audio.play("confetti" if bool(got.get("first", false)) else "coin")
	var vname := str(v.get("name", ""))
	var body := ""
	if bool(got.get("first", false)):
		UI.sparkle(_stage, _customer.position + _customer.size * Vector2(0.5, 0.3))
		body = "%s để lại quà: +%d xu.\nKỷ vật: %s.\nĐã ghi vào Sổ sưu tập (%d/%d)." % [vname, int(got.get("coins", 0)), str(got.get("memento", "")), Visitors.met_count(), Visitors.total()]
	else:
		body = "%s lại ghé chơi, để lại %d xu." % [vname, int(got.get("coins", 0))]
	Dialog.open(self, "Gặp %s!" % vname if bool(got.get("first", false)) else "Khách hiếm ghé chơi", body, [
		{"text": "Cảm ơn!", "color": UI.ROSE, "action": _visitor_leaves},
	])


func _visitor_leaves() -> void:
	_bubble.visible = false
	visitor_id = ""
	var t := create_tween()
	t.tween_property(_customer, "position:x", _stage.size.x + 40, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_customer.visible = false
		_customer.set_mood("")
		_next())


func _customer_enters() -> void:
	var order: Dictionary = GameState.order
	var info: Dictionary = Data.customer(str(order["customer"]))
	var req: Dictionary = order["request"]
	_customer.setup_cat(str(info.get("id", "")), true)
	_customer.position = Vector2(_stage.size.x + 40, _floor_y() + 90 - _customer.size.y)
	_customer.visible = true
	_bubble.visible = false
	_take.disabled = true
	var walk := maxf(0.5, 1.2 - 0.2 * GameState.upgrade_level("bien_hieu"))
	Audio.play("bell")
	var t := create_tween()
	t.tween_property(_customer, "position:x", _customer_target_x(), walk).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var said := "%s: “%s”" % [str(info.get("name", "")), str(req.get("text", ""))]
	if bool(req.get("special", false)):
		said = "Đơn đặc biệt (+%d xu)\n%s" % [int(req.get("bonus", 0)), said]
	elif bool(req.get("event", false)):
		said = "Đơn Tết (+%d xu)\n%s" % [int(req.get("bonus", 0)), said]
	elif bool(req.get("rare", false)):
		said = "Đơn màu hiếm (+%d xu)\n%s" % [int(req.get("bonus", 0)), said]
	elif GameState.is_rush():
		said = "Đơn gấp: ít thời gian hơn, được 2 sao trở lên thì thưởng thêm xu\n%s" % said
	t.tween_callback(_say.bind(said))


func _say(text: String) -> void:
	_bubble_label.text = text
	_bubble.visible = true
	_bubble.scale = Vector2(0.6, 0.6)
	_bubble.pivot_offset = Vector2(_bubble.size.x * 0.7, _bubble.size.y)
	create_tween().tween_property(_bubble, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_customer.bounce()
	_take.disabled = false
	if GameState.tutorial_wants("shop"):
		await get_tree().create_timer(0.35).timeout
		Tutorial.run(self, "shop", {"bubble": _bubble, "take": _take})
	elif GameState.tutorial_done:
		# Lần đầu gặp luật mới: ông chủ nói một lần.
		var guide := ""
		if GameState.is_rush():
			guide = "rush"
		elif GameState.strict():
			guide = "hard_start"
		if guide != "" and GameState.guide_wants(guide):
			await get_tree().create_timer(0.35).timeout
			if is_inside_tree():
				Tutorial.once(self, guide, {"bubble": _bubble, "take": _take})


func _on_take() -> void:
	SceneRouter.go("res://scenes/order_select.tscn")


func _show_day_summary() -> void:
	var body := "Hôm nay tiệm kiếm được %d xu và %d sao." % [GameState.day_coins, GameState.day_stars]
	var tomorrow := GameState.customers_unlocking_on(GameState.day + 1)
	for c: Dictionary in tomorrow:
		body += "\nNgày mai %s sẽ ghé tiệm!" % str(c.get("name", ""))
	if GameState.max_request_level(GameState.day + 1) > GameState.max_request_level():
		body += "\nTừ ngày mai khách sẽ nói gợi ý (ví dụ \"vải cho ấm\" là len), đọc kỹ nhé!"
	if not GameState.relaxed:
		var next_day := GameState.day + 1
		if next_day == int(GameState.diff("from_day", 2)):
			body += "\nTừ ngày mai khách khó tính hơn: may ẩu là khách bỏ về đấy!"
		if next_day == int(GameState.diff_group("rush").get("from_day", 4)):
			body += "\nTừ ngày mai có đơn gấp: ít thời gian hơn nhưng được thưởng thêm xu."
	var buttons: Array = []
	if GameState.can_double_day() and Ads.can_offer():
		buttons.append({"text": "Xem quảng cáo: nhận gấp đôi (+%d xu)" % GameState.day_coins, "color": UI.GREEN, "action": _double_day_coins})
	buttons.append({"text": "Nâng cấp tiệm", "color": UI.GOLD, "action": func() -> void: SceneRouter.go("res://scenes/upgrades.tscn")})
	buttons.append({"text": "Sang ngày mới", "color": UI.ROSE, "action": _start_new_day})
	Dialog.open(self, "Hết ngày %d!" % GameState.day, body, buttons)


func _double_day_coins() -> void:
	var ok: bool = await Ads.rewarded("double_day")
	if not is_inside_tree():
		return
	if ok:
		var added := GameState.double_day_coins()
		if added > 0:
			Audio.play("coin")
			UI.toast(self, "Nhận thêm %d xu!" % added)
	else:
		UI.toast(self, "Quảng cáo chưa xem xong")
	_show_day_summary()


func _start_new_day() -> void:
	GameState.start_new_day()
	_next()


func _show_coupon_popup() -> void:
	Audio.play("confetti")
	Dialog.open(self, "Chúc mừng!", "Ông chủ đã có %d khách khen 3 sao. Tiệm thật tặng bạn quà:" % GameState.three_star_count, [
		{"text": "Tuyệt!", "color": UI.ROSE, "action": _after_coupon},
	], UI.coupon_card())


func _show_lixi() -> void:
	var ev := Events.active()
	var amount := Events.claim_lixi()
	Audio.play("confetti")
	var body := "Ông chủ lì xì thợ phụ %d xu lấy may đầu năm.\n%s" % [amount, str(ev.get("greeting", "")) % int(ev.get("bonus", 0))]
	Dialog.open(self, "Chúc mừng năm mới!", body, [
		{"text": "Cảm ơn ông chủ!", "color": UI.ROSE, "action": _next},
	])


func _after_coupon() -> void:
	GameState.mark_coupon_seen()
	_next()


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")


# ---------- Thanh chương truyện & nút việc hôm nay ----------

## Khung nhỏ dưới thanh xu/sao: tên chương, mục tiêu, thanh tiến độ. Chạm để mở Sổ truyện.
func _build_chapter_banner() -> PanelContainer:
	var p := UI.panel(Color(1, 1, 1, 0.8), 32, 4, UI.GOLD)
	var st := p.get_theme_stylebox("panel") as StyleBoxFlat
	st.content_margin_top = 14.0
	st.content_margin_bottom = 16.0
	p.gui_input.connect(func(e: InputEvent) -> void:
		if Minigame.pointer_pressed(e):
			SceneRouter.go("res://scenes/story_book.tscn"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	_chapter_title = UI.label("", 38, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT)
	_chapter_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_chapter_title)
	_chapter_goal = UI.label("", 36, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_chapter_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_chapter_goal)
	_chapter_bar = ProgressBar.new()
	_chapter_bar.show_percentage = false
	_chapter_bar.max_value = 1.0
	_chapter_bar.custom_minimum_size = Vector2(0, 22)
	_chapter_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_bar.add_theme_stylebox_override("background", _bar_style(UI.BG_DEEP))
	_chapter_bar.add_theme_stylebox_override("fill", _bar_style(UI.GREEN))
	v.add_child(_chapter_bar)
	return p


static func _bar_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(11)
	return s


func _refresh_banner() -> void:
	if _chapter_title == null:
		return
	if Story.all_done():
		_chapter_title.text = "Tiệm đã có Biển Vàng!"
		_chapter_goal.text = "Đã xong cả %d chương. Chạm để xem lại truyện." % Story.chapter_count()
		_chapter_bar.visible = false
		if _stage != null:
			_stage.queue_redraw()
		return
	var ch := Story.current_chapter()
	_chapter_title.text = "Chương %d · %s" % [Story.chapter_index() + 1, str(ch.get("title", ""))]
	_chapter_goal.text = " · ".join(Story.goal_lines())
	_chapter_bar.visible = true
	_chapter_bar.value = Story.chapter_ratio()


func _refresh_daily_button() -> void:
	var waiting := Daily.ready_count() + Stamps.ready_count()
	_daily_button.text = "Việc hôm nay (%d)" % waiting if waiting > 0 else "Việc hôm nay"


# ---------- Vẽ khung cảnh tiệm (ảnh tạm) ----------
# Có ảnh assets/backgrounds/shop.png thì vẽ ảnh đó thay cho hình vẽ tạm.

func _draw_stage() -> void:
	var s := _stage.size
	var fy := _floor_y()
	var bg_path := "res://assets/backgrounds/shop.png"
	if ResourceLoader.exists(bg_path):
		var tex := load(bg_path) as Texture2D
		_stage.draw_texture_rect(tex, Rect2(Vector2.ZERO, s), false)
		return
	ShopArt.draw_room(_stage, s, fy, get_theme_default_font(), _decor())


func _draw_counter() -> void:
	ShopArt.draw_counter(_counter, _floor_y(), _counter.size.y, _decor())


## Đồ trang trí đang bày trong tiệm: đồ đã mua, đồ Tết treo miễn phí, Biển Vàng khi xong truyện.
func _decor() -> Array:
	var list: Array = GameState.shown_decor()
	for id: String in Events.decor():
		if not list.has(id):
			list.append(id)
	if Story.all_done():
		list.append("bien_vang")
	return list
