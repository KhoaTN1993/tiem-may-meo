extends Control
## Mèo thợ may vẽ bằng code: bốn giống mèo (Mun, Mướp, Bông, Vàng), mặc được đồ đã may.
## Dùng ở menu (mèo lớn) và tủ đồ (mèo nhỏ). Có chớp mắt, lắc đuôi, nhún nhẹ.

## 0 Mun, 1 Mướp, 2 Bông, 3 Vàng (cùng thứ tự với Lang.CATS)
@export var cat := 3
## -1 là không mặc gì, còn lại là chỉ số trong OUTFIT_STYLE
@export var outfit := -1
@export var animated := true
## Phủ mờ khi chưa mở khoá trong tủ đồ
@export var locked := false

const FUR := [Color("3A3340"), Color("A9A39B"), Color("F7F1EA"), Color("F2A65A")]
const STRIPE := [Color("2A2430"), Color("6E655C"), Color("E8DCCF"), Color("D9823B")]
const EAR_IN := Color("F4A7B0")

## Màu chính, màu phụ, kiểu (0 áo, 1 váy, 2 khăn, 3 áo dài Tết) cho từng bộ đồ trong Lang.OUTFITS,
## thêm bộ áo dài Tết ở cuối
const OUTFIT_STYLE := [
	[Color("F28AB0"), Color("FFE3EE"), 0], [Color("5B8BD9"), Color("D9E6FA"), 0], [Color("F7D35C"), Color("E86A8A"), 1],
	[Color("3E8EDE"), Color("A8CDF2"), 0], [Color("E5484D"), Color("FFFFFF"), 2], [Color("F2B33D"), Color("8B5A3C"), 0],
	[Color("9B5DE5"), Color("F2B33D"), 1], [Color("8D6E63"), Color("F5E6D3"), 0],
	[Color("D7263D"), Color("F7C548"), 3],  # 8: áo dài Tết (sự kiện Tết, Progress.TET_OUTFIT)
]

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_t = randf() * 3.0


func _process(delta: float) -> void:
	if not animated:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.28
	c.y -= r * 0.4
	var fur: Color = FUR[cat % 4]
	var stripe: Color = STRIPE[cat % 4]
	var ink := Color("2B1E16") if cat != 0 else Color("F2E9DC")
	c.y += sin(_t * 2.0) * r * 0.025

	# đuôi lắc sau lưng
	var tail_base := c + Vector2(r * 0.6, r * 1.45)
	var sway := sin(_t * 1.6) * 0.35
	var pts := PackedVector2Array()
	for k in 12:
		var f := k / 11.0
		pts.append(tail_base + Vector2(r * (0.2 + f * 0.55), -r * f * 0.9).rotated(sway * f))
	draw_polyline(pts, _out(fur), r * 0.2, true)
	draw_polyline(pts, fur, r * 0.14, true)

	# thân
	var body_c := c + Vector2(0, r * 1.25)
	_ellipse(body_c, r * 0.78 + 4.0, r * 0.62 + 4.0, _out(fur))
	_ellipse(body_c, r * 0.78, r * 0.62, fur)
	_ellipse(body_c + Vector2(0, r * 0.12), r * 0.42, r * 0.4, fur.lightened(0.18))
	if outfit >= 0:
		_draw_outfit(body_c, r)
	for sx in [-1.0, 1.0]:
		_ellipse(body_c + Vector2(sx * r * 0.32, r * 0.55), r * 0.17, r * 0.12, fur.lightened(0.1))

	# tai
	for sx in [-1.0, 1.0]:
		var ear := PackedVector2Array([c + Vector2(sx * r * 0.92, -r * 0.25), c + Vector2(sx * r * 0.72, -r * 1.15), c + Vector2(sx * r * 0.18, -r * 0.82)])
		draw_colored_polygon(_grow(ear, c, 4.0), _out(fur))
		draw_colored_polygon(ear, fur)
		draw_colored_polygon(PackedVector2Array([c + Vector2(sx * r * 0.8, -r * 0.4), c + Vector2(sx * r * 0.7, -r * 0.95), c + Vector2(sx * r * 0.36, -r * 0.75)]), EAR_IN)
	# đầu
	_ellipse(c, r * 1.02 + 4.0, r * 0.9 + 4.0, _out(fur))
	_ellipse(c, r * 1.02, r * 0.9, fur)
	# vằn (mướp, vàng) hoặc đốm (bông)
	if cat == 1 or cat == 3:
		for k in 3:
			var x := (k - 1) * r * 0.22
			draw_line(c + Vector2(x, -r * 0.88), c + Vector2(x * 0.8, -r * 0.55), stripe, r * 0.09)
		for sx in [-1.0, 1.0]:
			draw_line(c + Vector2(sx * r * 0.98, 0.0), c + Vector2(sx * r * 0.72, r * 0.05), stripe, r * 0.07)
			draw_line(c + Vector2(sx * r * 0.96, r * 0.2), c + Vector2(sx * r * 0.74, r * 0.2), stripe, r * 0.07)
	elif cat == 2:
		_ellipse(c + Vector2(-r * 0.5, -r * 0.45), r * 0.3, r * 0.24, Color("E0A060"))
		_ellipse(c + Vector2(r * 0.6, -r * 0.6), r * 0.18, r * 0.15, Color("4A3F3A"))
	_ellipse(c + Vector2(0, r * 0.32), r * 0.42, r * 0.3, fur.lightened(0.22) if cat != 2 else Color.WHITE)

	# mắt tròn có ánh sáng, chớp mắt mỗi 3,4 giây
	var blink := animated and fmod(_t, 3.4) > 3.25
	for sx in [-1.0, 1.0]:
		var e := c + Vector2(sx * r * 0.4, -r * 0.08)
		if blink:
			draw_arc(e + Vector2(0, -r * 0.04), r * 0.13, 0.2, PI - 0.2, 10, ink, r * 0.05, true)
		else:
			_ellipse(e, r * 0.15, r * 0.18, ink)
			draw_circle(e + Vector2(-r * 0.05, -r * 0.07), r * 0.055, Color.WHITE)
			draw_circle(e + Vector2(r * 0.05, r * 0.05), r * 0.025, Color(1, 1, 1, 0.8))
		_ellipse(c + Vector2(sx * r * 0.62, r * 0.22), r * 0.13, r * 0.08, Color(1, 0.55, 0.6, 0.45))
	var nose := c + Vector2(0, r * 0.18)
	draw_colored_polygon(PackedVector2Array([nose + Vector2(-r * 0.08, -r * 0.03), nose + Vector2(r * 0.08, -r * 0.03), nose + Vector2(0, r * 0.06)]), Color("E0677A"))
	draw_arc(nose + Vector2(-r * 0.07, r * 0.08), r * 0.07, 0.0, PI, 8, ink, r * 0.035, true)
	draw_arc(nose + Vector2(r * 0.07, r * 0.08), r * 0.07, 0.0, PI, 8, ink, r * 0.035, true)
	for sx in [-1.0, 1.0]:
		for k in [-1.0, 0.0, 1.0]:
			draw_line(c + Vector2(sx * r * 0.45, r * 0.26 + k * r * 0.05), c + Vector2(sx * r * 1.15, r * (0.18 + k * 0.12)), Color(ink, 0.55), maxf(1.5, r * 0.018), true)
	# thước dây quàng cổ (mèo thợ may)
	var neck := c + Vector2(0, r * 0.82)
	draw_line(neck + Vector2(-r * 0.6, 0), neck + Vector2(r * 0.6, 0), Color("F2B33D"), r * 0.1)
	for i in 7:
		var x := -r * 0.5 + i * r * 0.165
		draw_line(neck + Vector2(x, -r * 0.04), neck + Vector2(x, r * 0.01), Color("4A3426"), maxf(1.0, r * 0.02))
	draw_line(neck + Vector2(r * 0.45, 0), neck + Vector2(r * 0.55, r * 0.4), Color("F2B33D"), r * 0.1)

	if locked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.99, 0.95, 0.9, 0.72))


func _draw_outfit(bc: Vector2, r: float) -> void:
	var st: Array = OUTFIT_STYLE[outfit % OUTFIT_STYLE.size()]
	var main: Color = st[0]
	var sub: Color = st[1]
	match int(st[2]):
		0:  # áo: thân bo tròn, cổ và nút
			_ellipse(bc + Vector2(0, -r * 0.05), r * 0.74, r * 0.5, main)
			draw_colored_polygon(PackedVector2Array([bc + Vector2(-r * 0.2, -r * 0.55), bc + Vector2(r * 0.2, -r * 0.55), bc + Vector2(0, -r * 0.25)]), sub)
			for k in 3:
				draw_circle(bc + Vector2(0, -r * 0.18 + k * r * 0.17), r * 0.045, sub)
			if outfit == 1:  # áo kẻ
				for k in 4:
					var x := -r * 0.5 + k * r * 0.33
					draw_line(bc + Vector2(x, -r * 0.45), bc + Vector2(x, r * 0.35), Color(sub, 0.7), r * 0.04)
		1:  # váy xoè có hoa
			draw_colored_polygon(PackedVector2Array([bc + Vector2(-r * 0.45, -r * 0.5), bc + Vector2(r * 0.45, -r * 0.5), bc + Vector2(r * 0.85, r * 0.5), bc + Vector2(-r * 0.85, r * 0.5)]), main)
			for k in 5:
				draw_circle(bc + Vector2(-r * 0.55 + k * r * 0.28, r * (0.05 + 0.2 * (k % 2))), r * 0.07, sub)
		3:  # áo dài Tết: thân dài hai vạt, cổ đứng, hoa văn vàng, cài một bông mai
			draw_colored_polygon(PackedVector2Array([bc + Vector2(-r * 0.42, -r * 0.55), bc + Vector2(r * 0.42, -r * 0.55),
				bc + Vector2(r * 0.62, r * 0.62), bc + Vector2(r * 0.08, r * 0.7), bc + Vector2(0, r * 0.2),
				bc + Vector2(-r * 0.08, r * 0.7), bc + Vector2(-r * 0.62, r * 0.62)]), main)
			draw_rect(Rect2(bc + Vector2(-r * 0.16, -r * 0.62), Vector2(r * 0.32, r * 0.12)), sub)
			for k in 4:
				var y := -r * 0.32 + k * r * 0.24
				draw_arc(bc + Vector2(-r * 0.22, y), r * 0.08, 0, TAU, 12, sub, r * 0.03)
				draw_arc(bc + Vector2(r * 0.22, y), r * 0.08, 0, TAU, 12, sub, r * 0.03)
			var fl := bc + Vector2(r * 0.32, -r * 0.42)
			for k in 5:
				var a := TAU * k / 5.0 - PI / 2
				draw_circle(fl + Vector2(cos(a), sin(a)) * r * 0.07, r * 0.06, Color("FFD23F"))
			draw_circle(fl, r * 0.04, Color("E07A1F"))
		2:  # khăn quàng
			_ellipse(bc + Vector2(0, -r * 0.48), r * 0.62, r * 0.16, main)
			draw_colored_polygon(PackedVector2Array([bc + Vector2(r * 0.2, -r * 0.45), bc + Vector2(r * 0.45, -r * 0.45), bc + Vector2(r * 0.4, r * 0.25), bc + Vector2(r * 0.18, r * 0.2)]), main)
			for k in 3:
				draw_line(bc + Vector2(r * 0.2, -r * 0.3 + k * r * 0.18), bc + Vector2(r * 0.43, -r * 0.3 + k * r * 0.18), sub, r * 0.04)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _out(fur: Color) -> Color:
	return fur.darkened(0.45)


func _grow(poly: PackedVector2Array, center: Vector2, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(p + (p - center).normalized() * by)
	return out
