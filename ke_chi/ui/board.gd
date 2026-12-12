class_name Board
extends Control
## Vẽ các trục chỉ và nhận chạm. Board không tự đổi trạng thái màn: khi người chơi chọn
## một nước hợp lệ, board phát move_requested và màn chơi (game.gd) quyết định.

signal move_requested(a: int, b: int)

var puzzle: Puzzle
var selected := -1
var animate := true          ## kiểm tra tắt hiệu ứng để chạm liên tục
var hint_pair: Array = []
## Hướng dẫn màn 1: [trục nhấc, trục đặt]. Sáng trục cần chạm tiếp, không mất khi chạm.
var guide: Array = []
## Vẽ ký hiệu nhỏ trên cuộn chỉ cho người khó phân biệt màu.
var symbols := false

var _rects: Array[Rect2] = []
var _sw := 100.0             ## bề ngang cuộn chỉ
var _sh := 56.0              ## chiều cao cuộn chỉ
var _anim := {}
var _shake := {}
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)


func set_puzzle(p: Puzzle) -> void:
	puzzle = p
	selected = -1
	hint_pair = []
	_anim = {}
	_layout()


func is_busy() -> bool:
	return not _anim.is_empty()


func show_hint(a: int, b: int) -> void:
	selected = -1
	hint_pair = [a, b]
	queue_redraw()


func _layout() -> void:
	_rects.clear()
	if puzzle == null or size.x <= 0.0:
		return
	var n := puzzle.tube_count()
	var per_row := n if n <= 6 else int(ceil(n / 2.0))
	var rows := int(ceil(float(n) / per_row))
	var cell_w := size.x / per_row
	_sw = minf(cell_w * 0.74, 190.0)
	_sh = _sw * 0.56
	var tube_h := _sh * puzzle.capacity + _sh * 1.7
	var gap := _sh * 1.2
	var total := rows * tube_h + (rows - 1) * gap
	if total > size.y:
		var f := size.y / total
		_sw *= f
		_sh *= f
		tube_h *= f
		gap *= f
		total = size.y
	var y0 := (size.y - total) / 2.0
	for i in n:
		var r := i / per_row
		var col := i % per_row
		var in_row := mini(per_row, n - r * per_row)
		var x0 := (size.x - in_row * cell_w) / 2.0
		_rects.append(Rect2(x0 + col * cell_w, y0 + r * (tube_h + gap), cell_w, tube_h))
	queue_redraw()


func tube_rect(i: int) -> Rect2:
	return _rects[i] if i >= 0 and i < _rects.size() else Rect2()


func tube_at(pos: Vector2) -> int:
	for i in _rects.size():
		if _rects[i].grow(6).has_point(pos):
			return i
	return -1


func _base_top(i: int) -> float:
	var r := _rects[i]
	return r.end.y - _sh * 0.4


func _spool_pos(i: int, k: int, lifted: bool = false) -> Vector2:
	var r := _rects[i]
	var y := _base_top(i) - (k + 1) * _sh
	if lifted:
		y = r.position.y + _sh * 0.05 - (puzzle.tubes[i].size() - 1 - k) * 0.0
	return Vector2(r.get_center().x - _sw / 2.0, y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if is_busy():
			return
		handle_tap(tube_at(event.position))


## Xử lý một lần chạm vào trục i (-1 là chạm ra ngoài). Dùng chung cho chuột, cảm ứng và kiểm tra.
func handle_tap(i: int) -> void:
	if puzzle == null:
		return
	hint_pair = []
	var pickable := i >= 0 and not (puzzle.tubes[i] as Array).is_empty() and not puzzle.is_tube_done(i)
	if selected == -1:
		if pickable:
			selected = i
			Sfx.play("pick")
		elif i >= 0:
			_bump(i)
	elif i == selected or i < 0:
		selected = -1
	elif puzzle.can_move(selected, i):
		var a := selected
		selected = -1
		move_requested.emit(a, i)
	elif pickable:
		selected = i
		Sfx.play("pick")
	else:
		_bump(i)
		selected = -1
	queue_redraw()


## Hiệu ứng cuộn chỉ bay từ trục a sang b. Gọi sau khi puzzle đã chuyển xong.
func animate_move(a: int, b: int, count: int) -> void:
	if not animate or not is_inside_tree():
		queue_redraw()
		return
	var tb: Array = puzzle.tubes[b]
	_anim = {"from": a, "to": b, "count": count, "color": tb[tb.size() - 1], "t": 0.0}
	var tw := create_tween()
	tw.tween_method(func(v: float): _anim["t"] = v; queue_redraw(), 0.0, 1.0, 0.24).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _anim = {}; queue_redraw())


func _bump(i: int) -> void:
	Sfx.play("error")
	if not animate:
		return
	_shake = {"tube": i, "t": 0.0}
	var tw := create_tween()
	tw.tween_method(func(v: float): _shake["t"] = v; queue_redraw(), 0.0, 1.0, 0.3)
	tw.tween_callback(func(): _shake = {}; queue_redraw())


func _process(delta: float) -> void:
	_t += delta
	if not hint_pair.is_empty() or selected >= 0 or not guide.is_empty():
		queue_redraw()


func _draw() -> void:
	if puzzle == null or _rects.size() != puzzle.tube_count():
		return
	for i in puzzle.tube_count():
		_draw_tube(i)
	if not _anim.is_empty():
		var a: int = _anim["from"]
		var b: int = _anim["to"]
		var n: int = _anim["count"]
		var t: float = _anim["t"]
		var sa: int = (puzzle.tubes[a] as Array).size()
		var sb: int = (puzzle.tubes[b] as Array).size()
		for j in n:
			var from := _spool_pos(a, sa + j)
			from.y = _rects[a].position.y + _sh * 0.05 - j * _sh * 0.15
			var to := _spool_pos(b, sb - n + j)
			var p := from.lerp(to, t) + Vector2(0, -sin(t * PI) * _sh * 0.8)
			_draw_spool(Rect2(p, Vector2(_sw, _sh)), _anim["color"], false)


func _draw_tube(i: int) -> void:
	var r := _rects[i]
	var off := Vector2.ZERO
	if not _shake.is_empty() and _shake["tube"] == i:
		off.x = sin(float(_shake["t"]) * TAU * 3.0) * _sw * 0.08 * (1.0 - float(_shake["t"]))
	var cx := r.get_center().x + off.x
	var base_top := _base_top(i)
	var rod_top := r.position.y + _sh * 1.2
	# cọc gỗ và đế
	draw_rect(Rect2(cx - _sw * 0.06, rod_top, _sw * 0.12, base_top - rod_top), UiKit.WOOD_DARK)
	var base := Rect2(cx - _sw * 0.62, base_top, _sw * 1.24, _sh * 0.36)
	draw_style_box(UiKit.box(UiKit.WOOD, int(_sh * 0.18)), base)
	# viền gợi ý
	if hint_pair.size() == 2 and (hint_pair[0] == i or hint_pair[1] == i):
		var a := 0.45 + 0.4 * sin(_t * 8.0)
		draw_rect(r.grow(-4), Color(UiKit.GOLD, a), false, 6.0)
	if guide.size() == 2 and guide[0 if selected == -1 else 1] == i:
		var g := 0.35 + 0.35 * sin(_t * 6.0)
		draw_style_box(_glow(g), r.grow(-2))
		_draw_hand(Vector2(cx + _sw * 0.25, r.position.y + _sh * 0.6 + sin(_t * 6.0) * _sh * 0.2))
	var t: Array = puzzle.tubes[i]
	var visible := t.size()
	if not _anim.is_empty() and _anim["to"] == i:
		visible -= int(_anim["count"])
	var lift_from := t.size()
	if selected == i:
		lift_from = t.size() - puzzle.top_run(i)
	for k in visible:
		var pos := _spool_pos(i, k) + off
		if k >= lift_from:
			pos.y = r.position.y + _sh * 0.05 - (t.size() - 1 - k) * _sh * 0.15 + sin(_t * 6.0) * 3.0
		_draw_spool(Rect2(pos, Vector2(_sw, _sh)), t[k], puzzle.is_hidden(i, k))
	if puzzle.is_tube_done(i) and (_anim.is_empty() or _anim["to"] != i):
		_draw_star(Vector2(cx, r.position.y + _sh * 0.55), _sh * 0.38)


func _draw_spool(rect: Rect2, color_idx: int, is_hidden: bool) -> void:
	var col: Color = Color("7A6A60") if is_hidden else UiKit.THREAD[color_idx % UiKit.THREAD.size()]
	var fl := rect.size.y * 0.17
	var body := Rect2(rect.position + Vector2(rect.size.x * 0.08, fl), Vector2(rect.size.x * 0.84, rect.size.y - fl * 2.0))
	draw_rect(body, col)
	if not is_hidden:
		var lines := 4
		for k in lines:
			var y := body.position.y + body.size.y * (k + 0.5) / lines
			draw_line(Vector2(body.position.x, y), Vector2(body.end.x, y - body.size.y * 0.12), col.darkened(0.18), maxf(1.5, rect.size.y * 0.04))
		draw_rect(Rect2(body.position + Vector2(body.size.x * 0.12, 0), Vector2(body.size.x * 0.1, body.size.y)), col.lightened(0.25))
		if symbols:
			_draw_symbol(body.get_center(), body.size.y * 0.32, color_idx)
	else:
		var font := ThemeDB.fallback_font
		var fs := int(rect.size.y * 0.6)
		var sz := font.get_string_size("?", HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, Vector2(rect.get_center().x - sz.x / 2.0, rect.get_center().y + fs * 0.35), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, fl)), UiKit.WOOD)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - fl), Vector2(rect.size.x, fl)), UiKit.WOOD)


func _draw_star(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var ang := -PI / 2.0 + k * PI / 5.0
		var rr := r if k % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, UiKit.GOLD)


func _glow(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.GOLD, alpha * 0.35)
	sb.border_color = Color(UiKit.GOLD, alpha + 0.3)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(20)
	return sb


## Bàn tay chỉ xuống (hướng dẫn màn 1): lòng bàn tay ở trên, ngón trỏ chỉ xuống trục.
func _draw_hand(p: Vector2) -> void:
	var s := _sh * 0.6
	var skin := Color("FFCFA3")
	var line := UiKit.INK
	var palm := p + Vector2(0, -s * 0.7)
	draw_circle(palm, s * 0.55 + 4, line)
	draw_rect(Rect2(p + Vector2(-s * 0.17 - 4, -s * 0.6), Vector2(s * 0.34 + 8, s * 1.0 + 4)), line)
	draw_circle(p + Vector2(0, s * 0.4), s * 0.17 + 4, line)
	draw_circle(palm, s * 0.55, skin)
	draw_rect(Rect2(p + Vector2(-s * 0.17, -s * 0.6), Vector2(s * 0.34, s * 1.0)), skin)
	draw_circle(p + Vector2(0, s * 0.4), s * 0.17, skin)


## Ký hiệu riêng cho từng màu: tròn, vuông, tam giác, thoi, sao, tim, chữ thập, vạch...
func _draw_symbol(c: Vector2, r: float, idx: int) -> void:
	var col := Color(1, 1, 1, 0.9)
	match idx % 12:
		0:
			draw_circle(c, r * 0.7, col)
		1:
			draw_rect(Rect2(c - Vector2(r, r) * 0.6, Vector2(r, r) * 1.2), col)
		2:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.8), c + Vector2(r * 0.8, r * 0.6), c + Vector2(-r * 0.8, r * 0.6)]), col)
		3:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(r * 0.7, 0), c + Vector2(0, r * 0.85), c + Vector2(-r * 0.7, 0)]), col)
		4:
			var pts := PackedVector2Array()
			for k in 10:
				var ang := -PI / 2.0 + k * PI / 5.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * (r * 0.9 if k % 2 == 0 else r * 0.4))
			draw_colored_polygon(pts, col)
		5:
			draw_line(c + Vector2(-r * 0.7, 0), c + Vector2(r * 0.7, 0), col, r * 0.35)
			draw_line(c + Vector2(0, -r * 0.7), c + Vector2(0, r * 0.7), col, r * 0.35)
		6:
			draw_circle(c + Vector2(-r * 0.32, -r * 0.2), r * 0.38, col)
			draw_circle(c + Vector2(r * 0.32, -r * 0.2), r * 0.38, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.05), c + Vector2(r * 0.7, -r * 0.05), c + Vector2(0, r * 0.75)]), col)
		7:
			draw_arc(c, r * 0.6, 0, TAU, 20, col, r * 0.28)
		8:
			draw_line(c + Vector2(-r * 0.6, -r * 0.6), c + Vector2(r * 0.6, r * 0.6), col, r * 0.3)
			draw_line(c + Vector2(r * 0.6, -r * 0.6), c + Vector2(-r * 0.6, r * 0.6), col, r * 0.3)
		9:
			for k in 3:
				draw_circle(c + Vector2((k - 1) * r * 0.6, 0), r * 0.22, col)
		10:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.8), c + Vector2(r * 0.8, -r * 0.6), c + Vector2(-r * 0.8, -r * 0.6)]), col)
		_:
			draw_line(c + Vector2(-r * 0.7, -r * 0.3), c + Vector2(r * 0.7, -r * 0.3), col, r * 0.25)
			draw_line(c + Vector2(-r * 0.7, r * 0.3), c + Vector2(r * 0.7, r * 0.3), col, r * 0.25)
