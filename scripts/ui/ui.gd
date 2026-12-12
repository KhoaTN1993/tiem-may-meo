class_name UI
extends RefCounted
## Hàm dựng giao diện dùng chung: màu, nút, chữ, khung, nền, thông báo nhỏ, chụp ảnh.

const BG := Color("#fde7ee")
const BG_DEEP := Color("#f9cfdc")
const PINK := Color("#f48fb1")
const ROSE := Color("#d94f7c")
const CREAM := Color("#fff8f0")
const GOLD := Color("#e0a93b")
const TEXT := Color("#5b3a46")
const GREEN := Color("#4caf6a")
const GREY := Color("#b8a6ad")
const BLUE := Color("#5b84d6")
const BROWN := Color("#a66a45")


static func style(color: Color, radius: int = 36, border: int = 0, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.set_content_margin_all(24.0)
	return s


## Kiểu nút "kẹo": viền dưới đậm như khối nổi, bóng mờ phía dưới. pressed = bị ấn xuống.
static func sticker(color: Color, radius: int = 36, pressed: bool = false) -> StyleBoxFlat:
	var s := style(color, radius)
	var lip := 3 if pressed else 10
	s.border_width_bottom = lip
	s.border_color = color.darkened(0.28)
	s.content_margin_top = 24.0 + (7.0 if pressed else 0.0)
	s.content_margin_bottom = 24.0 - (7.0 if pressed else 0.0)
	s.shadow_color = Color(0.35, 0.12, 0.2, 0.0 if pressed else 0.16)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 6)
	s.anti_aliasing = true
	return s


## Nút to dễ bấm (cao tối thiểu 120 px), có tiếng "click".
static func button(text: String, color: Color = ROSE, font_size: int = 52, min_height: int = 136) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, min_height)
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", font_size)
	var fg := text_color_on(color)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, fg)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.85))
	b.add_theme_stylebox_override("normal", sticker(color))
	b.add_theme_stylebox_override("hover", sticker(color.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", sticker(color.darkened(0.08), 36, true))
	b.add_theme_stylebox_override("hover_pressed", sticker(color.darkened(0.08), 36, true))
	b.add_theme_stylebox_override("disabled", sticker(GREY))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: Audio.play("click"))
	return b


## Thẻ chọn (bấm thì sáng viền vàng), dùng với ButtonGroup.
static func choice_card(text: String, color: Color = CREAM, font_size: int = 44) -> Button:
	var b := button(text, color, font_size, 140)
	b.toggle_mode = true
	b.add_theme_stylebox_override("hover", style(color))
	b.add_theme_stylebox_override("pressed", style(color, 36, 10, GOLD))
	b.add_theme_stylebox_override("hover_pressed", style(color, 36, 10, GOLD))
	b.add_theme_stylebox_override("normal", style(color, 36, 3, color.darkened(0.15)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


static func text_color_on(bg: Color) -> Color:
	return Color.WHITE if bg.get_luminance() < 0.6 else TEXT


static func label(text: String, font_size: int = 48, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


static func panel(color: Color = CREAM, radius: int = 40, border: int = 0, border_color: Color = Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	var s := style(color, radius, border, border_color)
	# Bóng mờ cho khung nổi lên khỏi nền (khung trong suốt thì thôi).
	if color.a > 0.8:
		s.shadow_color = Color(0.35, 0.12, 0.2, 0.14)
		s.shadow_size = 14
		s.shadow_offset = Vector2(0, 8)
	p.add_theme_stylebox_override("panel", s)
	return p


## Nền màu phủ kín màn hình, thêm vào đầu tiên.
static func background(parent: Control, color: Color = BG) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Chấm bi và hoa nhỏ mờ cho nền đỡ trống
	var dots := Control.new()
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(dots)
	dots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dots.draw.connect(func() -> void:
		# Nền chuyển màu nhẹ: sáng ở trên, đậm dần xuống dưới.
		var top := color.lightened(0.22)
		var bottom := color.darkened(0.05)
		dots.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(dots.size.x, 0), dots.size, Vector2(0, dots.size.y)]),
			PackedColorArray([top, top, bottom, bottom]))
		var light := color.lightened(0.35)
		light.a = 0.55
		var row := 0
		var y := 40.0
		while y < dots.size.y:
			var x := 40.0 + (90.0 if row % 2 == 1 else 0.0)
			while x < dots.size.x:
				if (row + int(x / 180.0)) % 3 == 0:
					for i in 4:
						dots.draw_circle(Vector2(x, y) + Vector2.from_angle(TAU * i / 4.0) * 9.0, 7.0, light)
				else:
					dots.draw_circle(Vector2(x, y), 6.0, light)
				x += 180.0
			y += 120.0
			row += 1)
	dots.resized.connect(dots.queue_redraw)
	return r


## Cột dọc phủ kín màn hình có lề, để xếp các thứ từ trên xuống.
static func screen_box(parent: Control, margin: int = 48, separation: int = 28) -> VBoxContainer:
	var m := MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, margin)
	parent.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	m.add_child(v)
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hbox(separation: int = 24) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func score_word(score: int) -> String:
	if score >= 90:
		return "Chuẩn!"
	if score >= 60:
		return "Tạm được"
	return "Ối!"


## Vân vải (sợi ngang dọc mờ) phủ lên một vùng, cho tấm vải trông như vải thật.
static func draw_weave(ci: CanvasItem, r: Rect2, base: Color, step: float = 16.0) -> void:
	var dark := Color(base.darkened(0.35), 0.10)
	var light := Color(base.lightened(0.5), 0.12)
	var x := r.position.x + step / 2.0
	while x < r.end.x:
		ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), dark, 2.0)
		x += step
	var y := r.position.y + step / 2.0
	while y < r.end.y:
		ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), light, 2.0)
		y += step


## Chùm lấp lánh nhỏ bung ra tại một điểm (khi được điểm cao, sao rơi…).
static func sparkle(parent: Node, at: Vector2, color: Color = Color("#ffd54a"), amount: int = 26) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = amount
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0, 260)
	p.damping_min = 60.0
	p.damping_max = 120.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.scale_amount_min = 7.0
	p.scale_amount_max = 15.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(color, 0.0))
	ramp.add_point(0.3, color)
	p.color_ramp = ramp
	p.z_index = 50
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Dòng chữ nhỏ hiện ở dưới màn hình rồi tự mờ đi.
static func toast(parent: Control, text: String) -> void:
	var p := panel(Color(0.25, 0.15, 0.2, 0.9), 30)
	var l := label(text, 40, Color.WHITE)
	l.custom_minimum_size = Vector2(800, 0)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 260)
	var t := p.create_tween()
	t.tween_interval(2.2)
	t.tween_property(p, "modulate:a", 0.0, 0.5)
	t.tween_callback(p.queue_free)


## Rung nhẹ khi chạm đúng (ngắn) hoặc sai (dài hơn), nếu bật Rung và máy có hỗ trợ.
static func buzz(good: bool) -> void:
	if not GameState.haptics_on:
		return
	if OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		Input.vibrate_handheld(25 if good else 70)


## Hộp thoại Cài đặt: bật/tắt nhạc, tiếng, rung, chế độ Thư thả, chơi lại từ đầu.
static func open_settings(parent: Control) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	var music := button("", PINK)
	var sfx := button("", PINK)
	var haptics := button("", PINK)
	var relaxed := button("", PINK)
	var refresh := func() -> void:
		music.text = "Nhạc nền: " + ("Bật" if GameState.music_on else "Tắt")
		sfx.text = "Tiếng động: " + ("Bật" if GameState.sfx_on else "Tắt")
		haptics.text = "Rung: " + ("Bật" if GameState.haptics_on else "Tắt")
		relaxed.text = "Chế độ Thư thả: " + ("Bật" if GameState.relaxed else "Tắt")
	refresh.call()
	var on_music := func() -> void:
		GameState.set_music(not GameState.music_on)
		refresh.call()
	var on_sfx := func() -> void:
		GameState.set_sfx(not GameState.sfx_on)
		refresh.call()
	var on_haptics := func() -> void:
		GameState.set_haptics(not GameState.haptics_on)
		refresh.call()
	var on_relaxed := func() -> void:
		GameState.set_relaxed(not GameState.relaxed)
		refresh.call()
		if GameState.relaxed:
			toast(parent, "Thư thả: thước chậm hơn, thêm giờ, khách không bỏ về")
		else:
			toast(parent, "Đã tắt Thư thả: tiệm đông khách và khó dần theo ngày")
	music.pressed.connect(on_music)
	sfx.pressed.connect(on_sfx)
	haptics.pressed.connect(on_haptics)
	relaxed.pressed.connect(on_relaxed)
	var do_reset := func() -> void:
		GameState.reset_all()
		SceneRouter.go("res://scenes/main_menu.tscn")
	var ask_reset := func() -> void:
		Dialog.open(parent, "Chơi lại từ đầu?", "Toàn bộ xu, sao, nâng cấp và màn Kệ chỉ sẽ mất.", [
			{"text": "Xoá và chơi lại", "color": ROSE, "action": do_reset},
			{"text": "Thôi", "color": GREY},
		])
	var replay_tutorial := func() -> void:
		GameState.restart_tutorial()
		toast(parent, "Ông chủ sẽ hướng dẫn lại từ khách tiếp theo")
	var tutorial := button("Xem lại hướng dẫn", BLUE, 44)
	tutorial.pressed.connect(replay_tutorial)
	var how := button("Cách chơi", BLUE, 44)
	var here := parent.scene_file_path if parent.scene_file_path != "" else "res://scenes/main_menu.tscn"
	how.pressed.connect(func() -> void: HelpScreen.open(here))
	var reset := button("Chơi lại từ đầu", GREY, 44)
	reset.pressed.connect(ask_reset)
	box.add_child(music)
	box.add_child(sfx)
	box.add_child(haptics)
	box.add_child(relaxed)
	box.add_child(how)
	box.add_child(tutorial)
	box.add_child(reset)
	Dialog.open(parent, "Cài đặt", "", [{"text": "Xong", "color": ROSE}], box)


## Thẻ quà (mã giảm giá của tiệm thật).
static func coupon_card() -> PanelContainer:
	var info: Dictionary = Data.shop_info
	var coupon: Dictionary = info.get("coupon", {})
	var card := panel(Color("#fffaf0"), 40, 8, GOLD)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(label("Quà của " + str(info.get("name", "tiệm")), 44, BROWN))
	v.add_child(label(str(coupon.get("code", "")), 110, ROSE))
	v.add_child(label(str(coupon.get("title", "")), 46))
	v.add_child(label("Hạn dùng: " + str(coupon.get("expires", "")), 38, GREY.darkened(0.3)))
	v.add_child(label(str(coupon.get("note", "")), 38, BROWN))
	return card


## Chụp màn hình (ẩn tạm các nút) rồi lưu PNG. Trả về câu báo kết quả.
static func take_photo(node: Control, hidden_nodes: Array) -> String:
	for c: CanvasItem in hidden_nodes:
		c.visible = false
	await RenderingServer.frame_post_draw
	var img := node.get_viewport().get_texture().get_image()
	for c: CanvasItem in hidden_nodes:
		if is_instance_valid(c):
			c.visible = true
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var file := "TiemMayMeo_%s.png" % stamp
	# Bản chơi trên trình duyệt (itch.io): không lưu thẳng vào máy được, nên tải ảnh về như tải file.
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), file, "image/png")
		Audio.play("ting")
		return "Đã tải ảnh về máy"
	var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pictures != "":
		var folder := pictures.path_join("TiemMayMeo")
		DirAccess.make_dir_recursive_absolute(folder)
		if img.save_png(folder.path_join(file)) == OK:
			Audio.play("ting")
			return "Đã lưu ảnh vào thư mục Ảnh › TiemMayMeo"
	DirAccess.make_dir_recursive_absolute("user://anh")
	if img.save_png("user://anh/" + file) == OK:
		Audio.play("ting")
		return "Đã lưu ảnh trong bộ nhớ của game"
	return "Chưa lưu được ảnh"
