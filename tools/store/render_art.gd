extends SceneTree
## Vẽ icon, màn chờ (splash) và ảnh bìa cho Google Play từ chính hình vẽ trong game.
## Chạy (cần màn hình ảo, ví dụ xvfb-run trên Linux):
##   godot --path . --rendering-driver opengl3 -s tools/store/render_art.gd
## Ảnh ra: assets/icon/ (icon trong game và Android), assets/ui/splash.png, store/ (ảnh cho trang Play).

const PINK := Color("#f48fb1")
const ROSE := Color("#d94f7c")
const BG := Color("#fde7ee")
const CREAM := Color("#fff8f0")


func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://assets/icon")
	DirAccess.make_dir_recursive_absolute("res://store")
	# Icon vuông đầy đủ (Play 512, icon trong game 256, Android 192)
	var full := await _render(Vector2i(1024, 1024), _icon_scene.bind(true, true))
	_save(full, 512, "res://store/icon-512.png")
	_save(full, 256, "res://assets/icon/icon.png")
	_save(full, 192, "res://assets/icon/icon_192.png")
	# Icon thích ứng của Android: lớp nền và lớp mèo (mèo nằm trong vùng an toàn giữa)
	var fg := await _render(Vector2i(1024, 1024), _icon_scene.bind(false, false), true)
	_save(fg, 432, "res://assets/icon/icon_foreground_432.png")
	var bgl := await _render(Vector2i(1024, 1024), _icon_bg.bind(false))
	_save(bgl, 432, "res://assets/icon/icon_background_432.png")
	# Màn chờ lúc mở game
	var logo := await _render(Vector2i(800, 900), _splash_scene, true)
	# Đặt vào giữa khung dọc 1080x1920 để màn chờ co giãn đúng tỉ lệ màn hình
	var splash := Image.create_empty(1080, 1920, false, Image.FORMAT_RGBA8)
	logo.convert(Image.FORMAT_RGBA8)
	splash.blit_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), Vector2i(140, 460))
	splash.save_png("res://assets/ui/splash.png")
	# Ảnh bìa Play 1024x500
	var feature := await _render(Vector2i(1024, 500), _feature_scene)
	feature.save_png("res://store/feature-1024x500.png")
	print("Đã vẽ xong icon, splash và ảnh bìa.")
	quit()


func _save(img: Image, px: int, path: String) -> void:
	var copy := img.duplicate() as Image
	copy.resize(px, px, Image.INTERPOLATE_LANCZOS)
	copy.save_png(path)


func _render(size: Vector2i, build: Callable, transparent := false) -> Image:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = transparent
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var holder := Control.new()
	holder.size = Vector2(size)
	vp.add_child(holder)
	build.call(holder)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img


func _cat(parent: Control, id: String, width: float, center: Vector2, mood := "happy", apron := true) -> Control:
	var c = load("res://scripts/ui/cat_figure.gd").new()
	c.setup_cat(id, false)
	c.show_shadow = false
	if apron:
		c.garment_shape = "apron"
		c.garment_color = PINK
	c.set_mood(mood)
	c.size = Vector2(width, width * 1.72)
	# Tâm đầu mèo ở khoảng 0.38 chiều rộng tính từ đỉnh
	c.position = center - Vector2(width / 2.0, width * 0.4)
	parent.add_child(c)
	return c


func _icon_bg(parent: Control, stitch := true) -> void:
	var d := Control.new()
	d.size = parent.size
	d.draw.connect(func() -> void:
		var s := d.size
		d.draw_rect(Rect2(Vector2.ZERO, s), PINK)
		# Sọc kẹo nhạt như mái hiên tiệm
		for i in range(-4, 12):
			var x := i * 140.0
			d.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 70, 0), Vector2(x + 70 - s.y * 0.35, s.y), Vector2(x - s.y * 0.35, s.y)]), Color(1, 1, 1, 0.12))
		if stitch:
			# Đường chỉ khâu chạy vòng quanh
			var r := s.x * 0.44
			for k in 48:
				var a0 := TAU * k / 48.0
				d.draw_arc(s / 2.0, r, a0, a0 + TAU / 96.0, 6, CREAM, s.x * 0.014, true))
	parent.add_child(d)


func _icon_scene(parent: Control, with_bg: bool, stitch: bool) -> void:
	if with_bg:
		_icon_bg(parent, stitch)
	var s := parent.size
	# Lớp mèo của icon thích ứng phải gọn trong vùng giữa (khoảng 60%)
	var w := s.x * (1.12 if with_bg else 0.8)
	_cat(parent, "ong_chu", w, Vector2(s.x / 2.0, s.y * (0.47 if with_bg else 0.5)))


func _title(parent: Control, text: String, font_size: int, color: Color, rect: Rect2, outline := 0) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", load("res://assets/fonts/Itim-Regular.ttf"))
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = rect.position
	l.size = rect.size
	parent.add_child(l)


func _splash_scene(parent: Control) -> void:
	var s := parent.size
	var ring := Control.new()
	ring.size = s
	ring.draw.connect(func() -> void:
		ring.draw_circle(Vector2(s.x / 2.0, 330), 300, PINK.lightened(0.45))
		for k in 40:
			var a0 := TAU * k / 40.0
			ring.draw_arc(Vector2(s.x / 2.0, 330), 300, a0, a0 + TAU / 80.0, 6, PINK, 10, true))
	parent.add_child(ring)
	# Chỉ lấy phần đầu và vai mèo, cắt ngang ở đáy vòng tròn
	var clip := Control.new()
	clip.size = Vector2(s.x, 600)
	clip.clip_contents = true
	parent.add_child(clip)
	_cat(clip, "ong_chu", 560, Vector2(s.x / 2.0, 330))
	_title(parent, "Tiệm May Mèo", 104, Color("#5b3a46"), Rect2(0, 640, s.x, 130), 14)
	_title(parent, "Ngọc Linh", 72, ROSE, Rect2(0, 770, s.x, 100), 12)


func _feature_scene(parent: Control) -> void:
	var s := parent.size
	var room := Control.new()
	room.size = s
	room.draw.connect(func() -> void:
		# Vẽ phòng tiệm ở khổ màn hình dọc rồi thu nhỏ, lấy phần giữa
		var k := s.x / 1080.0
		room.draw_set_transform(Vector2(0, -150 * k), 0.0, Vector2(k, k))
		var stage := Vector2(1080, 1150)
		var shop_art: Variant = load("res://scripts/ui/shop_art.gd")
		shop_art.draw_room(room, stage, stage.y * 0.74, load("res://assets/fonts/Itim-Regular.ttf"), ["lights", "plant", "lantern", "peach"])
		room.draw_set_transform(Vector2.ZERO)
		room.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0.95, 0.97, 0.35)))
	parent.add_child(room)
	var cats := Control.new()
	cats.size = s
	cats.clip_contents = true
	parent.add_child(cats)
	var ids := ["bin", "mi", "ong_chu", "bong", "ba_ngoai"]
	var xs := [120.0, 300.0, 512.0, 724.0, 904.0]
	for i in ids.size():
		var w := 230.0 if ids[i] == "ong_chu" else 175.0
		var cat := _cat(cats, ids[i], w, Vector2(xs[i], 330.0 if ids[i] == "ong_chu" else 350.0), "happy", ids[i] == "ong_chu")
		cat.z_index = 1 if ids[i] == "ong_chu" else 0
	_title(parent, "Tiệm May Mèo Ngọc Linh", 76, Color("#5b3a46"), Rect2(0, 18, s.x, 100), 16)
	_title(parent, "Đo, cắt, may cho khách mèo", 40, ROSE, Rect2(0, 108, s.x, 60), 10)
