extends Minigame
## Mini-game ĐO: thước dây chạy qua lại, chạm màn hình để dừng đúng vùng xanh.
## 3 lượt (mặc định vai, eo, chiều dài; mỗi kiểu đồ đo chỗ khác, params "measure_parts").
## Độ khó: params "zone_width" (độ rộng vùng xanh, 0..1) và "speed" (hệ số tốc độ thước).

const PARTS: Array[String] = ["vai", "eo", "chiều dài"]
const BASE_SPEED := 0.75

var _round := 0
var _total := 0
var _pos := 0.0
var _dir := 1.0
var _speed := BASE_SPEED
var _zone_center := 0.5
var _zone_w := 0.12
var _running := false
var _title: Label
var _feedback: Label
var _hint: Label
var _cat: CatFigure
var _parts: Array[String] = []


func _ready() -> void:
	_zone_w = float(param("zone_width", 0.12))
	_speed = BASE_SPEED * float(param("speed", 1.0))
	_parts = PARTS.duplicate()
	var custom: Array = param("measure_parts", [])
	if custom.size() >= 1:
		_parts.clear()
		for part: Variant in custom:
			_parts.append(str(part))
	_cat = CatFigure.new()
	_cat.setup_cat(str(param("cat_id", "bin")), false)
	add_child(_cat)
	_title = UI.label("", 64, UI.ROSE)
	add_child(_title)
	_feedback = UI.label("", 80, UI.GREEN)
	add_child(_feedback)
	_hint = UI.label("Chạm màn hình để dừng thước ở vùng xanh", 42)
	add_child(_hint)
	resized.connect(_layout)
	_layout()
	_next_round()


func _layout() -> void:
	_title.position = Vector2(0, 30)
	_title.size = Vector2(size.x, 90)
	var cat_h := size.y * 0.5
	_cat.size = Vector2(cat_h * 0.6, cat_h)
	_cat.position = Vector2((size.x - _cat.size.x) / 2.0, 130)
	var r := _ruler_rect()
	_feedback.position = Vector2(0, r.position.y - 170)
	_feedback.size = Vector2(size.x, 110)
	_hint.position = Vector2(60, r.end.y + 60)
	_hint.size = Vector2(size.x - 120, 120)
	queue_redraw()


func _ruler_rect() -> Rect2:
	return Rect2(80, size.y * 0.72, size.x - 160, 110)


func _next_round() -> void:
	if _round >= _parts.size():
		finish(roundi(_total / float(_parts.size())))
		return
	_zone_center = randf_range(0.2, 0.8)
	_pos = 0.0 if randf() < 0.5 else 1.0
	_dir = 1.0 if _pos == 0.0 else -1.0
	_title.text = "Đo %s (%d/%d)" % [_parts[_round], _round + 1, _parts.size()]
	_feedback.text = ""
	_running = true
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _running and pointer_pressed(event):
		accept_event()
		_stop()


func _stop() -> void:
	_running = false
	var d := absf(_pos - _zone_center)
	var half := _zone_w / 2.0
	var score: int
	if d <= half:
		score = roundi(100.0 - d / half * 10.0)
	else:
		score = maxi(0, roundi(88.0 - (d - half) * 450.0))
	_total += score
	UI.buzz(score >= 60)
	var word := UI.score_word(score)
	_feedback.text = word
	if score >= 90:
		_feedback.add_theme_color_override("font_color", UI.GREEN)
		Audio.play("ting")
		var r := _ruler_rect()
		UI.sparkle(self, Vector2(r.position.x + r.size.x * _pos, r.position.y - 60))
	elif score >= 60:
		_feedback.add_theme_color_override("font_color", UI.GOLD)
		Audio.play("star")
	else:
		_feedback.add_theme_color_override("font_color", UI.ROSE)
		Audio.play("oops")
	_cat.bounce()
	_round += 1
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_callback(_next_round)


func _process(delta: float) -> void:
	if not _running:
		return
	_pos += _dir * _speed * delta
	if _pos > 1.0:
		_pos = 1.0
		_dir = -1.0
	elif _pos < 0.0:
		_pos = 0.0
		_dir = 1.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.BG)
	var r := _ruler_rect()
	# Vùng xanh
	var zone := Rect2(r.position.x + r.size.x * (_zone_center - _zone_w / 2.0), r.position.y - 20, r.size.x * _zone_w, r.size.y + 40)
	draw_rect(zone, Color(0.3, 0.75, 0.42, 0.6))
	# Thước dây: bóng đổ, thân, vệt sáng
	draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0.35, 0.18, 0.1, 0.18))
	draw_rect(r, Color("#f5d76e"))
	draw_rect(Rect2(r.position + Vector2(0, 6), Vector2(r.size.x, 10)), Color(1, 1, 1, 0.35))
	draw_rect(r, UI.BROWN, false, 4.0)
	var font := get_theme_default_font()
	for i in 41:
		var x := r.position.x + r.size.x * i / 40.0
		var h := 50.0 if i % 5 == 0 else 26.0
		draw_line(Vector2(x, r.position.y), Vector2(x, r.position.y + h), UI.BROWN, 3.0)
		if i % 10 == 0:
			draw_string(font, Vector2(x - 40, r.end.y - 12), str(i * 3), HORIZONTAL_ALIGNMENT_CENTER, 80, 30, UI.BROWN)
	# Kim chỉ vị trí
	var mx := r.position.x + r.size.x * _pos
	draw_line(Vector2(mx, r.position.y - 50), Vector2(mx, r.end.y + 30), UI.ROSE, 10.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(mx - 34, r.position.y - 90), Vector2(mx + 34, r.position.y - 90), Vector2(mx, r.position.y - 40),
	]), UI.ROSE)
