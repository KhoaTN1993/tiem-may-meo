extends CornerGame
## Trò GHÉP CÚC ÁO (kiểu ghép 3): đổi chỗ hai cúc cạnh nhau để có hàng 3 cúc cùng loại thì cúc rơi vào hộp.
## Mỗi khách cần đủ số cúc vài loại trong số nước đổi cho phép. Hàng 4 cúc trở lên quét sạch cả hàng (hoặc cột).
## Khách sau cần nhiều cúc hơn, nhiều loại hơn. Hết nước: xem quảng cáo được thêm nước (một lần mỗi lượt).
## Mỗi khách xong được xu và 1 cúc đẹp (tối đa vài chiếc mỗi lượt): đơn may sau đó khách trả thêm.
## Luật bàn cúc ở ButtonBoard (scripts/corner/button_board.gd). Số liệu ở data/corner.json, mục "ghep_cuc".

const COLORS := ["#f27a9b", "#6fc9b4", "#f5c84b", "#7d9be0", "#b98be0", "#f4a259", "#a8d672"]
const NAMES := ["cúc hồng", "cúc bạc hà", "cúc hoa vàng", "cúc vuông xanh", "cúc tim tím", "cúc lục giác cam", "cúc lá"]

var cfg: Dictionary = {}
var board: ButtonBoard
var served := 0             ## số khách đã đủ cúc trong lượt
var moves_left := 0
var targets: Dictionary = {}   ## loại cúc -> còn thiếu
var needs: Dictionary = {}     ## loại cúc -> cần ban đầu
var buttons_got := 0        ## cúc đẹp được trong lượt
var bonus_coins := 0        ## xu thưởng nước dư
var next_in := -1.0         ## đếm lùi sang khách mới
var rng := RandomNumberGenerator.new()
var view: ButtonView


func _init() -> void:
	game_id = "ghep_cuc"
	title = "Ghép cúc áo"
	cfg = Data.corner.get("ghep_cuc", {})


func _build() -> void:
	view = ButtonView.new()
	view.game = self
	add_child(view)
	view.board_mark = Control.new()
	view.order_mark = Control.new()
	for m: Control in [view.board_mark, view.order_mark]:
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(m)
	resized.connect(_place_view)
	# Bàn mẫu để lời hướng dẫn lần đầu chỉ vào.
	rng.seed = 1
	_new_board(1)
	new_order(0)
	_place_view()


func _place_view() -> void:
	var pr := play_rect()
	view.position = pr.position + Vector2(0, 90)
	view.size = Vector2(pr.size.x, pr.size.y - 90)
	view.place_marks()


func tutorial_targets() -> Dictionary:
	return {"board": view.board_mark, "order": view.order_mark}


func _new_board(seed_value: int) -> void:
	board = ButtonBoard.create(int(cfg.get("cols", 7)), int(cfg.get("rows", 8)), int(cfg.get("kinds", 6)), seed_value)
	if view:
		view.reset()


func start_run() -> void:
	super.start_run()
	served = 0
	buttons_got = 0
	bonus_coins = 0
	next_in = -1.0
	rng.randomize()
	_new_board(rng.randi())
	new_order(0)


func new_order(k: int) -> void:
	var o := GameState.button_order(k, rng)
	targets = (o["targets"] as Dictionary).duplicate()
	needs = (o["targets"] as Dictionary).duplicate()
	moves_left = int(o["moves"])
	_update_info()
	if view:
		view.queue_redraw()


func _update_info() -> void:
	info.text = "Khách %d · Đã xong: %d · Cúc đẹp đang có: %d" % [served + 1, served, GameState.fancy_buttons()]


func order_done() -> bool:
	for k: int in targets:
		if int(targets[k]) > 0:
			return false
	return true


## Gọi từ ButtonView khi đổi được hai cúc. Trừ nước và cúc khách cần, trả các bước để diễn lại.
func play_swap(a: Vector2i, b: Vector2i) -> Array:
	var steps := board.swap(a, b)
	if steps.is_empty():
		return []
	moves_left -= 1
	for s: Dictionary in steps:
		var counts: Dictionary = s["counts"]
		for k: int in counts:
			if targets.has(k):
				targets[k] = maxi(0, int(targets[k]) - int(counts[k]))
	return steps


## Gọi từ ButtonView khi diễn xong một nước.
func after_move(shuffled: bool) -> void:
	if not running:
		return
	if shuffled:
		say("Hết nước đổi, xáo lại cúc", UI.BLUE)
	if order_done():
		_on_order_done()
	elif moves_left <= 0:
		view.cancel_touch()
		var extra := int(cfg.get("extra_moves", 5))
		offer_continue("Hết nước!", "Xem quảng cáo, thêm %d nước" % extra, "ghep_cuc_moves",
				func() -> void:
					moves_left += extra
					view.queue_redraw())
	view.queue_redraw()


func _on_order_done() -> void:
	served += 1
	bonus_coins += maxi(moves_left, 0) * int(cfg.get("coins_per_move_left", 1))
	if buttons_got < int(cfg.get("buttons_per_run", 3)):
		buttons_got += 1
		GameState.add_fancy_buttons(1)
	say("Đủ cúc rồi!" if moves_left <= 0 else "Đủ cúc! Dư %d nước" % moves_left)
	Audio.play("star")
	UI.sparkle(self, view.position + view.order_rect().get_center(), Color("#ffd54a"), 30)
	_update_info()
	next_in = 1.0


func _process(delta: float) -> void:
	if not running or paused:
		return
	if next_in >= 0.0:
		next_in -= delta
		if next_in < 0.0:
			new_order(served)


func show_help() -> void:
	view.cancel_touch()
	super.show_help()


func collect_rewards() -> Dictionary:
	var coins := served * int(cfg.get("coins_per_order", 5)) + bonus_coins
	var lines: Array = ["Đủ cúc cho %d khách" % served]
	if coins > 0:
		lines.append("+%d xu" % coins)
	if buttons_got > 0:
		lines.append("+%d cúc đẹp: mỗi chiếc làm một đơn ở tiệm được trả thêm" % buttons_got)
	var jar := Data.decor_item("lo_cuc")
	if not jar.is_empty() and not GameState.decor_owned("lo_cuc"):
		var need := int(jar.get("need_buttons", 20))
		if GameState.buttons_total() >= need:
			lines.append("Đủ cúc nhận Lọ cúc đẹp ở màn Trang trí!")
		else:
			lines.append("Lọ cúc đẹp: %d/%d cúc" % [GameState.buttons_total(), need])
	if served > 0:
		Daily.note_corner("ghep_cuc", served)
	return {"score": served, "lines": lines, "coins": coins}


## Bàn cúc và phiếu đặt cúc của khách: vẽ, diễn hoạt và nhận chạm.
class ButtonView:
	extends Control

	var game
	var board_mark: Control      ## khung trống phủ đúng chỗ bàn cúc / phiếu khách, để lời hướng dẫn chỉ vào
	var order_mark: Control

	var _shown := PackedInt32Array()   ## bàn đang vẽ (đi sau bàn thật khi đang diễn)
	var _steps: Array = []             ## các bước còn phải diễn
	var _phase := ""                   ## "", "swap", "clear", "fall", "bad"
	var _t := 0.0
	var _swap_a := Vector2i(-1, -1)
	var _swap_b := Vector2i(-1, -1)
	var _cleared: Dictionary = {}      ## ô đang biến mất
	var _drop: Dictionary = {}         ## cột -> [hàng thấp nhất bị xoá, số ô rơi]
	var _shuffled := false
	var _sel := Vector2i(-1, -1)       ## cúc đang chọn
	var _press_pos := Vector2.ZERO
	var _pressing := false
	var _idle := 0.0
	var _hint: Array = []

	const SWAP_T := 0.14
	const CLEAR_T := 0.2
	const FALL_T := 0.18
	const HINT_AFTER := 6.0
	const ORDER_H := 150.0

	func reset() -> void:
		_shown = game.board.cells.duplicate()
		_steps.clear()
		_phase = ""
		_sel = Vector2i(-1, -1)
		_hint = []
		_idle = 0.0
		place_marks()
		queue_redraw()

	func busy() -> bool:
		return _phase != ""

	func cancel_touch() -> void:
		_sel = Vector2i(-1, -1)
		_pressing = false
		queue_redraw()

	func place_marks() -> void:
		if board_mark == null or game == null or game.board == null:
			return
		var br := board_rect()
		board_mark.position = br.position
		board_mark.size = br.size
		var orr := order_rect()
		order_mark.position = orr.position
		order_mark.size = orr.size

	func cell() -> float:
		var b: ButtonBoard = game.board
		return floorf(minf(minf((size.x - 40.0) / b.w, (size.y - ORDER_H - 60.0) / b.h), 150.0))

	func order_rect() -> Rect2:
		return Rect2(20, 0, size.x - 40, ORDER_H - 20)

	func board_rect() -> Rect2:
		var b: ButtonBoard = game.board
		var c := cell()
		var bs := Vector2(b.w * c, b.h * c)
		return Rect2(Vector2((size.x - bs.x) / 2.0, ORDER_H + 20.0), bs)

	func cell_at(pos: Vector2) -> Vector2i:
		var br := board_rect()
		if not br.has_point(pos):
			return Vector2i(-1, -1)
		return Vector2i(((pos - br.position) / cell()).floor())

	func _process(delta: float) -> void:
		if game == null:
			return
		if _phase == "":
			if game.running and not game.paused and game.next_in < 0.0:
				_idle += delta
				if _idle >= HINT_AFTER and _hint.is_empty():
					_hint = game.board.find_move()
				if not _hint.is_empty():
					queue_redraw()
			return
		_t += delta
		var limit: float = {"swap": SWAP_T, "bad": SWAP_T * 2.0, "clear": CLEAR_T, "fall": FALL_T}[_phase]
		if _t >= limit:
			_next_phase()
		queue_redraw()

	func _start(phase: String) -> void:
		_phase = phase
		_t = 0.0

	func _next_phase() -> void:
		match _phase:
			"bad":
				_phase = ""
			"swap":
				var k := _shown[_swap_a.y * game.board.w + _swap_a.x]
				_shown[_swap_a.y * game.board.w + _swap_a.x] = _shown[_swap_b.y * game.board.w + _swap_b.x]
				_shown[_swap_b.y * game.board.w + _swap_b.x] = k
				_play_step()
			"clear":
				var s: Dictionary = _steps.pop_front()
				_shown = (s["cells"] as PackedInt32Array).duplicate()
				_start("fall")
			"fall":
				_play_step()

	## Diễn bước kế tiếp trong _steps (nếu còn), không thì báo trò xong một nước.
	func _play_step() -> void:
		if _steps.is_empty():
			_phase = ""
			_shown = game.board.cells.duplicate()
			game.after_move(_shuffled)
			return
		var s: Dictionary = _steps[0]
		_cleared.clear()
		_drop.clear()
		for c: Vector2i in s["cleared"]:
			_cleared[c] = true
			var d: Array = _drop.get(c.x, [-1, 0])
			_drop[c.x] = [maxi(int(d[0]), c.y), int(d[1]) + 1]
		var lines: Array = s.get("lines", [])
		Audio.play("ting" if lines.is_empty() else "star")
		UI.buzz(not lines.is_empty())
		var br := board_rect()
		var c := cell()
		var center := Vector2.ZERO
		for v: Vector2i in s["cleared"]:
			center += br.position + (Vector2(v) + Vector2(0.5, 0.5)) * c
		center /= maxf(1.0, (s["cleared"] as Array).size())
		UI.sparkle(game, position + center, Color("#ffd54a"), 10 + mini(20, (s["cleared"] as Array).size()))
		_start("clear")

	func try_swap(a: Vector2i, b: Vector2i) -> void:
		_sel = Vector2i(-1, -1)
		_hint = []
		_idle = 0.0
		var steps: Array = game.play_swap(a, b)
		_swap_a = a
		_swap_b = b
		if steps.is_empty():
			Audio.play("oops")
			_start("bad")
			return
		_steps = steps
		_shuffled = bool((steps[steps.size() - 1] as Dictionary).get("shuffled", false))
		_start("swap")

	func _gui_input(event: InputEvent) -> void:
		# Chỉ nghe chuột (chạm trên điện thoại được Godot đổi thành chuột), như các trò khác.
		if game == null or not game.running or game.paused or game.next_in >= 0.0 or busy():
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := event as InputEventMouseButton
			if mb.pressed:
				press_at(mb.position)
			else:
				_pressing = false
		elif event is InputEventMouseMotion and _pressing:
			drag_to((event as InputEventMouseMotion).position)

	## Chạm xuống một cúc: chọn nó, hoặc đổi với cúc đang chọn nếu hai cúc cạnh nhau.
	func press_at(pos: Vector2) -> void:
		var c := cell_at(pos)
		if c.x < 0:
			cancel_touch()
			return
		if _sel.x >= 0 and game.board.adjacent(_sel, c):
			try_swap(_sel, c)
			return
		_sel = c
		_press_pos = pos
		_pressing = true
		Audio.play("click")
		queue_redraw()

	## Kéo ngón tay khỏi cúc đang chọn quá nửa ô: đổi với cúc bên đó.
	func drag_to(pos: Vector2) -> void:
		if _sel.x < 0:
			return
		var d := pos - _press_pos
		if d.length() < cell() * 0.45:
			return
		_pressing = false
		var dir := Vector2i(signi(roundi(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(roundi(d.y)))
		var other := _sel + dir
		if game.board.inside(other):
			try_swap(_sel, other)
		else:
			cancel_touch()

	func _draw() -> void:
		if game == null or game.board == null:
			return
		_draw_order()
		var b: ButtonBoard = game.board
		var c := cell()
		var br := board_rect()
		# Tấm vải lót bàn cúc
		draw_rect(br.grow(16), Color("#b07a4f"))
		draw_rect(br.grow(8), Color("#e8c9a0"))
		draw_rect(br, Color("#fff6e8"))
		for y in b.h:
			for x in b.w:
				if (x + y) % 2 == 0:
					draw_rect(Rect2(br.position + Vector2(x, y) * c, Vector2(c, c)), Color("#f6e7d3"))
		draw_rect(br.grow(-6), Color("#d9b48c"), false, 2.0)
		var hint_on: bool = not _hint.is_empty() and fmod(_idle, 1.0) < 0.6
		for y in b.h:
			for x in b.w:
				var v := Vector2i(x, y)
				var k := _shown[y * b.w + x]
				if k < 0:
					continue
				var center := br.position + (Vector2(v) + Vector2(0.5, 0.5)) * c
				var r := c * 0.4
				var alpha := 1.0
				match _phase:
					"swap", "bad":
						var f := clampf(_t / SWAP_T, 0.0, 1.0)
						if _phase == "bad":
							f = 1.0 - absf(1.0 - _t / SWAP_T)
						if v == _swap_a:
							center = center.lerp(br.position + (Vector2(_swap_b) + Vector2(0.5, 0.5)) * c, f)
						elif v == _swap_b:
							center = center.lerp(br.position + (Vector2(_swap_a) + Vector2(0.5, 0.5)) * c, f)
					"clear":
						if _cleared.has(v):
							var f2 := clampf(_t / CLEAR_T, 0.0, 1.0)
							r *= 1.0 + 0.3 * f2
							alpha = 1.0 - f2
					"fall":
						var d: Array = _drop.get(x, [-1, 0])
						if y <= int(d[0]):
							center.y -= int(d[1]) * c * (1.0 - clampf(_t / FALL_T, 0.0, 1.0))
				if v == _sel:
					draw_circle(center, c * 0.48, Color(UI.GOLD, 0.45))
				elif hint_on and _hint.has(v):
					draw_circle(center, c * 0.48, Color(UI.GREEN, 0.35))
				draw_button(self, center, r, k, alpha)
		# Nước còn lại nằm ở phiếu khách; lúc sắp hết thì tô đỏ.

	## Phiếu của khách: các loại cúc cần và số còn thiếu, cùng số nước đổi còn lại.
	func _draw_order() -> void:
		var orr := order_rect()
		draw_rect(orr, Color(1, 1, 1, 0.75))
		draw_rect(orr, Color("#d9b48c"), false, 3.0)
		var font := get_theme_default_font()
		var x := orr.position.x + 30.0
		var cy := orr.get_center().y
		for k: int in game.targets:
			var left := int(game.targets[k])
			draw_button(self, Vector2(x + 40, cy), 38.0, k, 1.0 if left > 0 else 0.45)
			var txt := "đủ" if left <= 0 else str(left)
			draw_string(font, Vector2(x + 92, cy + 18), txt, HORIZONTAL_ALIGNMENT_LEFT, 120, 54, UI.GREEN if left <= 0 else UI.TEXT)
			x += 220.0
		var m: int = game.moves_left
		var col := UI.ROSE if m <= 3 else UI.TEXT
		draw_string(font, Vector2(orr.end.x - 280, cy - 10), "Còn", HORIZONTAL_ALIGNMENT_RIGHT, 250, 34, UI.TEXT)
		draw_string(font, Vector2(orr.end.x - 280, cy + 44), "%d nước" % m, HORIZONTAL_ALIGNMENT_RIGHT, 250, 54, col)

	## Một chiếc cúc loại kind, tâm center, bán kính r. Mỗi loại khác cả màu lẫn hình cho dễ phân biệt.
	static func draw_button(ci: CanvasItem, center: Vector2, r: float, kind: int, alpha: float = 1.0) -> void:
		var col := Color(str(COLORS[kind % COLORS.size()]))
		col.a = alpha
		var edge := col.darkened(0.35)
		var hole := Color(edge.darkened(0.3), 0.85 * alpha)
		var shine := Color(1, 1, 1, 0.55 * alpha)
		var pts := PackedVector2Array()
		match kind % 7:
			2:  # hoa 5 cánh
				for i in 5:
					var a := TAU * i / 5.0 - PI / 2.0
					ci.draw_circle(center + Vector2(cos(a), sin(a)) * r * 0.5, r * 0.5, edge)
				for i in 5:
					var a := TAU * i / 5.0 - PI / 2.0
					ci.draw_circle(center + Vector2(cos(a), sin(a)) * r * 0.5, r * 0.42, col)
				ci.draw_circle(center, r * 0.42, col.lightened(0.25))
			3:  # vuông bo góc
				var s := r * 0.86
				ci.draw_rect(Rect2(center - Vector2(s, s), Vector2(s, s) * 2.0), edge)
				ci.draw_rect(Rect2(center - Vector2(s, s) * 0.86, Vector2(s, s) * 1.72), col)
			4:  # tim
				for i in 32:
					var t := TAU * i / 32.0
					pts.append(center + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * r / 16.0 + Vector2(0, r * 0.1))
			5:  # lục giác
				for i in 6:
					var a := TAU * i / 6.0
					pts.append(center + Vector2(cos(a), sin(a)) * r)
			6:  # lá
				for i in 24:
					var t := TAU * i / 24.0
					pts.append(center + Vector2(cos(t) * r * 0.62, sin(t) * r).rotated(0.6))
			_:  # tròn
				ci.draw_circle(center, r, edge)
				ci.draw_circle(center, r * 0.86, col)
				ci.draw_arc(center, r * 0.62, 0, TAU, 24, Color(edge, 0.6 * alpha), maxf(1.5, r * 0.06))
		if not pts.is_empty():
			ci.draw_colored_polygon(pts, col)
			pts.append(pts[0])
			ci.draw_polyline(pts, edge, maxf(2.0, r * 0.1), true)
		# Lỗ cúc: loại 1 có 2 lỗ, còn lại 4 lỗ
		var hr := r * 0.11
		var off := r * 0.22
		if kind % 7 == 1:
			for sx: float in [-1.0, 1.0]:
				ci.draw_circle(center + Vector2(sx * off, 0), hr * 1.15, hole)
		else:
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					ci.draw_circle(center + Vector2(sx * off, sy * off), hr, hole)
		ci.draw_circle(center + Vector2(-r * 0.42, -r * 0.42), r * 0.12, shine)
