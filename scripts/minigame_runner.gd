extends Control
## Chạy lần lượt 3 mini-game Đo → Cắt → May, hiện điểm giữa các bước,
## rồi sang phòng thử đồ. Nút "Bỏ qua" bỏ mini-game đang chơi (đơn này tối đa 2 sao).
## Từ ngày thứ 2 (trừ chế độ Thư thả), bước dưới GameState.fail_score() là chưa đạt: được làm lại
## miễn phí vài lần mỗi ngày, hết thì xem quảng cáo để làm lại, hoặc giữ điểm và đi tiếp.

const STEPS: Array[Dictionary] = [
	{"id": "measure", "name": "Đo người", "scene": "res://scenes/minigames/measure.tscn"},
	{"id": "cut", "name": "Cắt vải", "scene": "res://scenes/minigames/cut.tscn"},
	{"id": "sew", "name": "May", "scene": "res://scenes/minigames/sew.tscn"},
]

var _step := 0
var _host: Control
var _title: Label
var _game: Minigame
var _skip_button: Button
## Nút ?: dừng bước đang chơi, ông chủ nhắc lại cách chơi bước này.
var help_button: Button


func _ready() -> void:
	if not GameState.has_open_order() or (GameState.order.get("choice", {}) as Dictionary).is_empty():
		GameState.ensure_demo_order()
	UI.background(self, UI.BG)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bar_margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		bar_margin.add_theme_constant_override(side, 24)
	col.add_child(bar_margin)
	var bar := UI.hbox(20)
	bar_margin.add_child(bar)
	_title = UI.label("", 46, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_title)
	help_button = UI.button("", UI.BLUE, 40, 120)
	help_button.custom_minimum_size = Vector2(120, 120)
	var q := Icon.new("help", 80)
	q.position = Vector2(20, 18)
	help_button.add_child(q)
	help_button.pressed.connect(show_help)
	bar.add_child(help_button)
	_skip_button = UI.button("Bỏ qua", UI.GREY, 44, 120)
	_skip_button.custom_minimum_size = Vector2(240, 120)
	_skip_button.pressed.connect(_skip)
	bar.add_child(_skip_button)

	_host = Control.new()
	_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_host.clip_contents = true
	col.add_child(_host)
	_start_step()


func _start_step() -> void:
	if is_instance_valid(_game):
		_game.queue_free()
		_game = null
	if _step >= STEPS.size():
		SceneRouter.go("res://scenes/fitting_room.tscn")
		return
	var step: Dictionary = STEPS[_step]
	_title.text = "Bước %d/%d: %s" % [_step + 1, STEPS.size(), str(step["name"])]
	var scene := load(str(step["scene"])) as PackedScene
	_game = scene.instantiate() as Minigame
	_game.setup(GameState.minigame_params())
	# Lượt đầu: mini-game đứng yên cho ông chủ giải thích cách chơi, xong mới chạy.
	var explain := GameState.tutorial_wants(str(step["id"]))
	if explain:
		_game.process_mode = Node.PROCESS_MODE_DISABLED
	_game.finished.connect(_on_finished)
	_host.add_child(_game)
	_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if explain:
		Tutorial.run(self, str(step["id"]), {"skip": _skip_button}, _resume_game)


func show_help() -> void:
	if not is_instance_valid(_game) or _game.process_mode == Node.PROCESS_MODE_DISABLED:
		return
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	Tutorial.replay(self, str(STEPS[_step]["id"]), {"skip": _skip_button}, _resume_game)


func _resume_game() -> void:
	if is_instance_valid(_game):
		_game.process_mode = Node.PROCESS_MODE_INHERIT


func _on_finished(score: int) -> void:
	var step: Dictionary = STEPS[_step]
	GameState.set_minigame_score(str(step["id"]), score)
	var last := _step == STEPS.size() - 1
	var next_text := "Thử đồ thôi!" if last else "Tiếp"
	var fail := GameState.fail_score()
	if fail >= 0 and score < fail:
		_offer_retry(step, score, next_text)
		return
	Dialog.open(self, "%s: %d điểm" % [str(step["name"]), score], UI.score_word(score), [
		{"text": next_text, "color": UI.ROSE, "action": _advance},
	])
	if score >= 90:
		UI.sparkle(self, Vector2(size.x / 2.0, size.y * 0.35), Color("#ffd54a"), 44)


## Bước chưa đạt: làm lại (miễn phí hoặc xem quảng cáo) hay giữ điểm.
func _offer_retry(step: Dictionary, score: int, next_text: String) -> void:
	var free := GameState.free_retries_left()
	var body := "Chưa đạt (cần %d điểm). Khách sẽ không vui nếu đồ may ẩu." % GameState.fail_score()
	var buttons: Array = []
	if free > 0:
		body += "\nHôm nay còn %d lượt làm lại miễn phí." % free
		buttons.append({"text": "Làm lại (miễn phí)", "color": UI.GREEN, "action": _retry_free})
	elif GameState.retry_tickets() > 0:
		body += "\nCòn %d phiếu làm lại (từ trò Tìm đồ thất lạc)." % GameState.retry_tickets()
		buttons.append({"text": "Làm lại (dùng 1 phiếu)", "color": UI.GREEN, "action": _retry_ticket})
	elif Ads.can_offer():
		buttons.append({"text": "Xem quảng cáo để làm lại", "color": UI.GOLD, "action": _retry_ad})
	else:
		body += "\nHết lượt làm lại hôm nay."
	buttons.append({"text": "Giữ điểm, " + next_text.to_lower(), "color": UI.GREY, "action": _advance})
	Dialog.open(self, "%s: %d điểm" % [str(step["name"]), score], body, buttons)


func _retry_free() -> void:
	if GameState.use_free_retry():
		_start_step()
	else:
		_advance()


func _retry_ticket() -> void:
	if GameState.add_retry_tickets(-1) < 0:
		_start_step()
	else:
		_advance()


func _retry_ad() -> void:
	var ok: bool = await Ads.rewarded("retry_step")
	if not is_inside_tree():
		return
	if ok:
		_start_step()
	else:
		UI.toast(self, "Quảng cáo chưa xem xong, giữ điểm cũ")
		_advance()


func _advance() -> void:
	_step += 1
	_start_step()


func _skip() -> void:
	if _step >= STEPS.size():
		return
	var step: Dictionary = STEPS[_step]
	GameState.set_minigame_score(str(step["id"]), -1)
	UI.toast(self, "Đã bỏ qua: đơn này được tối đa 2 sao")
	_advance()


func go_back() -> void:
	Dialog.open(self, "Bỏ dở đơn may?", "Khách vẫn đang chờ ở tiệm.", [
		{"text": "Về tiệm", "color": UI.ROSE, "action": func() -> void: SceneRouter.go("res://scenes/shop.tscn")},
		{"text": "May tiếp", "color": UI.GREY},
	])
