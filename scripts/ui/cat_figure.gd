class_name CatFigure
extends Control
## Một con mèo đứng, có thể mặc đồ.
## Ảnh tạm vẽ bằng code. Có ảnh thật thì tự dùng:
##   assets/characters/<id>.png   (mèo, nền trong suốt, đứng thẳng, nhìn thẳng)
##   assets/garments/<id đồ>.png  (đồ màu trắng/xám nhạt, cùng khung với ảnh mèo; game tô màu)
##   assets/characters/<id>_<mood>.png  (biểu cảm: happy, sad, surprised; không có thì dùng ảnh thường)

var cat_id: String = ""
var fur: Color = Color("#f4a259")
var cat_name: String = ""
var show_name: bool = true
var garment_id: String = ""
var garment_shape: String = ""
var garment_color: Color = Color.WHITE
## Họa tiết vải: "tron" (trơn), "cham_bi", "ke_soc", "hoa_nhi" (data/garments.json, patterns).
var garment_pattern: String = ""
## Đính cúc đẹp (từ trò Ghép cúc áo): vẽ cúc ngọc viền vàng lên áo.
var fancy_buttons: bool = false:
	set(v):
		fancy_buttons = v
		queue_redraw()
## Biểu cảm: "" (bình thường), "happy", "sad", "surprised".
var mood: String = ""
## Vẽ bóng mờ dưới chân.
var show_shadow: bool = true
## Kiểu lông, phụ kiện khi tự vẽ (mục "look" trong data/customers.json).
var look: Dictionary = {}

var _texture: Texture2D = null
var _garment_texture: Texture2D = null
var _u: float = 1.0
var _capture: Array = []      ## mảng vải màu chính vừa vẽ (để tô họa tiết)
var _capturing := false
var _o: Vector2 = Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## Đặt con mèo theo id trong data (khách hoặc "ong_chu").
func setup_cat(id: String, with_name: bool = true) -> CatFigure:
	var info: Dictionary = Data.cat(id)
	cat_id = id
	fur = Color(str(info.get("fur", "#f4a259")))
	cat_name = str(info.get("name", id))
	look = info.get("look", {})
	show_name = with_name
	_load_texture()
	return self


## Đổi biểu cảm (dùng ảnh <id>_<mood>.png nếu có).
func set_mood(new_mood: String) -> void:
	mood = new_mood
	_load_texture()


func _load_texture() -> void:
	_texture = null
	var paths: Array[String] = []
	if mood != "":
		paths.append("res://assets/characters/%s_%s.png" % [cat_id, mood])
	paths.append("res://assets/characters/%s.png" % cat_id)
	for path: String in paths:
		if ResourceLoader.exists(path):
			_texture = load(path) as Texture2D
			break
	queue_redraw()


## Mặc đồ theo id loại đồ (data/garments.json). id rỗng = không mặc.
func wear(id: String, color: Color, pattern: String = "") -> void:
	garment_id = id
	garment_color = color
	garment_pattern = pattern
	garment_shape = str(Data.garment(id).get("shape", "")) if id != "" else ""
	var path := "res://assets/garments/%s.png" % id
	_garment_texture = load(path) as Texture2D if id != "" and ResourceLoader.exists(path) else null
	queue_redraw()


## Nhún nhảy nhẹ khi nói.
func bounce() -> void:
	pivot_offset = Vector2(size.x / 2.0, size.y)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.06, 0.94), 0.12)
	t.tween_property(self, "scale", Vector2(0.97, 1.04), 0.12)
	t.tween_property(self, "scale", Vector2.ONE, 0.14)


func _draw() -> void:
	var name_h := 76.0 if show_name and cat_name != "" else 0.0
	var area := Rect2(Vector2.ZERO, Vector2(size.x, size.y - name_h))
	_u = minf(area.size.x, area.size.y / 1.72)
	if bool(look.get("small", false)) and not _texture:
		_u *= 0.86
	_o = Vector2(area.size.x / 2.0, area.size.y - 1.7 * _u)
	if show_shadow:
		_ellipse(_p(0.0, 1.67), 0.36, 0.05, Color(0.35, 0.15, 0.2, 0.16))
	if _texture:
		_draw_fit(_texture, area, Color.WHITE)
		if _garment_texture:
			_draw_fit(_garment_texture, area, garment_color)
		elif garment_shape != "":
			_draw_garment()
	else:
		_draw_cat()
	if name_h > 0.0:
		_draw_name(Rect2(0, size.y - name_h + 6, size.x, name_h - 6))


# ---------- Vẽ ----------

func _p(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _u


func _ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 36:
		var a := TAU * i / 36.0
		pts.append(c + Vector2(cos(a) * rx * _u, sin(a) * ry * _u))
	draw_colored_polygon(pts, color)


func _ellipse_pts(c: Vector2, rx: float, ry: float, n: int = 40) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / float(n)
		pts.append(c + Vector2(cos(a) * rx * _u, sin(a) * ry * _u))
	return pts


## Hình elip có viền đậm, viền khử răng cưa cho mượt.
func _blob(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := _ellipse_pts(c, rx, ry, 48)
	draw_colored_polygon(pts, color)
	if _capturing:
		_capture.append({"pts": pts.duplicate(), "body": color == garment_color})
	pts.append(pts[0])
	draw_polyline(pts, color.darkened(0.42), maxf(2.0, _u * 0.016), true)


## Vệt lông sọc ngắn (mèo mướp).
func _stripe(a: Vector2, b: Vector2, color: Color, width: float = 0.026) -> void:
	draw_line(_p(a.x, a.y), _p(b.x, b.y), color, maxf(2.0, _u * width), true)


func _poly(points: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for v: Vector2 in points:
		pts.append(_p(v.x, v.y))
	draw_colored_polygon(pts, color)
	if _capturing:
		_capture.append({"pts": pts.duplicate(), "body": color == garment_color})
	pts.append(pts[0])
	draw_polyline(pts, color.darkened(0.35), maxf(2.0, _u * 0.012), true)


func _draw_cat() -> void:
	var line := fur.darkened(0.42)
	var pattern := str(look.get("pattern", "none"))
	var stripe_col := fur.darkened(0.28)
	var light := fur.lightened(0.32)
	# Mèo mun yếm trắng: bụng, chân, mõm trắng. Mèo Xiêm: tai, mặt, chân, đuôi sẫm.
	if pattern == "tuxedo":
		light = Color("#f7f4ef")
		line = fur.lightened(0.18)
	var points := Color("#5b4337")
	# Đuôi
	var tail := PackedVector2Array([_p(0.18, 1.42), _p(0.34, 1.36), _p(0.44, 1.2), _p(0.43, 1.0), _p(0.38, 0.92)])
	draw_polyline(tail, line, _u * 0.115, true)
	draw_polyline(tail, points if pattern == "siamese" else fur, _u * 0.082, true)
	if pattern == "tabby":
		for t: Vector2 in [Vector2(0.415, 1.22), Vector2(0.44, 1.08)]:
			_stripe(t + Vector2(-0.04, -0.01), t + Vector2(0.04, 0.01), stripe_col, 0.03)
	elif pattern == "calico":
		draw_circle(_p(0.385, 0.93), _u * 0.045, Color("#3a2e2b"))
	# Chân
	for sx: float in [-1.0, 1.0]:
		_blob(_p(0.11 * sx, 1.46), 0.085, 0.2, fur)
		_blob(_p(0.12 * sx, 1.63), 0.105, 0.055, points if pattern == "siamese" else light)
		# Ngón chân
		for k: float in [-0.035, 0.035]:
			draw_line(_p(0.12 * sx + k, 1.6), _p(0.12 * sx + k, 1.665), line, maxf(1.5, _u * 0.008), true)
	# Thân + bụng
	_blob(_p(0.0, 1.05), 0.27, 0.4, fur)
	_ellipse(_p(0.0, 1.1), 0.16, 0.27, light)
	if pattern == "tabby":
		for sx: float in [-1.0, 1.0]:
			for y: float in [0.86, 1.0, 1.14]:
				_stripe(Vector2(0.255 * sx, y), Vector2(0.18 * sx, y + 0.03), stripe_col)
	elif pattern == "calico":
		_ellipse(_p(-0.13, 0.9), 0.08, 0.1, Color("#f0a04b"))
		_ellipse(_p(0.15, 1.2), 0.07, 0.08, Color("#3a2e2b"))
	elif pattern == "spots":
		for sp: Vector3 in [Vector3(-0.17, 0.86, 0.04), Vector3(0.19, 0.94, 0.035), Vector3(-0.2, 1.18, 0.033), Vector3(0.12, 1.3, 0.03), Vector3(0.21, 1.14, 0.028)]:
			_ellipse(_p(sp.x, sp.y), sp.z, sp.z * 0.85, fur.darkened(0.38))
	# Tay
	for sx: float in [-1.0, 1.0]:
		_blob(_p(0.27 * sx, 0.98), 0.075, 0.23, fur)
		_ellipse(_p(0.27 * sx, 1.17), 0.05, 0.035, points if pattern == "siamese" else light)
		if pattern == "tabby":
			for y: float in [0.88, 0.98]:
				_stripe(Vector2(0.23 * sx, y), Vector2(0.31 * sx, y + 0.01), stripe_col, 0.022)
	if garment_shape != "":
		_draw_garment()
	# Tai
	for sx: float in [-1.0, 1.0]:
		var ear_col := fur
		if pattern == "calico":
			ear_col = Color("#f0a04b") if sx < 0.0 else Color("#3a2e2b")
		elif pattern == "siamese":
			ear_col = points
		_poly([Vector2(0.27 * sx, 0.36), Vector2(0.23 * sx, 0.05), Vector2(0.05 * sx, 0.19)], ear_col)
		_poly([Vector2(0.22 * sx, 0.3), Vector2(0.2 * sx, 0.12), Vector2(0.1 * sx, 0.2)], Color("#f7b6c8"))
	if str(look.get("accessory", "")) == "granny":
		# Búi lông trên đỉnh đầu
		_blob(_p(0.0, 0.13), 0.1, 0.07, fur.darkened(0.08))
	# Đầu
	_blob(_p(0.0, 0.4), 0.3, 0.26, fur)
	if pattern == "siamese":
		_ellipse(_p(0.0, 0.45), 0.19, 0.14, points.lerp(fur, 0.25))
	else:
		_ellipse(_p(0.0, 0.5), 0.17, 0.12, light)
	if pattern == "tuxedo":
		_poly([Vector2(-0.045, 0.42), Vector2(0.0, 0.2), Vector2(0.045, 0.42)], light)
	if pattern == "tabby":
		for x: float in [-0.06, 0.0, 0.06]:
			_stripe(Vector2(x, 0.17), Vector2(x * 0.8, 0.26), stripe_col, 0.028)
		for sx: float in [-1.0, 1.0]:
			_stripe(Vector2(0.29 * sx, 0.37), Vector2(0.22 * sx, 0.39), stripe_col, 0.022)
			_stripe(Vector2(0.28 * sx, 0.44), Vector2(0.21 * sx, 0.44), stripe_col, 0.022)
	elif pattern == "calico":
		_ellipse(_p(-0.15, 0.3), 0.11, 0.09, Color("#f0a04b"))
		_ellipse(_p(0.17, 0.32), 0.08, 0.07, Color("#3a2e2b"))
	elif pattern == "spots":
		_ellipse(_p(-0.16, 0.27), 0.035, 0.03, fur.darkened(0.38))
		_ellipse(_p(0.19, 0.31), 0.03, 0.026, fur.darkened(0.38))
		_ellipse(_p(0.07, 0.2), 0.025, 0.022, fur.darkened(0.38))
	# Má hồng
	for sx: float in [-1.0, 1.0]:
		_ellipse(_p(0.18 * sx, 0.475), 0.052, 0.03, Color(1.0, 0.52, 0.62, 0.5))
	var w := maxf(2.0, _u * 0.01)
	_draw_face(line, w)
	# Ria
	for sx: float in [-1.0, 1.0]:
		draw_line(_p(0.13 * sx, 0.46), _p(0.31 * sx, 0.43), line, w, true)
		draw_line(_p(0.13 * sx, 0.48), _p(0.31 * sx, 0.5), line, w, true)
	_draw_accessory(line)


## Phụ kiện vẽ sau mặt: kính, chỏm lông, nơ, hoa cài.
func _draw_accessory(line: Color) -> void:
	match str(look.get("accessory", "")):
		"glasses", "granny":
			var frame := Color("#6b4a3a")
			var lw := maxf(2.5, _u * 0.014)
			for sx: float in [-1.0, 1.0]:
				draw_arc(_p(0.1 * sx, 0.385), _u * 0.068, 0.0, TAU, 32, frame, lw, true)
				draw_circle(_p(0.1 * sx - 0.02, 0.36), _u * 0.012, Color(1, 1, 1, 0.6))
			draw_line(_p(-0.035, 0.375), _p(0.035, 0.375), frame, lw, true)
			if str(look.get("accessory", "")) == "granny":
				# Chuỗi hạt trai
				for i in 7:
					var a := PI * (0.15 + 0.7 * i / 6.0)
					draw_circle(_p(cos(a) * 0.17, 0.6 + sin(a) * 0.08), _u * 0.02, Color("#fbf6ee"))
		"tuft":
			for v: Array in [[-0.05, 0.16, -0.08], [0.0, 0.15, 0.0], [0.05, 0.16, 0.08]]:
				var x: float = v[0]
				var tip_dx: float = v[2]
				_poly([Vector2(x - 0.035, v[1] + 0.02), Vector2(x + tip_dx * 0.5, v[1] - 0.07), Vector2(x + 0.035, v[1] + 0.02)], fur)
		"bow":
			var c := Color("#f06292")
			var k := Vector2(0.2, 0.17)
			_poly([k, k + Vector2(-0.1, -0.07), k + Vector2(-0.1, 0.07)], c)
			_poly([k, k + Vector2(0.1, -0.07), k + Vector2(0.1, 0.07)], c)
			_blob(_p(k.x, k.y), 0.03, 0.03, c.lightened(0.2))
		"cap":
			# Mũ lưỡi trai của Mướp
			var cc := Color(str(look.get("cap_color", "#e0603a")))
			var dome: PackedVector2Array = []
			for i in 13:
				var a := PI + PI * i / 12.0
				dome.append(Vector2(cos(a) * 0.19, 0.205 + sin(a) * 0.1))
			_poly(dome, cc)
			_poly([Vector2(0.12, 0.2), Vector2(0.31, 0.215), Vector2(0.3, 0.245), Vector2(0.12, 0.235)], cc.darkened(0.2))
			draw_line(_p(-0.18, 0.2), _p(0.18, 0.2), Color("#fff3e0"), maxf(3.0, _u * 0.02), true)
			draw_circle(_p(0.0, 0.105), _u * 0.018, cc.lightened(0.25))
		"nonla":
			# Nón lá
			var straw := Color("#ecd49a")
			_poly([Vector2(-0.4, 0.23), Vector2(0.0, -0.1), Vector2(0.4, 0.23)], straw)
			for k: float in [0.25, 0.5, 0.75]:
				draw_line(_p(-0.4 * k, 0.23 - 0.33 * (1.0 - k)), _p(0.4 * k, 0.23 - 0.33 * (1.0 - k)), straw.darkened(0.18), maxf(2.0, _u * 0.01), true)
			draw_line(_p(-0.4, 0.23), _p(0.4, 0.23), straw.darkened(0.3), maxf(2.5, _u * 0.014), true)
			# Quai nón
			draw_line(_p(-0.26, 0.26), _p(-0.12, 0.62), Color("#c0392b"), maxf(2.0, _u * 0.01), true)
			draw_line(_p(0.26, 0.26), _p(0.12, 0.62), Color("#c0392b"), maxf(2.0, _u * 0.01), true)
		"headphones":
			var band := Color("#e84a5f")
			var arc := PackedVector2Array()
			for i in 17:
				var a := PI + PI * i / 16.0
				arc.append(_p(cos(a) * 0.3, 0.36 + sin(a) * 0.27))
			draw_polyline(arc, band.darkened(0.25), _u * 0.05, true)
			draw_polyline(arc, band, _u * 0.032, true)
			for sx: float in [-1.0, 1.0]:
				_blob(_p(0.3 * sx, 0.38), 0.065, 0.085, band)
				_ellipse(_p(0.3 * sx, 0.38), 0.035, 0.05, Color("#2b2b33"))
		"beret":
			var red := Color("#c0392b")
			var top := PackedVector2Array()
			for i in 21:
				var a := TAU * i / 20.0
				top.append(_p(0.05 + cos(a) * 0.23, 0.16 + sin(a) * 0.075 - 0.02 * cos(a)))
			draw_colored_polygon(top, red)
			draw_line(_p(-0.16, 0.2), _p(0.25, 0.19), red.darkened(0.25), maxf(3.0, _u * 0.02), true)
			draw_line(_p(0.05, 0.09), _p(0.08, 0.05), red.darkened(0.2), maxf(3.0, _u * 0.016), true)
		"scarf":
			var wool := Color("#7fb3d5")
			var neck := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				neck.append(_p(cos(a) * 0.23, 0.64 + sin(a) * 0.05))
			for i in 13:
				var a := PI - PI * i / 12.0
				neck.append(_p(cos(a) * 0.23, 0.58 + sin(a) * 0.05))
			draw_colored_polygon(neck, wool)
			_poly([Vector2(0.08, 0.64), Vector2(0.18, 0.64), Vector2(0.2, 0.86), Vector2(0.1, 0.86)], wool.darkened(0.08))
			for k: float in [0.7, 0.77, 0.84]:
				draw_line(_p(0.09, k), _p(0.19, k), Color.WHITE, maxf(2.0, _u * 0.012), true)
		"tiara", "crown":
			var gold := Color("#f4c430")
			var big := str(look.get("accessory", "")) == "crown"
			var wdt := 0.17 if big else 0.1
			var base_y := 0.2 if big else 0.18
			var hgt := 0.12 if big else 0.07
			var n := 5 if big else 3
			var pts: Array = [Vector2(-wdt, base_y)]
			for i in n:
				var x := -wdt + 2.0 * wdt * (i + 0.5) / n
				pts.append(Vector2(x - wdt / n * 0.6, base_y - hgt * 0.45))
				pts.append(Vector2(x, base_y - hgt))
				pts.append(Vector2(x + wdt / n * 0.6, base_y - hgt * 0.45))
			pts.append(Vector2(wdt, base_y))
			_poly(pts, gold)
			draw_line(_p(-wdt, base_y), _p(wdt, base_y), gold.darkened(0.25), maxf(3.0, _u * 0.016), true)
			for i in n:
				var x := -wdt + 2.0 * wdt * (i + 0.5) / n
				draw_circle(_p(x, base_y - hgt), _u * 0.014, Color("#e84a5f") if i % 2 == 0 else Color("#4aa3df"))
		"flower":
			var fc := _p(-0.2, 0.16)
			for i in 5:
				var a := TAU * i / 5.0 - PI / 2.0
				draw_circle(fc + Vector2.from_angle(a) * _u * 0.035, _u * 0.028, Color("#ff8fb3"))
			draw_circle(fc, _u * 0.022, Color("#ffd54a"))
	var brows := str(look.get("brows", ""))
	if brows != "" and mood != "sad" and str(look.get("accessory", "")) != "glasses":
		for sx: float in [-1.0, 1.0]:
			draw_line(_p(0.05 * sx, 0.315), _p(0.15 * sx, 0.305), Color(brows), maxf(3.0, _u * 0.022), true)


## Mắt, mũi, miệng theo biểu cảm.
func _draw_face(line: Color, w: float) -> void:
	var eye := Color("#3b2730")
	match mood:
		"happy":
			# Mắt cười cong ^ ^
			for sx: float in [-1.0, 1.0]:
				draw_arc(_p(0.1 * sx, 0.395), _u * 0.042, PI * 1.1, PI * 1.9, 14, eye, maxf(3.0, _u * 0.02), true)
		"sad":
			for sx: float in [-1.0, 1.0]:
				_ellipse(_p(0.1 * sx, 0.39), 0.034, 0.04, eye)
				_ellipse(_p(0.1 * sx + 0.01, 0.378), 0.011, 0.011, Color.WHITE)
				# Lông mày xệ
				draw_line(_p(0.05 * sx, 0.315), _p(0.15 * sx, 0.335), line, maxf(3.0, _u * 0.016), true)
		"surprised":
			for sx: float in [-1.0, 1.0]:
				_ellipse(_p(0.1 * sx, 0.375), 0.05, 0.06, eye)
				_ellipse(_p(0.1 * sx + 0.016, 0.355), 0.018, 0.018, Color.WHITE)
		_:
			var iris := Color(str(look.get("eye", "#3b2730")))
			for sx: float in [-1.0, 1.0]:
				_ellipse(_p(0.1 * sx, 0.38), 0.044, 0.052, eye)
				_ellipse(_p(0.1 * sx, 0.39), 0.034, 0.038, iris)
				_ellipse(_p(0.1 * sx, 0.39), 0.018, 0.026, eye)
				_ellipse(_p(0.1 * sx + 0.014, 0.365), 0.014, 0.014, Color.WHITE)
				_ellipse(_p(0.1 * sx - 0.014, 0.405), 0.007, 0.007, Color(1, 1, 1, 0.8))
				if bool(look.get("lashes", false)):
					draw_line(_p(0.13 * sx, 0.35), _p(0.165 * sx, 0.33), eye, maxf(2.0, _u * 0.012), true)
					draw_line(_p(0.14 * sx, 0.365), _p(0.175 * sx, 0.355), eye, maxf(2.0, _u * 0.012), true)
	# Mũi
	_poly([Vector2(-0.03, 0.445), Vector2(0.03, 0.445), Vector2(0.0, 0.475)], Color("#e5738f"))
	# Miệng
	match mood:
		"happy":
			var mouth := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				mouth.append(_p(cos(a) * 0.05, 0.482 + sin(a) * 0.05))
			draw_colored_polygon(mouth, Color("#c2475f"))
			mouth.append(mouth[0])
			draw_polyline(mouth, line, w, true)
		"sad":
			draw_arc(_p(0.0, 0.525), _u * 0.035, PI * 1.15, PI * 1.85, 12, line, w, true)
		"surprised":
			_ellipse(_p(0.0, 0.51), 0.026, 0.032, Color("#c2475f"))
		_:
			draw_arc(_p(-0.025, 0.48), _u * 0.025, 0.0, PI, 12, line, w, true)
			draw_arc(_p(0.025, 0.48), _u * 0.025, 0.0, PI, 12, line, w, true)


func _draw_garment() -> void:
	var c := garment_color
	var white := Color("#fbfbfb")
	var patterned := garment_pattern != "" and garment_pattern != "tron"
	_capture.clear()
	_capturing = patterned
	_draw_garment_shapes(c, white)
	_capturing = false
	if patterned:
		_draw_pattern(c)
	_draw_garment_details(c)
	if fancy_buttons:
		_draw_fancy_buttons()


## Cúc ngọc viền vàng theo kiểu đồ (đồ không có cúc thì thôi).
func _draw_fancy_buttons() -> void:
	var spots: Array = []
	match garment_shape:
		"shirt", "school":
			spots = [Vector2(0.0, 0.82), Vector2(0.0, 0.94), Vector2(0.0, 1.06)]
		"jacket":
			spots = [Vector2(0.035, 1.04), Vector2(0.035, 1.16)]
		"dress":
			spots = [Vector2(0.0, 0.76), Vector2(0.0, 0.86), Vector2(0.0, 0.96)]
		"aodai":
			spots = [Vector2(0.04, 0.71), Vector2(0.09, 0.735), Vector2(0.14, 0.755)]
		"apron":
			spots = [Vector2(-0.12, 0.74), Vector2(0.12, 0.74)]
	for v: Vector2 in spots:
		_ellipse(_p(v.x, v.y), 0.027, 0.027, Color("#d4a017"))
		_ellipse(_p(v.x, v.y), 0.02, 0.02, Color("#fff8ec"))
		_ellipse(_p(v.x - 0.006, v.y - 0.007), 0.007, 0.007, Color.WHITE)


## Vẽ họa tiết lên các mảng vải màu chính đã vẽ (giữ trong _capture), cắt theo đúng viền đồ
## và chừa phần vẽ đè lên sau (ve áo trắng, cà vạt, túi).
func _draw_pattern(c: Color) -> void:
	var ink := c.darkened(0.35) if c.get_luminance() > 0.55 else c.lightened(0.55)
	var flower := garment_pattern == "hoa_nhi"
	var petal := Color("#d6336c") if c.get_luminance() > 0.7 else Color("#f7a8c4")
	for i in _capture.size():
		if not bool(_capture[i]["body"]):
			continue
		var poly: PackedVector2Array = _capture[i]["pts"]
		var covers: Array = []
		for j in range(i + 1, _capture.size()):
			if not bool(_capture[j]["body"]):
				covers.append(_capture[j]["pts"])
		var box := _bounds(poly)
		if garment_pattern == "ke_soc":
			var step := _u * 0.075
			var lw := maxf(2.0, _u * 0.018)
			var y := box.position.y + step * 0.5
			while y < box.end.y:
				var segs: Array = Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(box.position.x - 4, y), Vector2(box.end.x + 4, y)]), poly)
				for cover: PackedVector2Array in covers:
					var kept: Array = []
					for seg: PackedVector2Array in segs:
						kept.append_array(Geometry2D.clip_polyline_with_polygon(seg, cover))
					segs = kept
				for seg: PackedVector2Array in segs:
					draw_polyline(seg, Color(ink, 0.75), lw, true)
				y += step
			continue
		var step := _u * (0.11 if flower else 0.075)
		var r := _u * (0.016 if flower else 0.017)
		var row := 0
		var y := box.position.y + step * 0.5
		while y < box.end.y:
			var x := box.position.x + step * (0.25 if row % 2 == 0 else 0.75)
			while x < box.end.x:
				var at := Vector2(x, y)
				var ok := Geometry2D.is_point_in_polygon(at, poly)
				for cover: PackedVector2Array in covers:
					if ok and Geometry2D.is_point_in_polygon(at, cover):
						ok = false
				if ok:
					if flower:
						for k in 5:
							var a := TAU * k / 5.0
							draw_circle(at + Vector2(cos(a), sin(a)) * r * 1.1, r * 0.75, petal)
						draw_circle(at, r * 0.6, Color("#ffd54a"))
					else:
						draw_circle(at, r, Color(ink, 0.85))
				x += step
			y += step
			row += 1


func _bounds(poly: PackedVector2Array) -> Rect2:
	var box := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		box = box.expand(v)
	return box


## Nếp gấp, đường may và vệt bóng để bộ đồ có khối, không bị phẳng.
func _draw_garment_details(c: Color) -> void:
	var fold := Color(c.darkened(0.3), 0.55)
	var sheen := Color(1, 1, 1, 0.22 if c.get_luminance() < 0.75 else 0.5)
	var lw := maxf(2.0, _u * 0.011)
	match garment_shape:
		"jacket":
			for sx: float in [-1.0, 1.0]:
				draw_line(_p(0.09 * sx, 0.67), _p(0.02 * sx, 0.98), fold, lw * 1.4, true)
				draw_line(_p(0.2 * sx, 1.12), _p(0.13 * sx, 1.12), fold, lw, true)
			draw_line(_p(0.0, 0.98), _p(0.0, 1.31), fold, lw, true)
			_ellipse(_p(-0.18, 0.86), 0.035, 0.12, sheen)
		"pants":
			for sx: float in [-1.0, 1.0]:
				draw_line(_p(0.13 * sx, 1.27), _p(0.13 * sx, 1.58), fold, lw, true)
			_ellipse(_p(-0.17, 1.38), 0.025, 0.12, sheen)
		"dress":
			for k: float in [-0.3, -0.15, 0.0, 0.15, 0.3]:
				draw_line(_p(k * 0.55, 1.03), _p(k, 1.48), fold, lw, true)
			draw_line(_p(-0.42, 1.47), _p(0.42, 1.47), Color(c.lightened(0.4), 0.8), lw * 1.6, true)
			_ellipse(_p(-0.1, 0.8), 0.035, 0.08, sheen)
		"aodai":
			draw_line(_p(0.0, 1.2), _p(0.0, 1.63), fold, lw * 1.4, true)
			draw_line(_p(0.0, 0.69), _p(0.16, 0.76), fold, lw, true)
			for sx: float in [-1.0, 1.0]:
				draw_line(_p(0.2 * sx, 1.2), _p(0.27 * sx, 1.6), fold, lw, true)
			_ellipse(_p(-0.14, 0.95), 0.03, 0.14, sheen)
		"shirt", "school":
			draw_line(_p(0.0, 0.73), _p(0.0, 1.2), fold, lw, true)
			for y: float in [0.82, 0.94, 1.06]:
				_ellipse(_p(0.0, y), 0.012, 0.012, fold)
			_ellipse(_p(-0.17, 0.92), 0.03, 0.1, sheen)
		"apron":
			_ellipse(_p(-0.12, 0.95), 0.03, 0.12, sheen)


func _draw_garment_shapes(c: Color, white: Color) -> void:
	match garment_shape:
		"jacket":
			for sx: float in [-1.0, 1.0]:
				_blob(_p(0.27 * sx, 0.98), 0.088, 0.24, c)
			_poly([Vector2(-0.2, 0.66), Vector2(0.2, 0.66), Vector2(0.31, 0.78), Vector2(0.3, 1.32), Vector2(-0.3, 1.32), Vector2(-0.31, 0.78)], c)
			_poly([Vector2(-0.09, 0.66), Vector2(0.09, 0.66), Vector2(0.0, 0.98)], white)
			_poly([Vector2(-0.025, 0.7), Vector2(0.025, 0.7), Vector2(0.03, 0.9), Vector2(0.0, 0.95), Vector2(-0.03, 0.9)], Color("#b03040"))
			for y: float in [1.06, 1.18]:
				_ellipse(_p(0.0, y), 0.018, 0.018, c.lightened(0.4))
		"pants":
			_poly([Vector2(-0.24, 1.2), Vector2(0.24, 1.2), Vector2(0.23, 1.6), Vector2(0.03, 1.6), Vector2(0.0, 1.34), Vector2(-0.03, 1.6), Vector2(-0.23, 1.6)], c)
			_poly([Vector2(-0.24, 1.2), Vector2(0.24, 1.2), Vector2(0.24, 1.25), Vector2(-0.24, 1.25)], c.darkened(0.2))
		"dress":
			_poly([Vector2(-0.17, 0.68), Vector2(0.17, 0.68), Vector2(0.21, 1.0), Vector2(-0.21, 1.0)], c)
			_poly([Vector2(-0.21, 0.98), Vector2(0.21, 0.98), Vector2(0.44, 1.5), Vector2(-0.44, 1.5)], c)
			_poly([Vector2(-0.21, 0.97), Vector2(0.21, 0.97), Vector2(0.21, 1.02), Vector2(-0.21, 1.02)], c.lightened(0.35))
			_ellipse(_p(0.12, 0.99), 0.04, 0.03, c.lightened(0.5))
		"aodai":
			_poly([Vector2(-0.24, 1.22), Vector2(0.24, 1.22), Vector2(0.23, 1.62), Vector2(0.03, 1.62), Vector2(0.0, 1.35), Vector2(-0.03, 1.62), Vector2(-0.23, 1.62)], white)
			for sx: float in [-1.0, 1.0]:
				_blob(_p(0.27 * sx, 1.0), 0.08, 0.26, c)
			_poly([Vector2(-0.18, 0.66), Vector2(0.18, 0.66), Vector2(0.28, 0.8), Vector2(0.27, 1.12), Vector2(0.33, 1.64), Vector2(0.05, 1.64), Vector2(0.0, 1.2), Vector2(-0.05, 1.64), Vector2(-0.33, 1.64), Vector2(-0.27, 1.12), Vector2(-0.28, 0.8)], c)
			_poly([Vector2(-0.08, 0.6), Vector2(0.08, 0.6), Vector2(0.08, 0.69), Vector2(-0.08, 0.69)], c.darkened(0.15))
			for v: Vector2 in [Vector2(-0.12, 0.85), Vector2(0.1, 0.95), Vector2(-0.05, 1.1), Vector2(0.14, 1.3), Vector2(-0.18, 1.45)]:
				_ellipse(_p(v.x, v.y), 0.025, 0.025, UI.GOLD)
		"shirt":
			for sx: float in [-1.0, 1.0]:
				_blob(_p(0.28 * sx, 0.84), 0.095, 0.12, c)
			_poly([Vector2(-0.2, 0.66), Vector2(0.2, 0.66), Vector2(0.31, 0.78), Vector2(0.29, 1.25), Vector2(-0.29, 1.25), Vector2(-0.31, 0.78)], c)
			_poly([Vector2(-0.1, 0.65), Vector2(0.0, 0.72), Vector2(-0.06, 0.78)], c.lightened(0.4))
			_poly([Vector2(0.1, 0.65), Vector2(0.0, 0.72), Vector2(0.06, 0.78)], c.lightened(0.4))
			_poly([Vector2(0.08, 0.86), Vector2(0.18, 0.86), Vector2(0.18, 0.96), Vector2(0.08, 0.96)], c.darkened(0.1))
		"school":
			for sx: float in [-1.0, 1.0]:
				_blob(_p(0.28 * sx, 0.84), 0.095, 0.12, white)
			_poly([Vector2(-0.2, 0.66), Vector2(0.2, 0.66), Vector2(0.31, 0.78), Vector2(0.29, 1.22), Vector2(-0.29, 1.22), Vector2(-0.31, 0.78)], white)
			_poly([Vector2(-0.25, 1.18), Vector2(0.25, 1.18), Vector2(0.26, 1.42), Vector2(0.03, 1.42), Vector2(0.0, 1.3), Vector2(-0.03, 1.42), Vector2(-0.26, 1.42)], c)
			# Khăn quàng đỏ
			_poly([Vector2(-0.14, 0.66), Vector2(0.14, 0.66), Vector2(0.0, 0.76)], Color("#d6333f"))
			_poly([Vector2(-0.02, 0.74), Vector2(0.04, 0.74), Vector2(0.06, 0.92), Vector2(0.0, 0.9)], Color("#d6333f"))
		"apron":
			_poly([Vector2(-0.18, 0.7), Vector2(0.18, 0.7), Vector2(0.27, 1.38), Vector2(-0.27, 1.38)], c)
			_poly([Vector2(-0.1, 1.05), Vector2(0.1, 1.05), Vector2(0.1, 1.17), Vector2(-0.1, 1.17)], c.darkened(0.12))
			# Thước dây vắt cổ
			var tape := PackedVector2Array([_p(-0.2, 1.1), _p(-0.16, 0.8), _p(-0.08, 0.66), _p(0.08, 0.66), _p(0.16, 0.8), _p(0.2, 1.1)])
			draw_polyline(tape, Color("#f5d76e"), _u * 0.035, true)


func _draw_fit(tex: Texture2D, area: Rect2, modulate_color: Color) -> void:
	var ts := tex.get_size()
	var s := minf(area.size.x / ts.x, area.size.y / ts.y)
	var draw_size := ts * s
	var pos := area.position + Vector2((area.size.x - draw_size.x) / 2.0, area.size.y - draw_size.y)
	draw_texture_rect(tex, Rect2(pos, draw_size), false, modulate_color)


func _draw_name(rect: Rect2) -> void:
	var font := get_theme_default_font()
	var fs := 44
	var text_w := font.get_string_size(cat_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pill := Rect2(rect.position.x + (rect.size.x - text_w) / 2.0 - 28, rect.position.y, text_w + 56, rect.size.y)
	UI.style(Color(1, 1, 1, 0.85), 30).draw(get_canvas_item(), pill)
	var baseline := pill.position.y + (pill.size.y + font.get_ascent(fs) - font.get_descent(fs)) / 2.0
	draw_string(font, Vector2(pill.position.x, baseline), cat_name, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, fs, UI.TEXT)
