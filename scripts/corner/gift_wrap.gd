extends CornerGame
## Trò GÓI QUÀ: nắp hộp quà chia ô, mỗi ô một khúc ruy băng. Chạm ô để xoay khúc ruy băng 90 độ, nối thành
## một dải liền về chiếc nơ ở giữa nắp, không còn đầu hở. Khúc nào đã nối về nơ thì sáng màu.
## Hộp sau to hơn và ít giờ hơn. Mỗi hộp có một lần gợi ý miễn phí (xoay đúng một ô gần nơ nhất).
## Mỗi hộp gói xong được xu và tính vào Chồng hộp quà ở tiệm. Hết giờ: xem quảng cáo được thêm giờ
## (một lần mỗi lượt). Luật ở RibbonBoard (scripts/corner/ribbon_board.gd). Số liệu ở data/corner.json, mục "goi_qua".

## Giấy gói và ruy băng cho từng hộp: [màu giấy, màu họa tiết, màu ruy băng, kiểu họa tiết].
const PAPERS := [
	["#fde2e4", "#f6a5b8", "#d94f7c", "dots"],
	["#e3f1fb", "#a9cdee", "#e0a93b", "stripes"],
	["#fff3d6", "#f5d38a", "#d64545", "stars"],
	["#e6f5ea", "#a8d8b5", "#c0392b", "dots"],
	["#efe6fa", "#c9b3ec", "#e0a93b", "stripes"],
	["#ffe8dc", "#f7b99a", "#3f7fbf", "stars"],
	["#d64545", "#e98080", "#f5c84b", "dots"],
	["#fdf0e0", "#e9c79b", "#4caf6a", "stripes"],
]

var cfg: Dictionary = {}
var board: RibbonBoard
var done := 0               ## số hộp đã gói xong trong lượt
var time_left := 0.0
var time_max := 1.0
var hints_left := 0
var next_in := -1.0
var run_seed := 0
var for_whom := ""          ## tên khách nhận hộp đang gói (cho vui)
var view: RibbonView
var hint_button: Button


func _init() -> void:
	game_id = "goi_qua"
	title = "Gói quà"
	cfg = Data.corner.get("goi_qua", {})


func _build() -> void:
	view = RibbonView.new()
	view.game = self
	add_child(view)
	view.board_mark = Control.new()
	view.board_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(view.board_mark)
	hint_button = UI.button("Gợi ý", UI.BLUE, 40, 110)
	hint_button.pressed.connect(use_hint)
	add_child(hint_button)
	resized.connect(_place_view)
	_place_view()
	# Hộp mẫu để lời hướng dẫn lần đầu chỉ vào.
	new_box(0, 1)


func _place_view() -> void:
	var pr := play_rect()
	view.position = pr.position + Vector2(0, 90)
	view.size = Vector2(pr.size.x, pr.size.y - 90 - 150)
	hint_button.size = Vector2(360, 110)
	hint_button.position = Vector2((size.x - 360) / 2.0, pr.end.y - 120)
	view.place_marks()


func tutorial_targets() -> Dictionary:
	return {"board": view.board_mark, "hint": hint_button}


## Cỡ hộp thứ k: {"w", "h", "seconds"}.
func box_params(k: int) -> Dictionary:
	var sizes: Array = cfg.get("boxes", [[4, 4]])
	var s: Array = sizes[mini(k, sizes.size() - 1)]
	var factor := maxf(1.0 - float(cfg.get("time_step", 0.05)) * k, float(cfg.get("time_min", 0.6)))
	return {"w": int(s[0]), "h": int(s[1]),
			"seconds": float(cfg.get("seconds_per_tile", 2.0)) * int(s[0]) * int(s[1]) * factor}


func paper(k: int) -> Array:
	return PAPERS[k % PAPERS.size()]


func start_run() -> void:
	super.start_run()
	done = 0
	next_in = -1.0
	run_seed = randi()
	new_box(0, run_seed)


func new_box(k: int, seed_value: int) -> void:
	var p := box_params(k)
	board = RibbonBoard.generate(int(p["w"]), int(p["h"]), seed_value + k * 7919)
	time_max = float(p["seconds"])
	time_left = time_max
	hints_left = int(cfg.get("hints_per_box", 1))
	var who: Array = GameState.unlocked_customers()
	for_whom = str((who[(seed_value + k) % who.size()] as Dictionary).get("name", "")) if not who.is_empty() else ""
	view.reset()
	_update_info()


func _update_info() -> void:
	var lit := board.lit().size()
	var line := "Hộp %d · Ruy băng nối về nơ: %d/%d ô" % [done + 1, lit, board.cells()]
	if for_whom != "":
		line += "\nQuà của %s" % for_whom
	info.text = line
	hint_button.text = "Gợi ý (%d)" % hints_left if hints_left > 0 else "Hết gợi ý"
	hint_button.disabled = hints_left <= 0


## Chạm ô c: xoay khúc ruy băng. Gọi từ RibbonView.
func tap(c: Vector2i) -> void:
	if not running or paused or next_in >= 0.0 or not board.in_board(c):
		return
	var before := board.lit().size()
	board.rotate(c)
	view.spin(c)
	Audio.play("click")
	_after_change(board.lit().size() > before)


func _after_change(grew: bool) -> void:
	_update_info()
	view.queue_redraw()
	if board.is_done():
		_on_box_done()
	elif grew:
		UI.buzz(true)


func use_hint() -> void:
	if not running or paused or hints_left <= 0 or next_in >= 0.0:
		return
	var c := board.hint_cell()
	if c.x < 0:
		return
	hints_left -= 1
	for i in board.taps_needed(c):
		board.rotate(c)
	view.spin(c)
	view.flash(c)
	Audio.play("ting")
	_after_change(true)


func _on_box_done() -> void:
	done += 1
	GameState.add_gifts(1)
	var line := "Gói xong!"
	if for_whom != "":
		line += " Thắt nơ quà cho %s" % for_whom
	say(line)
	Audio.play("star")
	UI.sparkle(self, view.position + view.board_rect().get_center(), Color("#ffd54a"), 30)
	_update_info()
	next_in = 1.2


func _process(delta: float) -> void:
	view.tick(delta)
	if not running or paused:
		return
	if next_in >= 0.0:
		next_in -= delta
		if next_in < 0.0:
			new_box(done, run_seed)
		return
	time_left = maxf(time_left - delta, 0.0)
	view.queue_redraw()
	if time_left <= 0.0:
		offer_continue("Hết giờ!", "Xem quảng cáo, thêm %d giây" % int(cfg.get("extra_seconds", 20)), "goi_qua_time",
				func() -> void: time_left += float(cfg.get("extra_seconds", 20)))


func collect_rewards() -> Dictionary:
	var coins := done * int(cfg.get("coins_per_box", 6))
	var lines: Array = ["Gói xong %d hộp quà" % done]
	if coins > 0:
		lines.append("+%d xu" % coins)
	if not GameState.decor_owned("chong_qua"):
		var need := int(Data.decor_item("chong_qua").get("need_gifts", 10))
		lines.append("Chồng hộp quà: %d/%d hộp" % [mini(GameState.gifts_total(), need), need])
	if done > 0:
		Daily.note_corner("goi_qua", done)
	GameState.save()
	return {"score": done, "lines": lines, "coins": coins}


## Nắp hộp quà và các khúc ruy băng: vẽ và nhận chạm.
class RibbonView:
	extends Control

	var game
	var board_mark: Control
	var _spin: Dictionary = {}    ## ô -> góc còn lại của hiệu ứng xoay (radian)
	var _flash: Dictionary = {}   ## ô -> thời gian còn sáng viền gợi ý

	func reset() -> void:
		_spin = {}
		_flash = {}
		place_marks()
		queue_redraw()

	func spin(c: Vector2i) -> void:
		_spin[c] = PI / 2.0

	func flash(c: Vector2i) -> void:
		_flash[c] = 1.2

	func tick(delta: float) -> void:
		if _spin.is_empty() and _flash.is_empty():
			return
		for c: Vector2i in _spin.keys():
			_spin[c] = float(_spin[c]) - delta * 12.0
			if float(_spin[c]) <= 0.0:
				_spin.erase(c)
		for c: Vector2i in _flash.keys():
			_flash[c] = float(_flash[c]) - delta
			if float(_flash[c]) <= 0.0:
				_flash.erase(c)
		queue_redraw()

	func place_marks() -> void:
		if board_mark == null or game == null or game.board == null:
			return
		var br := board_rect()
		board_mark.position = br.position
		board_mark.size = br.size

	func cell() -> float:
		var b: RibbonBoard = game.board
		return floorf(minf(minf((size.x - 80.0) / b.w, (size.y - 130.0) / b.h), 200.0))

	func board_rect() -> Rect2:
		var b: RibbonBoard = game.board
		var c := cell()
		var bs := Vector2(b.w * c, b.h * c)
		return Rect2(Vector2((size.x - bs.x) / 2.0, 70.0), bs)

	func cell_at(p: Vector2) -> Vector2i:
		var br := board_rect()
		var v := ((p - br.position) / cell()).floor()
		return Vector2i(int(v.x), int(v.y))

	func center(c: Vector2i) -> Vector2:
		return board_rect().position + (Vector2(c) + Vector2(0.5, 0.5)) * cell()

	func _draw() -> void:
		if game == null or game.board == null:
			return
		var b: RibbonBoard = game.board
		var c := cell()
		var br := board_rect()
		var pap: Array = game.paper(game.done)
		var paper_col := Color(str(pap[0]))
		var motif := Color(str(pap[1]))
		var ribbon := Color(str(pap[2]))
		# Thanh thời gian
		var frac: float = clampf(game.time_left / maxf(game.time_max, 0.01), 0.0, 1.0)
		var bar := Rect2(30, 0, size.x - 60, 30)
		draw_rect(bar, Color(1, 1, 1, 0.7))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), UI.GREEN.lerp(UI.ROSE, 1.0 - frac))
		# Thân hộp lộ dưới nắp, bóng đổ và nắp
		var lid := br.grow(16)
		draw_rect(Rect2(lid.position + Vector2(10, 22), lid.size), Color(0, 0, 0, 0.12))
		draw_rect(Rect2(lid.position.x + 10, lid.end.y - 6, lid.size.x - 20, 40), paper_col.darkened(0.18))
		draw_rect(lid, paper_col)
		draw_rect(lid, paper_col.darkened(0.25), false, 4.0)
		_draw_motif(lid, motif, str(pap[3]), c)
		# Đường gấp giấy mờ chia ô
		for y in range(1, b.h):
			draw_line(Vector2(br.position.x, br.position.y + y * c), Vector2(br.end.x, br.position.y + y * c), Color(paper_col.darkened(0.12), 0.5), 1.5)
		for x in range(1, b.w):
			draw_line(Vector2(br.position.x + x * c, br.position.y), Vector2(br.position.x + x * c, br.end.y), Color(paper_col.darkened(0.12), 0.5), 1.5)
		var lit := b.lit()
		var all_done := b.is_done()
		var rw := c * 0.34
		for y in b.h:
			for x in b.w:
				var cc := Vector2i(x, y)
				var on := lit.has(cc)
				var col := ribbon if on else ribbon.lerp(Color(0.82, 0.8, 0.8), 0.6)
				if _flash.has(cc):
					draw_rect(Rect2(br.position + Vector2(cc) * c, Vector2(c, c)).grow(-3), Color(1, 0.95, 0.5, 0.5))
				_draw_tile(cc, b.mask(cc), col, rw, c, cc == b.bow)
		# Chiếc nơ to giữa nắp
		var bc := center(b.bow)
		var bow_col := ribbon if lit.size() > 1 or all_done else ribbon.lerp(Color(0.82, 0.8, 0.8), 0.4)
		_draw_bow(bc, c * 0.55, bow_col)
		if all_done:
			draw_rect(lid.grow(6), Color(1, 0.85, 0.3, 0.6), false, 8.0)

	## Họa tiết giấy gói trải đều nắp hộp.
	func _draw_motif(r: Rect2, col: Color, kind: String, c: float) -> void:
		var step := maxf(c * 0.5, 36.0)
		match kind:
			"stripes":
				var x := r.position.x + step * 0.5
				while x < r.end.x:
					draw_line(Vector2(x, r.position.y + 4), Vector2(x, r.end.y - 4), Color(col, 0.55), step * 0.18)
					x += step
			"stars":
				var row := 0
				var y := r.position.y + step * 0.5
				while y < r.end.y:
					var x := r.position.x + step * (0.5 if row % 2 == 0 else 1.0)
					while x < r.end.x - 6:
						_star(Vector2(x, y), step * 0.16, Color(col, 0.7))
						x += step
					y += step
					row += 1
			_:
				var row := 0
				var y := r.position.y + step * 0.5
				while y < r.end.y:
					var x := r.position.x + step * (0.5 if row % 2 == 0 else 1.0)
					while x < r.end.x - 6:
						draw_circle(Vector2(x, y), step * 0.13, Color(col, 0.7))
						x += step
					y += step
					row += 1

	func _star(p: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2.0 + i * PI / 5.0
			pts.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
		draw_colored_polygon(pts, col)

	## Một khúc ruy băng: dải từ tâm ô ra từng mép mà mặt nạ chĩa tới. Ô đang xoay thì vẽ nghiêng theo hiệu ứng.
	func _draw_tile(cc: Vector2i, m: int, col: Color, rw: float, c: float, is_bow: bool) -> void:
		var ctr := center(cc)
		draw_set_transform(ctr, -float(_spin.get(cc, 0.0)), Vector2.ONE)
		var edge := col.darkened(0.3)
		var half := c / 2.0
		var arms := 0
		for d: int in RibbonBoard.DIRS:
			if m & d:
				arms += 1
				var dir := Vector2(RibbonBoard.STEP[d])
				var side := Vector2(-dir.y, dir.x)
				var a := -side * rw / 2.0
				var bpt := dir * half
				var poly := PackedVector2Array([a, a + bpt, a + bpt + side * rw, a + side * rw])
				draw_colored_polygon(poly, col)
				draw_line(a, a + bpt, edge, 2.5)
				draw_line(a + side * rw, a + bpt + side * rw, edge, 2.5)
				# Đường may viền giữa dải ruy băng
				draw_line(dir * rw * 0.5, bpt, Color(1, 1, 1, 0.35), 2.0)
		if arms >= 2 or is_bow:
			draw_rect(Rect2(Vector2(-rw, -rw) / 2.0, Vector2(rw, rw)), col)
		elif arms == 1 and not is_bow:
			# Đầu ruy băng: một chiếc thẻ tròn nhỏ có đính kim tuyến.
			draw_circle(Vector2.ZERO, rw * 0.62, col.darkened(0.15))
			draw_circle(Vector2.ZERO, rw * 0.4, Color("#fff4c2"))
			draw_circle(Vector2.ZERO, rw * 0.16, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_bow(p: Vector2, s: float, col: Color) -> void:
		var dark := col.darkened(0.3)
		for sgn: float in [-1.0, 1.0]:
			var loop := PackedVector2Array([p, p + Vector2(sgn * s, -s * 0.62), p + Vector2(sgn * s * 1.12, -s * 0.05), p + Vector2(sgn * s * 0.9, s * 0.42)])
			draw_colored_polygon(loop, col)
			draw_polyline(loop + PackedVector2Array([p]), dark, 3.0, true)
			var tail := PackedVector2Array([p, p + Vector2(sgn * s * 0.35, s * 1.0), p + Vector2(sgn * s * 0.6, s * 0.85)])
			draw_colored_polygon(tail, col.darkened(0.1))
		draw_circle(p, s * 0.26, col.lightened(0.1))
		draw_arc(p, s * 0.26, 0, TAU, 24, dark, 3.0, true)
		draw_circle(p - Vector2(s, s) * 0.08, s * 0.08, Color(1, 1, 1, 0.6))

	func _gui_input(event: InputEvent) -> void:
		# Chỉ nghe chuột (chạm trên điện thoại được Godot đổi thành chuột), như các trò khác.
		if game == null:
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and board_rect().has_point(mb.position):
				game.tap(cell_at(mb.position))
