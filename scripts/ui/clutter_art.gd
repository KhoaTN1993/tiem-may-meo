class_name ClutterArt
extends RefCounted
## Vẽ bằng code các món đồ của trò Tìm đồ thất lạc (thứ tự khớp mục "items" trong data/corner.json, phần "tim_do").
## Mỗi món vẽ trong khung khoảng -50..50, rồi thu phóng theo cỡ thật. Có ảnh thật thì sau này thay ở đây.

const IDS := ["keo", "thuoc_day", "cuon_chi", "goi_kim", "cuc_ao", "ban_ui", "kinh", "chia_khoa", "tach_tra",
		"phan_may", "moc_ao", "de_khau", "so_do", "but_chi", "no_vai", "kim_bang", "dong_ho", "chuot_bong"]

const SILVER := Color("#b9c0c8")
const STEEL := Color("#7d8791")
const INK := Color("#3b2730")
const GOLDEN := Color("#e0a93b")


## Vẽ món kind ở pos, xoay rot (radian), cỡ px điểm ảnh.
static func draw_item(ci: CanvasItem, kind: int, pos: Vector2, rot: float, px: float, alpha: float = 1.0) -> void:
	ci.draw_set_transform(pos, rot, Vector2.ONE * px / 100.0)
	var a := alpha
	match IDS[kind % IDS.size()]:
		"keo":
			_poly(ci, [Vector2(-6, -4), Vector2(48, -10), Vector2(48, -6), Vector2(0, 4)], SILVER, a)
			_poly(ci, [Vector2(-6, 4), Vector2(48, 10), Vector2(48, 6), Vector2(0, -4)], STEEL.lightened(0.2), a)
			ci.draw_arc(Vector2(-26, -14), 12, 0, TAU, 20, _c("#e85d8a", a), 6.0, true)
			ci.draw_arc(Vector2(-26, 14), 12, 0, TAU, 20, _c("#e85d8a", a), 6.0, true)
			ci.draw_line(Vector2(-16, -9), Vector2(-4, -3), _c("#e85d8a", a), 6.0, true)
			ci.draw_line(Vector2(-16, 9), Vector2(-4, 3), _c("#e85d8a", a), 6.0, true)
			ci.draw_circle(Vector2(0, 0), 3.5, _c(INK, a))
		"thuoc_day":
			ci.draw_rect(Rect2(4, 14, 46, 14), _c("#f5d76e", a))
			for i in 6:
				ci.draw_line(Vector2(10 + i * 7, 14), Vector2(10 + i * 7, 20 if i % 2 else 24), _c(INK, a), 1.5)
			ci.draw_circle(Vector2(-6, 0), 32, _c("#e8b63a", a))
			ci.draw_circle(Vector2(-6, 0), 26, _c("#f5d76e", a))
			ci.draw_arc(Vector2(-6, 0), 18, 0, TAU, 24, _c("#d49b2a", a), 2.0, true)
			ci.draw_circle(Vector2(-6, 0), 8, _c("#9e9aa3", a))
		"cuon_chi":
			ci.draw_rect(Rect2(-17, -24, 34, 48), _c("#5d8fd8", a))
			for i in 7:
				ci.draw_line(Vector2(-17, -20 + i * 7), Vector2(17, -17 + i * 7), _c("#8fb3ea", a), 2.0)
			ci.draw_rect(Rect2(-24, -34, 48, 11), _c("#c9905a", a))
			ci.draw_rect(Rect2(-24, 23, 48, 11), _c("#c9905a", a))
			ci.draw_rect(Rect2(-24, -34, 48, 11), _c("#8a5a33", a), false, 2.0)
			ci.draw_rect(Rect2(-24, 23, 48, 11), _c("#8a5a33", a), false, 2.0)
		"goi_kim":
			_ellipse(ci, Vector2(0, 6), Vector2(38, 28), _c("#d6333f", a))
			_ellipse(ci, Vector2(-12, -2), Vector2(10, 6), Color(1, 1, 1, 0.35 * a))
			for k in 3:
				ci.draw_line(Vector2(0, 0), Vector2(-6 + k * 6, 6).normalized() * 0 + Vector2(-10 + k * 10, 14), _c("#a33039", a), 1.5)
			_poly(ci, [Vector2(-12, -20), Vector2(0, -32), Vector2(12, -20), Vector2(0, -16)], _c("#4caf6a", a), 1.0)
			for v: Vector2 in [Vector2(-18, -6), Vector2(8, -12), Vector2(22, 0)]:
				ci.draw_line(v, v + Vector2(v.x * 0.3, -22), _c("#b0bec5", a), 2.5)
				ci.draw_circle(v + Vector2(v.x * 0.3, -22), 5, _c(GOLDEN, a))
		"cuc_ao":
			ci.draw_circle(Vector2.ZERO, 30, _c("#8f5bd1", a))
			ci.draw_circle(Vector2.ZERO, 25, _c("#b98be0", a))
			ci.draw_arc(Vector2.ZERO, 17, 0, TAU, 24, _c("#8f5bd1", a), 2.5, true)
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					ci.draw_circle(Vector2(sx * 7, sy * 7), 3.5, _c("#5a347f", a))
			ci.draw_circle(Vector2(-12, -12), 4, Color(1, 1, 1, 0.6 * a))
		"ban_ui":
			_poly(ci, [Vector2(-44, 18), Vector2(44, 18), Vector2(30, -8), Vector2(-36, -8)], _c(SILVER, a), 1.0)
			_poly(ci, [Vector2(-38, -8), Vector2(28, -8), Vector2(18, -20), Vector2(-34, -20)], _c("#4f9ad6", a), 1.0)
			ci.draw_line(Vector2(-28, -20), Vector2(-24, -36), _c(INK, a), 7.0, true)
			ci.draw_line(Vector2(-24, -36), Vector2(14, -36), _c(INK, a), 7.0, true)
			ci.draw_line(Vector2(14, -36), Vector2(12, -20), _c(INK, a), 7.0, true)
			ci.draw_line(Vector2(-40, 18), Vector2(40, 18), _c(STEEL, a), 3.0)
			ci.draw_circle(Vector2(-14, -2), 4, _c("#f2766a", a))
		"kinh":
			for sx: float in [-1.0, 1.0]:
				ci.draw_circle(Vector2(sx * 20, 0), 15, Color(0.75, 0.9, 1.0, 0.45 * a))
				ci.draw_arc(Vector2(sx * 20, 0), 15, 0, TAU, 24, _c(INK, a), 4.0, true)
				ci.draw_line(Vector2(sx * 35, -4), Vector2(sx * 48, -12), _c(INK, a), 3.5, true)
			ci.draw_arc(Vector2(0, 2), 6, PI * 1.1, PI * 1.9, 10, _c(INK, a), 3.5, true)
		"chia_khoa":
			ci.draw_arc(Vector2(-26, 0), 14, 0, TAU, 24, _c(GOLDEN, a), 6.0, true)
			ci.draw_rect(Rect2(-13, -4, 52, 8), _c(GOLDEN, a))
			ci.draw_rect(Rect2(22, 4, 6, 10), _c(GOLDEN, a))
			ci.draw_rect(Rect2(32, 4, 6, 14), _c(GOLDEN, a))
			ci.draw_line(Vector2(-10, -2), Vector2(36, -2), Color(1, 1, 1, 0.5 * a), 1.5)
		"tach_tra":
			_ellipse(ci, Vector2(0, 26), Vector2(42, 10), _c("#e9e4dc", a))
			_poly(ci, [Vector2(-26, -20), Vector2(26, -20), Vector2(18, 22), Vector2(-18, 22)], _c("#fbfbfb", a), 1.0)
			ci.draw_rect(Rect2(-24, -10, 48, 6), _c("#5d8fd8", a))
			ci.draw_arc(Vector2(28, 0), 10, -PI / 2.0, PI / 2.0, 12, _c("#d8d2c8", a), 5.0, true)
			_ellipse(ci, Vector2(0, -20), Vector2(26, 6), _c("#b5793b", a))
			ci.draw_line(Vector2(-6, -32), Vector2(-2, -44), Color(1, 1, 1, 0.6 * a), 3.0, true)
			ci.draw_line(Vector2(6, -32), Vector2(10, -44), Color(1, 1, 1, 0.6 * a), 3.0, true)
		"phan_may":
			_poly(ci, [Vector2(0, -34), Vector2(32, 22), Vector2(-32, 22)], _c("#7fb8e6", a), 1.0)
			_poly(ci, [Vector2(0, -24), Vector2(22, 15), Vector2(-22, 15)], _c("#a9d2f2", a), 1.0)
		"moc_ao":
			ci.draw_arc(Vector2(0, -30), 8, PI, TAU * 0.9, 12, _c(STEEL, a), 4.0, true)
			ci.draw_line(Vector2(0, -22), Vector2(0, -14), _c(STEEL, a), 4.0)
			var hp := PackedVector2Array([Vector2(0, -14), Vector2(46, 18), Vector2(-46, 18), Vector2(0, -14)])
			ci.draw_polyline(hp, _c("#b07a4f", a), 7.0, true)
		"de_khau":
			_poly(ci, [Vector2(-20, 26), Vector2(20, 26), Vector2(16, -16), Vector2(-16, -16)], _c(SILVER, a), 1.0)
			_ellipse(ci, Vector2(0, -16), Vector2(16, 12), _c(SILVER.lightened(0.15), a))
			for y in 3:
				for x in 4:
					ci.draw_circle(Vector2(-11 + x * 7.5, -4 + y * 9), 2, _c(STEEL, a))
			ci.draw_rect(Rect2(-21, 22, 42, 6), _c(GOLDEN, a))
		"so_do":
			ci.draw_rect(Rect2(-28, -38, 58, 76), _c("#f29bb8", a))
			ci.draw_rect(Rect2(-28, -38, 58, 76), _c("#c45f84", a), false, 2.5)
			ci.draw_rect(Rect2(-10, -22, 32, 16), _c("#fff6e8", a))
			ci.draw_line(Vector2(-6, -14), Vector2(18, -14), _c(INK, a), 2.0)
			for i in 6:
				ci.draw_arc(Vector2(-28, -30 + i * 12), 5, PI * 0.5, PI * 1.5, 8, _c(STEEL, a), 2.5)
		"but_chi":
			ci.draw_rect(Rect2(-38, -10, 62, 20), _c("#f5c84b", a))
			ci.draw_line(Vector2(-38, -3), Vector2(24, -3), _c("#e0a93b", a), 3.0)
			_poly(ci, [Vector2(24, -10), Vector2(46, 0), Vector2(24, 10)], _c("#f0d2a8", a), 1.0)
			_poly(ci, [Vector2(38, -3.5), Vector2(46, 0), Vector2(38, 3.5)], _c(INK, a), 1.0)
			ci.draw_rect(Rect2(-50, -10, 12, 20), _c("#f29bb8", a))
			ci.draw_rect(Rect2(-41, -10, 5, 20), _c(SILVER, a))
		"no_vai":
			_poly(ci, [Vector2(0, 0), Vector2(-40, -22), Vector2(-40, 22)], _c("#e85d8a", a), 1.0)
			_poly(ci, [Vector2(0, 0), Vector2(40, -22), Vector2(40, 22)], _c("#e85d8a", a), 1.0)
			_poly(ci, [Vector2(-4, 4), Vector2(-16, 34), Vector2(-6, 32)], _c("#c94474", a), 1.0)
			_poly(ci, [Vector2(4, 4), Vector2(16, 34), Vector2(6, 32)], _c("#c94474", a), 1.0)
			ci.draw_circle(Vector2.ZERO, 9, _c("#c94474", a))
		"kim_bang":
			ci.draw_line(Vector2(-34, 10), Vector2(30, 10), _c(STEEL, a), 6.0, true)
			ci.draw_line(Vector2(-34, 10), Vector2(30, -8), _c(SILVER, a), 6.0, true)
			ci.draw_arc(Vector2(-38, 3), 9, PI * 0.35, PI * 1.65, 12, _c(STEEL, a), 6.0, true)
			ci.draw_rect(Rect2(24, -14, 22, 30), _c("#e0a93b", a))
			ci.draw_rect(Rect2(24, -14, 22, 30), _c("#a8782a", a), false, 2.5)
		"dong_ho":
			ci.draw_arc(Vector2(0, -36), 7, 0, TAU, 14, _c(GOLDEN, a), 4.0, true)
			ci.draw_circle(Vector2(0, 0), 29, _c(GOLDEN, a))
			ci.draw_circle(Vector2(0, 0), 23, _c("#fff8ec", a))
			for i in 12:
				var ang := TAU * i / 12.0
				ci.draw_line(Vector2(cos(ang), sin(ang)) * 18, Vector2(cos(ang), sin(ang)) * 21, _c(INK, a), 2.0)
			ci.draw_line(Vector2.ZERO, Vector2(0, -15), _c(INK, a), 3.0)
			ci.draw_line(Vector2.ZERO, Vector2(10, 4), _c(INK, a), 3.0)
		"chuot_bong":
			ci.draw_arc(Vector2(34, 6), 14, -PI * 0.5, PI * 0.6, 12, _c("#e5738f", a), 3.0, true)
			_ellipse(ci, Vector2(0, 4), Vector2(34, 22), _c("#a9a3b0", a))
			ci.draw_circle(Vector2(-20, -16), 11, _c("#a9a3b0", a))
			ci.draw_circle(Vector2(-20, -16), 6, _c("#f29bb8", a))
			ci.draw_circle(Vector2(-32, 0), 4, _c(INK, a))
			ci.draw_circle(Vector2(-36, 8), 3, _c("#e5738f", a))
			ci.draw_line(Vector2(-4, 18), Vector2(-4, 26), _c("#8a8492", a), 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _c(col: Variant, a: float) -> Color:
	var c := Color(col) if col is Color else Color(str(col))
	c.a *= a
	return c


static func _poly(ci: CanvasItem, pts: Array, col: Variant, a: float) -> void:
	var p := PackedVector2Array(pts)
	var c := _c(col, a)
	ci.draw_colored_polygon(p, c)
	p.append(p[0])
	ci.draw_polyline(p, c.darkened(0.3), 2.0, true)


static func _ellipse(ci: CanvasItem, center: Vector2, r: Vector2, col: Color, n: int = 28) -> void:
	var p := PackedVector2Array()
	for i in n:
		var t := TAU * i / n
		p.append(center + Vector2(cos(t) * r.x, sin(t) * r.y))
	ci.draw_colored_polygon(p, col)
