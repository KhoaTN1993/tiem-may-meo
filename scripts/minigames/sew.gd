extends Minigame
## Mini-game MAY: giữ ngón tay để máy chạy (vải trượt xuống), di trái/phải để kim
## nằm trên đường may. Mũi đúng xanh, lệch đỏ. 12 giây. Điểm = tỉ lệ mũi đúng.
## Độ khó: params "sew_speed" (máy may mới làm nhỏ lại, vải dày và ngày càng về sau làm lớn lên),
## "sew_tolerance" (độ lệch kim cho phép, lụa khó hơn) và "time_factor" (đơn gấp ít thời gian hơn).

const DURATION := 12.0
const GAP := 36.0
const TOLERANCE := 55.0
const BASE_SPEED := 280.0

var _speed := BASE_SPEED
var _tolerance := TOLERANCE
var _duration := DURATION
var _was_ok := true
var _scroll := 0.0
var _next_stitch := 0.0
var _needle_x := 540.0
var _holding := false
var _started := false
var _time := 0.0
## Mỗi mũi: x = vị trí dọc trên vải, y = vị trí ngang của kim, z = 1 đúng / 0 lệch
var _stitches: Array[Vector3] = []
var _ok := 0
var _phase := 0.0
var _color := Color("#f6d6e0")
var _title: Label
var _hint: Label


func _ready() -> void:
	_speed = BASE_SPEED * float(param("sew_speed", 1.0))
	_tolerance = float(param("sew_tolerance", TOLERANCE))
	_duration = DURATION * float(param("time_factor", 1.0))
	_color = Color(str(param("fabric_color", "#f29bb8"))).lightened(0.15)
	_phase = randf() * TAU
	_title = UI.label("May", 64, UI.ROSE)
	add_child(_title)
	var hint_text := "Giữ ngón tay để máy chạy, đưa kim theo đường chỉ"
	if bool(param("fresh_thread", false)):
		hint_text += "\nChỉ mới từ Xâu kim: may êm tay hơn"
	if bool(param("gold_needle", false)):
		hint_text += "\nKim vàng: đường chỉ dễ giữ hơn"
	_hint = UI.label(hint_text, 42)
	add_child(_hint)
	resized.connect(_layout)
	_layout()
	_needle_x = _path_x(0.0)


func _exit_tree() -> void:
	Audio.loop_stop()


func _layout() -> void:
	_title.position = Vector2(0, 30)
	_title.size = Vector2(size.x, 90)
	_hint.position = Vector2(60, size.y - 180)
	_hint.size = Vector2(size.x - 120, 140)
	queue_redraw()


func _needle_y() -> float:
	return size.y * 0.6


func _path_x(w: float) -> float:
	return size.x / 2.0 + size.x * 0.2 * sin(w * 0.0055 + _phase) + size.x * 0.1 * sin(w * 0.0021 + 1.7 + _phase)


func _expected() -> float:
	return _duration * _speed / GAP


func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if pointer_pressed(event):
		_holding = true
		_started = true
		_needle_x = (event as InputEventMouseButton).position.x
		Audio.loop_start("sew")
	elif pointer_released(event):
		_holding = false
		Audio.loop_stop()
	else:
		var mm := event as InputEventMouseMotion
		if mm and _holding:
			_needle_x = mm.position.x


func _process(delta: float) -> void:
	if not _started or _done:
		return
	_time += delta
	if _holding:
		_scroll += _speed * delta
		while _scroll >= _next_stitch:
			var ok := absf(_needle_x - _path_x(_next_stitch)) < _tolerance
			_stitches.append(Vector3(_next_stitch, _needle_x, 1.0 if ok else 0.0))
			if ok:
				_ok += 1
			elif _was_ok:
				UI.buzz(false)
			_was_ok = ok
			_next_stitch += GAP
	if _time >= _duration:
		_holding = false
		Audio.loop_stop()
		Audio.play("ting")
		var final := roundi(_ok / _expected() * 100.0)
		if final >= 85:
			UI.sparkle(self, Vector2(_needle_x, _needle_y()), Color("#ffd54a"), 40)
		finish(final)
	queue_redraw()


func _screen_y(w: float) -> float:
	return _needle_y() - (w - _scroll)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#e9c39b"))
	var fabric := Rect2(90, 0, size.x - 180, size.y)
	draw_rect(Rect2(fabric.position + Vector2(12, 0), fabric.size), Color(0.35, 0.18, 0.1, 0.2))
	draw_rect(fabric, _color)
	# Vân vải trôi theo máy may
	var step := 16.0
	var off := fmod(_scroll, step)
	var dark := Color(_color.darkened(0.35), 0.1)
	var x := fabric.position.x + step / 2.0
	while x < fabric.end.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), dark, 2.0)
		x += step
	var yy := off - step
	while yy < size.y:
		draw_line(Vector2(fabric.position.x, yy), Vector2(fabric.end.x, yy), Color(_color.lightened(0.5), 0.12), 2.0)
		yy += step
	draw_line(Vector2(fabric.position.x, 0), Vector2(fabric.position.x, size.y), _color.darkened(0.25), 6.0)
	draw_line(Vector2(fabric.end.x, 0), Vector2(fabric.end.x, size.y), _color.darkened(0.25), 6.0)
	var guide := Color(0.25, 0.2, 0.3, 0.55)
	# Đường may (chấm chấm), từ trên xuống dưới màn hình
	var w_top := _scroll + _needle_y()
	var w_bottom := _scroll - (size.y - _needle_y())
	var w := floorf(w_bottom / 24.0) * 24.0
	while w <= w_top:
		draw_circle(Vector2(_path_x(w), _screen_y(w)), 5.0, guide)
		w += 24.0
	# Các mũi đã may
	for s in _stitches:
		var sy := _screen_y(s.x)
		if sy > size.y + 20.0:
			continue
		var col := UI.GREEN if s.z > 0.5 else Color("#e53935")
		draw_line(Vector2(s.y, sy - 13.0), Vector2(s.y, sy + 13.0), col, 7.0)
	# Máy may: đầu máy và kim
	var ny := _needle_y()
	var on_path := absf(_needle_x - _path_x(_scroll)) < _tolerance
	draw_rect(Rect2(_needle_x - 80, ny - 300, 160, 200), Color("#eceff1"))
	draw_rect(Rect2(_needle_x - 80, ny - 300, 160, 200), Color("#78909c"), false, 6.0)
	draw_line(Vector2(_needle_x, ny - 100), Vector2(_needle_x, ny), Color("#546e7a"), 8.0)
	draw_circle(Vector2(_needle_x, ny), 16.0, UI.GREEN if on_path else Color("#e53935"))
	# Thanh thời gian + điểm tạm
	var bar := Rect2(60, 140, size.x - 120, 36)
	draw_rect(bar, Color(1, 1, 1, 0.6))
	var frac := 1.0 - _time / _duration
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), UI.GREEN.lerp(UI.ROSE, 1.0 - frac))
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, 240), "Mũi đúng: %d" % _ok, HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, UI.TEXT)
