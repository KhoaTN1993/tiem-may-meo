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
## Biểu cảm: "" (bình thường), "happy", "sad", "surprised".
var mood: String = ""
## Vẽ bóng mờ dưới chân.
var show_shadow: bool = true

var _texture: Texture2D = null
var _garment_texture: Texture2D = null
var _u: float = 1.0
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
func wear(id: String, color: Color) -> void:
	garment_id = id
	garment_color = color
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


## Hình elip có viền đậm.
func _blob(c: Vector2, rx: float, ry: float, color: Color) -> void:
	_ellipse(c, rx + 0.014, ry + 0.014, color.darkened(0.4))
	_ellipse(c, rx, ry, color)


func _poly(points: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for v: Vector2 in points:
		pts.append(_p(v.x, v.y))
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, color.darkened(0.35), maxf(2.0, _u * 0.012), true)


func _draw_cat() -> void:
	var line := fur.darkened(0.4)
	# Đuôi
	var tail := PackedVector2Array([_p(0.18, 1.42), _p(0.34, 1.36), _p(0.44, 1.2), _p(0.43, 1.0), _p(0.38, 0.92)])
	draw_polyline(tail, line, _u * 0.11, true)
	draw_polyline(tail, fur, _u * 0.08, true)
	# Chân
	for sx: float in [-1.0, 1.0]:
		_blob(_p(0.11 * sx, 1.46), 0.085, 0.2, fur)
		_blob(_p(0.12 * sx, 1.63), 0.105, 0.055, fur.lightened(0.15))
	# Thân + bụng
	_blob(_p(0.0, 1.05), 0.27, 0.4, fur)
	_ellipse(_p(0.0, 1.1), 0.16, 0.27, fur.lightened(0.3))
	# Tay
	for sx: float in [-1.0, 1.0]:
		_blob(_p(0.27 * sx, 0.98), 0.075, 0.23, fur)
	if garment_shape != "":
		_draw_garment()
	# Tai
	for sx: float in [-1.0, 1.0]:
		_poly([Vector2(0.27 * sx, 0.36), Vector2(0.23 * sx, 0.05), Vector2(0.05 * sx, 0.19)], fur)
		_poly([Vector2(0.22 * sx, 0.3), Vector2(0.2 * sx, 0.12), Vector2(0.1 * sx, 0.2)], Color("#f7b6c8"))
	# Đầu
	_blob(_p(0.0, 0.4), 0.3, 0.26, fur)
	# Má hồng
	for sx: float in [-1.0, 1.0]:
		_ellipse(_p(0.17 * sx, 0.47), 0.05, 0.03, Color(1.0, 0.55, 0.65, 0.55))
	var w := maxf(2.0, _u * 0.01)
	_draw_face(line, w)
	# Ria
	for sx: float in [-1.0, 1.0]:
		draw_line(_p(0.13 * sx, 0.46), _p(0.3 * sx, 0.43), line, w, true)
		draw_line(_p(0.13 * sx, 0.48), _p(0.3 * sx, 0.5), line, w, true)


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
			for sx: float in [-1.0, 1.0]:
				_ellipse(_p(0.1 * sx, 0.38), 0.04, 0.048, eye)
				_ellipse(_p(0.1 * sx + 0.012, 0.365), 0.013, 0.013, Color.WHITE)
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
