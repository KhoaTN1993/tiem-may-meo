extends CornerGame
## Trò GHÉP MẢNH VẢI: kéo các mảnh vải vụn ở khay đặt kín khung tấm chăn trước khi hết giờ.
## Chạm một mảnh ở khay để xoay, chạm mảnh trên khung để nhấc về khay. Tấm sau to hơn, mảnh lớn hơn,
## mảnh đổi hướng và ít giờ hơn. Màn tạo bằng Quilt (scripts/corner/quilt.gd) nên tấm nào cũng ghép kín được.
## Mỗi tấm xong được 1 mảnh vải hiếm (tối đa vài mảnh mỗi lượt): đủ mảnh thì mở họa tiết mới ở tiệm.
## Hết giờ: xem quảng cáo được thêm giờ (một lần mỗi lượt). Số liệu ở data/corner.json, mục "ghep_vai".

const FABRICS := ["#f29bb8", "#8fd3c1", "#f5d76e", "#9db8e8", "#f4a259", "#c3a6e0", "#a8d672", "#e98b7b"]

var cfg: Dictionary = {}
var quilt: Quilt
var done := 0               ## số tấm đã ghép kín trong lượt
var time_left := 0.0
var time_max := 1.0
var scraps_got: Array = []  ## kết quả GameState.add_scrap() trong lượt
var next_in := -1.0         ## đếm lùi sang tấm mới (chỉ chạy khi không tạm dừng)
var run_seed := 0
var view: QuiltView


func _init() -> void:
	game_id = "ghep_vai"
	title = "Ghép mảnh vải"
	cfg = Data.corner.get("ghep_vai", {})


func _build() -> void:
	view = QuiltView.new()
	view.game = self
	add_child(view)
	view.board_mark = Control.new()
	view.tray_mark = Control.new()
	for m: Control in [view.board_mark, view.tray_mark]:
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(m)
	resized.connect(_place_view)
	_place_view()
	# Tấm mẫu để lời hướng dẫn lần đầu chỉ vào.
	new_quilt(0, 1)


func _place_view() -> void:
	var pr := play_rect()
	view.position = pr.position + Vector2(0, 90)
	view.size = Vector2(pr.size.x, pr.size.y - 90)
	if quilt:
		view.place_marks()


func tutorial_targets() -> Dictionary:
	return {"board": view.board_mark, "tray": view.tray_mark}


func start_run() -> void:
	super.start_run()
	done = 0
	scraps_got = []
	next_in = -1.0
	run_seed = randi()
	new_quilt(0, run_seed)


func new_quilt(k: int, seed_value: int) -> void:
	var p := GameState.quilt_params(k)
	quilt = Quilt.generate(int(p["w"]), int(p["h"]), seed_value + k * 7919, 2, int(p["max_size"]),
			int(p["max_pieces"]), bool(p["rotate"]), FABRICS.size())
	time_max = float(p["seconds"])
	time_left = time_max
	if view:
		view.reset()
	_update_info()


func _update_info() -> void:
	var p := GameState.pattern_in_progress()
	var line := "Tấm %d · Đã ghép: %d" % [done + 1, done]
	if not p.is_empty():
		line += " · %s %d/%d" % [p["name"], int(p["count"]), int(p["need"])]
	info.text = line


## Gọi từ QuiltView khi vừa đặt kín khung.
func on_quilt_done() -> void:
	if not running:
		return
	done += 1
	if scraps_got.size() < int(cfg.get("scraps_per_run", 3)):
		var r := GameState.add_scrap()
		if not r.is_empty():
			scraps_got.append(r)
			if bool(r["opened"]):
				UI.toast(self, "Mở họa tiết %s ở tiệm!" % r["name"])
	say("Kín rồi!")
	Audio.play("star")
	UI.sparkle(self, view.position + view.board_rect().get_center(), Color("#ffd54a"), 30)
	_update_info()
	next_in = 0.9


func _process(delta: float) -> void:
	if not running or paused:
		return
	if next_in >= 0.0:
		next_in -= delta
		if next_in < 0.0:
			new_quilt(done, run_seed)
		return
	time_left = maxf(time_left - delta, 0.0)
	view.queue_redraw()
	if time_left <= 0.0:
		view.cancel_drag()
		offer_continue("Hết giờ!", "Xem quảng cáo, thêm %d giây" % int(cfg.get("extra_seconds", 20)), "ghep_vai_time",
				func() -> void: time_left += float(cfg.get("extra_seconds", 20)))


func show_help() -> void:
	view.cancel_drag()
	super.show_help()


func collect_rewards() -> Dictionary:
	var coins := done * int(cfg.get("coins_per_quilt", 6))
	var lines: Array = ["Ghép kín %d tấm chăn" % done]
	if coins > 0:
		lines.append("+%d xu" % coins)
	if not scraps_got.is_empty():
		var last: Dictionary = scraps_got[scraps_got.size() - 1]
		lines.append("+%d mảnh vải hiếm" % scraps_got.size())
		for r: Dictionary in scraps_got:
			if bool(r["opened"]):
				lines.append("Mở họa tiết %s: chọn được khi may đơn ở tiệm" % r["name"])
		if not bool(last["opened"]):
			lines.append("Họa tiết %s: %d/%d mảnh" % [last["name"], int(last["count"]), int(last["need"])])
	elif GameState.pattern_in_progress().is_empty():
		lines.append("Đã mở hết họa tiết")
	if done > 0:
		Daily.note_corner("ghep_vai", done)
	return {"score": done, "lines": lines, "coins": coins}


## Khung tấm chăn và khay mảnh vải: vẽ và nhận chạm.
class QuiltView:
	extends Control

	var game
	var _drag := -1                 ## mảnh đang kéo
	var _drag_from_board := false
	var _press_pos := Vector2.ZERO
	var _finger := Vector2.ZERO
	var _grab := Vector2.ZERO       ## chỗ ngón tay so với góc trên trái của mảnh (theo ô khung)
	var _moved := false
	var _slots: Array = []          ## [mảnh, Rect2 ô khay]
	var board_mark: Control         ## khung trống phủ đúng chỗ khung/khay, để lời hướng dẫn chỉ vào
	var tray_mark: Control

	const LIFT := 70.0              ## nhấc mảnh lên trên ngón tay cho dễ nhìn

	func reset() -> void:
		_drag = -1
		place_marks()
		queue_redraw()

	func place_marks() -> void:
		if board_mark == null or game == null or game.quilt == null:
			return
		var br := board_rect()
		board_mark.position = br.position
		board_mark.size = br.size
		var tr := tray_rect()
		tray_mark.position = tr.position
		tray_mark.size = tr.size

	func cancel_drag() -> void:
		_drag = -1
		queue_redraw()

	func cell() -> float:
		var q: Quilt = game.quilt
		return floorf(minf(minf((size.x - 60.0) / q.w, size.y * 0.5 / q.h), 150.0))

	func board_rect() -> Rect2:
		var q: Quilt = game.quilt
		var c := cell()
		var bs := Vector2(q.w * c, q.h * c)
		return Rect2(Vector2((size.x - bs.x) / 2.0, 60.0), bs)

	func tray_rect() -> Rect2:
		var top := board_rect().end.y + 50.0
		return Rect2(0, top, size.x, size.y - top)

	## Xếp các mảnh chưa đặt vào ô khay (4 cột). Trả cỡ ô tối đa khi vẽ ở khay; mảnh dài tự thu nhỏ cho vừa ô.
	func _layout_tray() -> float:
		_slots.clear()
		var q: Quilt = game.quilt
		var free: Array = []
		for i in q.pieces.size():
			if not q.is_placed(i) and i != _drag:
				free.append(i)
		var tr := tray_rect()
		var cols := 4
		var rows := maxi(3, ceili(q.pieces.size() / float(cols)))
		var sw := tr.size.x / cols
		var sh := minf(tr.size.y / rows, sw)
		for n in free.size():
			var r := Rect2(tr.position + Vector2((n % cols) * sw, (n / cols) * sh), Vector2(sw, sh))
			_slots.append([free[n], r])
		return cell() * 0.62

	## Cỡ ô của mảnh i khi nằm ở khay trong ô rect.
	func _tray_cell(i: int, rect: Rect2, cap: float) -> float:
		var e := Quilt.extent(game.quilt.pieces[i]["shape"])
		return minf(cap, minf(rect.size.x, rect.size.y) * 0.84 / maxi(e.x, e.y))

	func _draw() -> void:
		if game == null or game.quilt == null:
			return
		var q: Quilt = game.quilt
		var c := cell()
		var br := board_rect()
		# Thanh thời gian
		var frac: float = clampf(game.time_left / maxf(game.time_max, 0.01), 0.0, 1.0)
		var bar := Rect2(30, 0, size.x - 60, 30)
		draw_rect(bar, Color(1, 1, 1, 0.7))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), UI.GREEN.lerp(UI.ROSE, 1.0 - frac))
		# Khung tấm chăn
		draw_rect(br.grow(18), Color("#b07a4f"))
		draw_rect(br.grow(8), Color("#d9a877"))
		draw_rect(br, Color("#fff6e8"))
		for y in q.h:
			for x in q.w:
				var r := Rect2(br.position + Vector2(x, y) * c, Vector2(c, c)).grow(-4)
				draw_rect(r, Color("#e6d3bd"), false, 2.0)
		for i in q.pieces.size():
			if q.is_placed(i) and i != _drag:
				_draw_piece(i, br.position + Vector2(q.pieces[i]["at"]) * c, c)
		# Khay
		var tc := _layout_tray()
		var tr := tray_rect()
		draw_rect(tr, Color(1, 1, 1, 0.45))
		for s: Array in _slots:
			var i: int = s[0]
			var rect: Rect2 = s[1]
			var e := Quilt.extent(q.pieces[i]["shape"])
			var c_i := _tray_cell(i, rect, tc)
			_draw_piece(i, rect.get_center() - Vector2(e) * c_i / 2.0, c_i)
		# Mảnh đang kéo (vẽ cuối, to bằng ô khung)
		if _drag >= 0:
			var at := _drop_cell()
			var ok := q.can_place(_drag, at)
			if ok:
				for v: Vector2i in q.pieces[_drag]["shape"]:
					draw_rect(Rect2(br.position + Vector2(at + v) * c, Vector2(c, c)), Color(UI.GREEN, 0.25))
			_draw_piece(_drag, _finger - _grab * c - Vector2(0, LIFT), c, 0.9)

	func _draw_piece(i: int, pos: Vector2, c: float, alpha: float = 1.0) -> void:
		var q: Quilt = game.quilt
		var shape: Array = q.pieces[i]["shape"]
		var col := Color(str(FABRICS[int(q.pieces[i]["color"]) % FABRICS.size()]))
		col.a = alpha
		var edge := col.darkened(0.35)
		var stitch := Color(1, 1, 1, 0.8 * alpha)
		var lw := maxf(2.0, c * 0.04)
		for v: Vector2i in shape:
			draw_rect(Rect2(pos + Vector2(v) * c, Vector2(c, c)), col)
		# Họa tiết nhỏ theo màu: chấm hoặc sọc chéo, để các mảnh trông như vải vụn khác nhau.
		var kind := int(q.pieces[i]["color"]) % 3
		for v: Vector2i in shape:
			var o := pos + Vector2(v) * c
			if kind == 0:
				for a in 2:
					for b in 2:
						draw_circle(o + Vector2(0.3 + 0.4 * a, 0.3 + 0.4 * b) * c, c * 0.06, Color(1, 1, 1, 0.55 * alpha))
			elif kind == 1:
				draw_line(o + Vector2(0.15, 0.85) * c, o + Vector2(0.85, 0.15) * c, Color(edge, 0.35 * alpha), lw)
		# Viền và đường chỉ khâu theo mép mảnh
		for v: Vector2i in shape:
			var o := pos + Vector2(v) * c
			var sides := [[Vector2i(0, -1), Vector2(0, 0), Vector2(1, 0)], [Vector2i(0, 1), Vector2(0, 1), Vector2(1, 1)],
					[Vector2i(-1, 0), Vector2(0, 0), Vector2(0, 1)], [Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)]]
			for sd: Array in sides:
				if shape.has(v + (sd[0] as Vector2i)):
					continue
				var a: Vector2 = o + (sd[1] as Vector2) * c
				var b: Vector2 = o + (sd[2] as Vector2) * c
				draw_line(a, b, edge, lw)
				var inward := (o + Vector2(c, c) / 2.0 - (a + b) / 2.0).normalized() * c * 0.12
				draw_dashed_line(a + inward, b + inward, stitch, maxf(1.5, lw * 0.6), c * 0.1)

	func _drop_cell() -> Vector2i:
		var c := cell()
		var top_left := _finger - _grab * c - Vector2(0, LIFT) - board_rect().position
		return Vector2i(roundi(top_left.x / c), roundi(top_left.y / c))

	func _gui_input(event: InputEvent) -> void:
		# Chỉ nghe chuột (chạm trên điện thoại được Godot đổi thành chuột), như các trò khác.
		if game == null or not game.running or game.paused:
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := event as InputEventMouseButton
			if mb.pressed:
				press_at(mb.position)
			elif _drag >= 0:
				release_at(mb.position)
		elif event is InputEventMouseMotion and _drag >= 0:
			_finger = (event as InputEventMouseMotion).position
			if _finger.distance_to(_press_pos) > 24.0:
				_moved = true
			queue_redraw()

	## Chạm xuống: bắt mảnh ở khay hoặc trên khung.
	func press_at(pos: Vector2) -> void:
		var q: Quilt = game.quilt
		_press_pos = pos
		_finger = pos
		_moved = false
		var br := board_rect()
		if br.has_point(pos):
			var cl := Vector2i(((pos - br.position) / cell()).floor())
			var i := q.piece_at(cl)
			if i >= 0:
				_drag = i
				_drag_from_board = true
				_grab = (pos - br.position) / cell() - Vector2(q.pieces[i]["at"])
				q.remove(i)
				queue_redraw()
			return
		var tc := _layout_tray()
		for s: Array in _slots:
			var rect: Rect2 = s[1]
			if rect.has_point(pos):
				var i: int = s[0]
				var e := Quilt.extent(q.pieces[i]["shape"])
				_drag = i
				_drag_from_board = false
				# Giữ đúng chỗ ngón tay trên mảnh (tính theo ô) khi mảnh to lên bằng ô khung.
				var c_i := _tray_cell(i, rect, tc)
				_grab = (pos - (rect.get_center() - Vector2(e) * c_i / 2.0)) / c_i
				queue_redraw()
				return

	## Thả tay: đặt vào khung, hoặc chạm nhẹ (không kéo) thì xoay mảnh ở khay / nhấc mảnh về khay.
	func release_at(pos: Vector2) -> void:
		var q: Quilt = game.quilt
		_finger = pos
		var i := _drag
		_drag = -1
		if not _moved:
			if not _drag_from_board:
				q.rotate_piece(i)
				Audio.play("click")
			queue_redraw()
			return
		var at := _drop_cell_for(i, pos)
		if q.place(i, at):
			Audio.play("ting")
			UI.buzz(true)
			if q.is_done():
				game.on_quilt_done()
		else:
			Audio.play("oops")
		queue_redraw()

	func _drop_cell_for(_i: int, pos: Vector2) -> Vector2i:
		_finger = pos
		return _drop_cell()
