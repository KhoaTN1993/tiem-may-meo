extends Control
## Phòng thử đồ: khách mặc bộ vừa may trước gương vàng, xoay người, sao rơi,
## khen theo số sao, 3 sao có pháo giấy. Có nút chụp ảnh.
## Dưới gương có "Phiếu may": chọn đúng/sai từng thứ, điểm từng mini-game, số xu nhận.
## Đồ may quá ẩu (result.left) thì khách bỏ về: 0 sao, 0 xu, được xin may lại một lần bằng quảng cáo.

const RECEIPT_FONT := 40

var _result: Dictionary = {}
var _cat: CatFigure
var _praise: Label
var _coins: Label
var _receipt: PanelContainer
## Khung chứa câu khen + phiếu may, tự xếp theo chiều cao chữ.
var _info: VBoxContainer
var _bottom: HBoxContainer
var _next: Button
var _photo: Button
var _stars: Array[Icon] = []


func _ready() -> void:
	if GameState.order.is_empty():
		GameState.ensure_demo_order()
	_result = GameState.finish_order()
	var order: Dictionary = GameState.order
	var choice: Dictionary = order.get("choice", {})

	_cat = CatFigure.new()
	_cat.setup_cat(str(order.get("customer", "bin")), true)
	_cat.wear(str(choice.get("garment", "")), Data.color_value(str(choice.get("color", ""))), str(choice.get("pattern", "")))
	_cat.fancy_buttons = int(_result.get("button_bonus", 0)) > 0
	add_child(_cat)

	for i in 3:
		var empty := Icon.new("star_empty", 150)
		add_child(empty)
		var star := Icon.new("star", 150)
		star.modulate.a = 0.0
		add_child(star)
		_stars.append(star)

	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 20)
	add_child(_info)
	_praise = UI.label("", 50, UI.TEXT)
	_info.add_child(_praise)
	_coins = UI.label("", 60, UI.GOLD.darkened(0.2))
	_receipt = _build_receipt(order)
	_receipt.modulate.a = 0.0
	_info.add_child(_receipt)

	_bottom = UI.hbox(24)
	add_child(_bottom)
	_photo = UI.button("Chụp ảnh", UI.BLUE, 48, 140)
	_photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_photo.pressed.connect(_take_photo)
	_bottom.add_child(_photo)
	_next = UI.button("Khách tiếp theo", UI.ROSE, 48, 140)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(go_back)
	_bottom.add_child(_next)
	_photo.disabled = true
	_next.disabled = true

	resized.connect(_layout)
	_layout()
	_play_sequence()


## Phiếu may: dòng xu, 3 dòng chọn đồ (đúng hay khách muốn gì), 1 dòng điểm mini-game.
func _build_receipt(order: Dictionary) -> PanelContainer:
	var req: Dictionary = order.get("request", {})
	var choice: Dictionary = order.get("choice", {})
	var scores: Dictionary = order.get("scores", {})
	var p := UI.panel(Color(1, 1, 1, 0.92), 36, 4, UI.GOLD)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	p.add_child(box)
	box.add_child(_coins)

	var kinds: Array = [
		["garment", "Loại đồ", Data.garment],
		["fabric", "Vải", Data.fabric],
		["color", "Màu", Data.color],
	]
	for k: Array in kinds:
		var key: String = k[0]
		var lookup: Callable = k[2]
		var made := str((lookup.call(str(choice.get(key, ""))) as Dictionary).get("name", "?"))
		var wanted := PackedStringArray()
		for id: String in GameState.request_options(req, key):
			wanted.append(str((lookup.call(id) as Dictionary).get("name", "?")))
		var right := GameState.request_accepts(req, key, str(choice.get(key, "")))
		var text := "%s: %s – %s" % [k[1], made, "đúng" if right else "khách muốn " + " hoặc ".join(wanted)]
		box.add_child(UI.label(text, RECEIPT_FONT, UI.GREEN.darkened(0.25) if right else UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))

	var parts := PackedStringArray()
	var skipped := false
	for step: Array in [["measure", "Đo"], ["cut", "Cắt"], ["sew", "May"]]:
		var s := int(scores.get(step[0], -1))
		if s < 0:
			skipped = true
			parts.append("%s bỏ qua" % step[1])
		else:
			parts.append("%s %d" % [step[1], s])
	box.add_child(UI.label("Điểm: " + " · ".join(parts), RECEIPT_FONT, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	if skipped:
		box.add_child(UI.label("Có bỏ qua nên đơn này tối đa 2 sao", 34, UI.GREY.darkened(0.35), HORIZONTAL_ALIGNMENT_LEFT))
	return p


func _mirror_center() -> Vector2:
	return Vector2(size.x / 2.0, size.y * 0.355)


func _mirror_radius() -> Vector2:
	return Vector2(minf(400.0, size.x * 0.4), size.y * 0.2)


func _layout() -> void:
	var mc := _mirror_center()
	var mr := _mirror_radius()
	var h := mr.y * 2.0 - 60.0
	_cat.size = Vector2(h * 0.55, h)
	_cat.position = Vector2(mc.x - _cat.size.x / 2.0, mc.y + mr.y - h - 20.0)
	_cat.pivot_offset = Vector2(_cat.size.x / 2.0, _cat.size.y / 2.0)
	var star_y := 40.0
	var idx := 0
	for child in get_children():
		if child is Icon:
			var slot := idx / 2
			(child as Icon).position = Vector2(size.x / 2.0 - 75.0 + (slot - 1) * 190.0, star_y)
			idx += 1
	# Dải chữ tên tiệm dưới gương kết thúc ở khoảng mc.y + mr.y + 80.
	_info.position = Vector2(60, mc.y + mr.y + 95)
	_info.custom_minimum_size = Vector2(size.x - 120, 0)
	_info.reset_size()
	_bottom.position = Vector2(60, size.y - 180)
	_bottom.size = Vector2(size.x - 120, 140)
	queue_redraw()


func _play_sequence() -> void:
	var got := int(_result.get("stars", 1))
	var t := create_tween()
	t.tween_interval(0.4)
	# Xoay người: lật ngang rồi quay lại
	t.tween_property(_cat, "scale:x", -1.0, 0.35)
	t.tween_property(_cat, "scale:x", 1.0, 0.35)
	t.tween_interval(0.2)
	for i in got:
		t.tween_callback(_drop_star.bind(i))
		t.tween_interval(0.45)
	t.tween_callback(_finish_sequence)


func _drop_star(i: int) -> void:
	var star := _stars[i]
	var target := star.position
	star.position = target - Vector2(0, 220)
	star.modulate.a = 1.0
	Audio.play("star")
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if is_instance_valid(star):
			UI.sparkle(self, target + star.size / 2.0, Color("#ffd54a"), 18))
	create_tween().tween_property(star, "position", target, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _finish_sequence() -> void:
	var got := int(_result.get("stars", 1))
	var left := bool(_result.get("left", false))
	var lines: Array = Data.praise.get(str(got), ["Cảm ơn ông chủ!"])
	_praise.text = "“%s”" % str(lines.pick_random())
	if left:
		_coins.text = "Khách bỏ về · 0 xu"
		_coins.add_theme_color_override("font_color", UI.ROSE)
	else:
		_coins.text = "Phiếu may · +%d xu" % int(_result.get("coins", 0))
	var extras := PackedStringArray()
	if int(_result.get("special_bonus", 0)) > 0:
		var kind := "đơn Tết" if bool(_result.get("event", false)) else ("đơn màu hiếm" if bool(_result.get("rare", false)) else "đơn đặc biệt")
		extras.append("%d xu thưởng %s" % [int(_result.get("special_bonus", 0)), kind])
	if int(_result.get("rush_bonus", 0)) > 0:
		extras.append("%d xu đơn gấp" % int(_result.get("rush_bonus", 0)))
	if int(_result.get("combo_bonus", 0)) > 0:
		extras.append("%d xu chuỗi %d đơn 3 sao" % [int(_result.get("combo_bonus", 0)), int(_result.get("combo", 0))])
	if int(_result.get("flat_bonus", 0)) > 0:
		extras.append("%d xu đồ phẳng phiu" % int(_result.get("flat_bonus", 0)))
	if int(_result.get("pattern_bonus", 0)) > 0:
		extras.append("%d xu đồ có họa tiết" % int(_result.get("pattern_bonus", 0)))
	if int(_result.get("button_bonus", 0)) > 0:
		extras.append("%d xu cúc đẹp" % int(_result.get("button_bonus", 0)))
	if not extras.is_empty():
		_coins.text += " (có " + ", ".join(extras) + ")"
	create_tween().tween_property(_receipt, "modulate:a", 1.0, 0.3)
	_coins.pivot_offset = _coins.size / 2.0
	_coins.scale = Vector2(0.3, 0.3)
	create_tween().tween_property(_coins, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.play("oops" if left else "coin")
	if not left:
		_cat.bounce()
	if got == 3:
		_confetti()
	_photo.disabled = false
	_next.disabled = false
	_show_progress_toast()
	if left:
		_offer_redo()
	elif GameState.coupon_popup_pending:
		Dialog.open(self, "Chúc mừng!", "Bạn đã có %d khách khen 3 sao. Tiệm thật tặng bạn quà:" % GameState.three_star_count, [
			{"text": "Tuyệt!", "color": UI.ROSE, "action": GameState.mark_coupon_seen},
		], UI.coupon_card())
	elif GameState.tutorial_wants("fitting"):
		Tutorial.run(self, "fitting", {"receipt": _receipt, "photo": _photo, "next": _next}, GameState.finish_tutorial)


## Khách bỏ về: mời xem quảng cáo để xin khách cho may lại (mỗi đơn một lần).
func _offer_redo() -> void:
	var body := "Đồ may ẩu quá (%d điểm, cần %d)." % [int(_result.get("score", 0)), int(GameState.diff("leave_score", 40))]
	var buttons: Array = []
	if GameState.can_redo_order() and Ads.can_offer():
		body += " Xem một quảng cáo để xin khách cho may lại từ đầu?"
		buttons.append({"text": "Xem quảng cáo, may lại", "color": UI.GOLD, "action": _redo_with_ad})
	buttons.append({"text": "Thôi, đón khách khác", "color": UI.GREY})
	Dialog.open(self, "Khách bỏ về rồi", body, buttons)


func _redo_with_ad() -> void:
	var ok: bool = await Ads.rewarded("redo_order")
	if not is_inside_tree():
		return
	if ok and GameState.redo_order():
		SceneRouter.go("res://scenes/minigame_runner.tscn")
	else:
		UI.toast(self, "Quảng cáo chưa xem xong")


## Báo việc hôm nay vừa xong và mục tiêu chương vừa đạt (một dòng chữ nhỏ ở dưới).
func _show_progress_toast() -> void:
	var lines := PackedStringArray()
	for text: String in Daily.just_completed:
		lines.append("Xong việc hôm nay: " + text)
	Daily.just_completed.clear()
	for g: Dictionary in Friends.just_gained:
		var cname := str(Data.customer(str(g.get("customer", ""))).get("name", ""))
		var lv := int(g.get("level_up", 0))
		if lv > 0:
			lines.append("%s thân với tiệm hơn: %d tim! Về tiệm nghe chuyện nhé" % [cname, lv])
		else:
			lines.append("Thân thiết với %s +%d" % [cname, int(g.get("add", 0))])
	Friends.just_gained.clear()
	for gname: String in GameState.new_games:
		lines.append("Mở trò mới: %s! Về màn đầu, chạm Trò chơi để chơi." % gname)
	GameState.new_games.clear()
	var nxt := GameState.next_game()
	if not nxt.is_empty() and int(nxt.get("left", 0)) == 1 and lines.is_empty():
		lines.append("May thêm 1 khách nữa là mở trò %s." % str(nxt.get("name", "")))
	var album_line := Album.added_text()
	Album.just_added = {}
	if album_line != "":
		lines.append(album_line)
	if Story.has_pending("outro"):
		lines.append("Xong mục tiêu chương! Về tiệm xem tiếp truyện nhé")
	if lines.is_empty():
		return
	Audio.play("ting")
	UI.toast(self, "\n".join(lines))


func _confetti() -> void:
	Audio.play("confetti")
	var p := CPUParticles2D.new()
	p.position = Vector2(size.x / 2.0, -20)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x / 2.0, 10)
	p.amount = 140
	p.lifetime = 3.5
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = Vector2(0, 1)
	p.spread = 35.0
	p.initial_velocity_min = 250.0
	p.initial_velocity_max = 650.0
	p.gravity = Vector2(0, 500)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 12.0
	p.scale_amount_max = 22.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.set_color(0, Color("#f48fb1"))
	g.set_color(1, Color("#5b84d6"))
	g.add_point(0.25, Color("#ffd54a"))
	g.add_point(0.5, Color("#4caf6a"))
	g.add_point(0.75, Color("#ffffff"))
	p.color_initial_ramp = g
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _take_photo() -> void:
	var msg: String = await UI.take_photo(self, [_bottom, _receipt])
	UI.toast(self, msg)


func go_back() -> void:
	GameState.clear_order()
	SceneRouter.go("res://scenes/shop.tscn")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#fbe3ea"))
	# Rèm hai bên
	for sx: float in [0.0, 1.0]:
		var x0 := 0.0 if sx == 0.0 else size.x - 140.0
		draw_rect(Rect2(x0, 0, 140, size.y * 0.75), Color("#e57399"))
		for i in 4:
			draw_line(Vector2(x0 + 20 + i * 33, 0), Vector2(x0 + 20 + i * 33, size.y * 0.75), Color("#c95a80"), 4.0)
	# Sàn
	draw_rect(Rect2(0, size.y * 0.75, size.x, size.y * 0.25), Color("#f3d5c0"))
	_ellipse(Vector2(size.x / 2.0, size.y * 0.75), Vector2(size.x * 0.42, 60), Color(1, 1, 0.9, 0.35))
	# Gương oval viền vàng
	var mc := _mirror_center()
	var mr := _mirror_radius()
	_ellipse(mc, mr + Vector2(34, 34), UI.GOLD.darkened(0.15))
	_ellipse(mc, mr + Vector2(20, 20), Color("#ffd54a"))
	_ellipse(mc, mr, Color("#dff1f7"))
	# Ánh đèn rọi từ trên xuống và vệt sáng trên mặt gương
	draw_polygon(PackedVector2Array([Vector2(mc.x - 90, 0), Vector2(mc.x + 90, 0), Vector2(mc.x + mr.x, mc.y + mr.y), Vector2(mc.x - mr.x, mc.y + mr.y)]),
		PackedColorArray([Color(1, 1, 0.9, 0.22), Color(1, 1, 0.9, 0.22), Color(1, 1, 0.9, 0.0), Color(1, 1, 0.9, 0.0)]))
	for k: float in [0.0, 1.0]:
		var a := mc + Vector2(-mr.x * (0.55 - k * 0.15), -mr.y * (0.55 - k * 0.1))
		draw_line(a, a + Vector2(mr.x * 0.35, -mr.y * 0.25) * (1.0 - k * 0.4), Color(1, 1, 1, 0.65 - k * 0.25), 14.0 - k * 6.0, true)
	# Dải chữ dưới gương (để ảnh chụp có tên tiệm)
	var ribbon := Rect2(mc.x - 300, mc.y + mr.y - 10, 600, 90)
	UI.style(UI.ROSE, 30, 5, UI.GOLD).draw(get_canvas_item(), ribbon)
	draw_string(get_theme_default_font(), Vector2(ribbon.position.x, ribbon.position.y + 62), str(Data.shop_info.get("name", "Nhà may Ngọc Linh")), HORIZONTAL_ALIGNMENT_CENTER, ribbon.size.x, 48, Color.WHITE)


func _ellipse(c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 64:
		var a := TAU * i / 64.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, color)
