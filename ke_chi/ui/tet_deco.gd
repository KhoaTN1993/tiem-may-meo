class_name TetDeco
extends Control
## Trang trí dịp Tết, vẽ bằng code: hai đèn lồng đỏ treo hai góc trên, cành mai vàng ở góc dưới
## và vài cánh mai rơi chậm. Không bắt chuột, đặt ngay sau nền.

const RED := Color("D7263D")
const RED_DARK := Color("8E1A26")
const GOLD := Color("F7C548")
const MAI := Color("FFD23F")
const BRANCH := Color("5A3A28")

var animate := true
## Vị trí ngang hai đèn lồng (tỉ lệ bề ngang), màn chơi dời vào để không che nút
var lantern_x := [0.09, 0.91]
var _t := 0.0
var _petals: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	for i in 14:
		_petals.append([rng.randf(), rng.randf(), rng.randf_range(0.02, 0.05), rng.randf() * TAU])


func _process(delta: float) -> void:
	if not animate or not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0:
		return
	var s := w / 1080.0
	_lantern(Vector2(w * lantern_x[0], 0), 50 * s, s * 0.7, sin(_t * 1.3) * 0.06)
	_lantern(Vector2(w * lantern_x[1], 0), 20 * s, s * 0.6, sin(_t * 1.1 + 1.0) * 0.06)
	_branch(Vector2(0, h * 0.97), s)
	for p in _petals:
		var y: float = fmod(p[1] + _t * p[2], 1.0) * h
		var x: float = p[0] * w + sin(_t + p[3]) * 30 * s
		_flower(Vector2(x, y), 11 * s, Color(MAI, 0.55))


func _lantern(top: Vector2, cord: float, s: float, swing: float) -> void:
	draw_line(top, top + Vector2(0, cord), GOLD, 3 * s)
	draw_set_transform(top + Vector2(0, cord), swing, Vector2.ONE)
	var c := Vector2(0, 70 * s)
	draw_rect(Rect2(Vector2(-34, 0) * s, Vector2(68, 16) * s), GOLD)
	var pts := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		pts.append(c + Vector2(cos(a) * 78 * s, sin(a) * 58 * s))
	draw_colored_polygon(pts, RED)
	for k in [-1, 1]:
		draw_line(c + Vector2(k * 40 * s, -48 * s), c + Vector2(k * 40 * s, 48 * s), RED_DARK, 3 * s)
	draw_line(c + Vector2(0, -58 * s), c + Vector2(0, 58 * s), RED_DARK, 3 * s)
	draw_rect(Rect2(Vector2(-34, 124) * s, Vector2(68, 16) * s), GOLD)
	for k in 5:
		draw_line(Vector2((-20 + k * 10) * s, 140 * s), Vector2((-20 + k * 10) * s, 190 * s), GOLD, 3 * s)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _branch(root: Vector2, s: float) -> void:
	var pts := [root, root + Vector2(140, -120) * s, root + Vector2(260, -170) * s, root + Vector2(330, -290) * s]
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], BRANCH, (14 - i * 3) * s)
	var twigs := [[pts[1], pts[1] + Vector2(-10, -110) * s], [pts[2], pts[2] + Vector2(120, -10) * s]]
	for tw in twigs:
		draw_line(tw[0], tw[1], BRANCH, 6 * s)
	var spots := [pts[1] + Vector2(-8, -100) * s, pts[2] + Vector2(110, -8) * s, pts[3], pts[2] + Vector2(30, -60) * s,
		pts[1] + Vector2(50, -30) * s, pts[3] + Vector2(-50, 40) * s, pts[2] + Vector2(60, -30) * s]
	for sp in spots:
		_flower(sp, 22 * s, MAI)


func _flower(c: Vector2, r: float, col: Color) -> void:
	for k in 5:
		var a := TAU * k / 5.0 - PI / 2
		draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.62, r * 0.5, col)
	draw_circle(c, r * 0.3, Color("E07A1F", col.a))
