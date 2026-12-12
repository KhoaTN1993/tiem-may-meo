extends Minigame
## Mini-game CẮT: giữ ngón tay kéo theo đường phấn nét đứt trong 10 giây.
## Đường phấn theo kiểu đồ (params "cut_shape", mặc định thân áo); "time_factor" đổi thời gian (đơn gấp ít hơn);
## "cut_slack" (kéo vàng) nới thêm vài px trước khi trừ điểm lệch.
## Điểm = phần đường đã cắt qua × độ chính xác (khoảng cách trung bình tới đường phấn).

const DURATION := 10.0
## Hình thân áo, toạ độ 0..1 trong ô vuông, khép kín (điểm cuối = điểm đầu).
const SHAPE: Array[Vector2] = [
	Vector2(0.32, 0.1), Vector2(0.42, 0.15), Vector2(0.5, 0.17), Vector2(0.58, 0.15),
	Vector2(0.68, 0.1), Vector2(0.92, 0.25), Vector2(0.84, 0.4), Vector2(0.74, 0.35),
	Vector2(0.74, 0.92), Vector2(0.26, 0.92), Vector2(0.26, 0.35), Vector2(0.16, 0.4),
	Vector2(0.08, 0.25), Vector2(0.32, 0.1),
]
const COVER_RADIUS := 48.0

var _fabric := Rect2()
var _path := PackedVector2Array()
var _dense := PackedVector2Array()
var _covered := PackedByteArray()
var _covered_count := 0
var _strokes: Array[PackedVector2Array] = []
var _dist_sum := 0.0
var _dist_n := 0
var _cutting := false
var _started := false
var _duration := DURATION
var _time_left := DURATION
var _shape: Array[Vector2] = []
var _color := Color("#f6d6e0")
var _chalk := Color.WHITE
var _title: Label
var _hint: Label
var _anim := 0.0


func _ready() -> void:
	_color = Color(str(param("fabric_color", "#f29bb8")))
	_duration = DURATION * float(param("time_factor", 1.0))
	_time_left = _duration
	_shape = SHAPE.duplicate()
	var custom: Array = param("cut_shape", [])
	if custom.size() >= 4:
		_shape.clear()
		for pt: Variant in custom:
			var xy: Array = pt
			_shape.append(Vector2(float(xy[0]), float(xy[1])))
	_chalk = Color("#3f63c9") if _color.get_luminance() > 0.65 else Color.WHITE
	_title = UI.label("Cắt vải", 64, UI.ROSE)
	add_child(_title)
	var hint_text := "Đặt ngón tay vào chấm tròn, giữ và kéo theo nét đứt"
	if float(param("cut_slack", 0.0)) > 0.0:
		hint_text += "\nKéo vàng: lệch một chút vẫn được điểm cao"
	_hint = UI.label(hint_text, 42)
	add_child(_hint)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_title.position = Vector2(0, 30)
	_title.size = Vector2(size.x, 90)
	_hint.position = Vector2(60, size.y - 170)
	_hint.size = Vector2(size.x - 120, 150)
	_fabric = Rect2(60, 210, size.x - 120, size.y - 210 - 240)
	var side := minf(_fabric.size.x, _fabric.size.y) * 0.96
	var origin := _fabric.get_center() - Vector2(side, side) / 2.0
	_path = PackedVector2Array()
	for v: Vector2 in _shape:
		_path.append(origin + v * side)
	_dense = PackedVector2Array()
	for i in _path.size() - 1:
		var a := _path[i]
		var b := _path[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / 18.0))
		for s in steps:
			_dense.append(a.lerp(b, float(s) / steps))
	_covered = PackedByteArray()
	_covered.resize(_dense.size())
	_covered.fill(0)
	_covered_count = 0
	_strokes.clear()
	_dist_sum = 0.0
	_dist_n = 0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if pointer_pressed(event):
		_cutting = true
		_started = true
		_strokes.append(PackedVector2Array())
		_add_point((event as InputEventMouseButton).position)
		Audio.play("click")
	elif pointer_released(event):
		_cutting = false
	else:
		var mm := event as InputEventMouseMotion
		if mm and _cutting:
			_add_point(mm.position)


func _add_point(p: Vector2) -> void:
	if _strokes.is_empty():
		return
	var stroke: PackedVector2Array = _strokes[-1]
	if not stroke.is_empty() and p.distance_to(stroke[-1]) < 6.0:
		return
	stroke.append(p)
	_strokes[-1] = stroke
	_dist_sum += _distance_to_path(p)
	_dist_n += 1
	for i in _dense.size():
		if _covered[i] == 0 and _dense[i].distance_to(p) < COVER_RADIUS:
			_covered[i] = 1
			_covered_count += 1
	queue_redraw()
	if _coverage() >= 0.97:
		_end()


func _distance_to_path(p: Vector2) -> float:
	var best := INF
	for i in _path.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, _path[i], _path[i + 1])
		best = minf(best, q.distance_to(p))
	return best


func _coverage() -> float:
	return float(_covered_count) / maxf(1.0, _dense.size())


func _end() -> void:
	if _done:
		return
	_cutting = false
	var avg := _dist_sum / maxf(1.0, _dist_n)
	var slack := float(param("cut_slack", 0.0))
	var accuracy := clampf(1.0 - (avg - 12.0 - slack) / 70.0, 0.0, 1.0)
	var coverage := _coverage()
	UI.buzz(coverage > 0.9 and accuracy > 0.7)
	if coverage > 0.9 and accuracy > 0.7 and not _path.is_empty():
		UI.sparkle(self, _fabric.get_center(), Color("#ffd54a"), 40)
	Audio.play("ting" if coverage > 0.9 and accuracy > 0.7 else "star")
	finish(roundi(100.0 * coverage * (0.4 + 0.6 * accuracy)))


func _process(delta: float) -> void:
	_anim += delta
	if _started and not _done:
		_time_left -= delta
		if _time_left <= 0.0:
			_time_left = 0.0
			_end()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#e9c39b"))
	# Bàn cắt: vân gỗ
	for i in 9:
		draw_line(Vector2(0, 60 + i * 230), Vector2(size.x, 90 + i * 230), Color("#d8ac80"), 4.0)
	# Tấm vải: bóng đổ, vân sợi, mép sáng
	draw_rect(Rect2(_fabric.position + Vector2(10, 14), _fabric.size), Color(0.35, 0.18, 0.1, 0.22))
	draw_rect(_fabric, _color)
	UI.draw_weave(self, _fabric, _color)
	draw_line(_fabric.position + Vector2(8, 8), Vector2(_fabric.end.x - 8, _fabric.position.y + 8), Color(1, 1, 1, 0.35), 5.0)
	draw_rect(_fabric, _color.darkened(0.25), false, 6.0)
	# Thanh thời gian
	var bar := Rect2(60, 140, size.x - 120, 36)
	draw_rect(bar, Color(1, 1, 1, 0.6))
	var frac := _time_left / _duration
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), UI.GREEN.lerp(UI.ROSE, 1.0 - frac))
	# Đường phấn
	for i in _path.size() - 1:
		draw_dashed_line(_path[i], _path[i + 1], _chalk, 7.0, 22.0)
	# Đoạn đã cắt qua
	for i in _dense.size():
		if _covered[i] == 1:
			draw_circle(_dense[i], 7.0, Color(0.3, 0.75, 0.42, 0.9))
	# Vệt kéo
	for stroke in _strokes:
		if stroke.size() >= 2:
			draw_polyline(stroke, Color(0.2, 0.15, 0.2, 0.75), 9.0, true)
	# Chấm bắt đầu
	if not _started and not _path.is_empty():
		draw_circle(_path[0], 26.0 + sin(_anim * 6.0) * 8.0, Color(UI.ROSE, 0.8))
	# Phần trăm
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, _fabric.end.y + 52), "Đã cắt %d%%" % roundi(_coverage() * 100.0), HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, UI.TEXT)
