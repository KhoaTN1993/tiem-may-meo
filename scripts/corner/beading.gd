extends CornerGame
## Trò ĐÍNH HẠT CƯỜM: kéo sợi chỉ nối hai hạt cườm cùng màu, các sợi không cắt nhau và phải phủ kín miếng vải.
## Kéo từ một hạt (hoặc từ giữa sợi đã có) qua các ô cạnh nhau tới hạt cùng màu. Đi đè lên sợi khác thì sợi kia bị cắt.
## Miếng sau to hơn, nhiều màu hơn, ít giờ hơn. Mỗi miếng có một lần gợi ý miễn phí (đặt sẵn một sợi đúng).
## Mỗi miếng xong thành một vòng cườm tặng khách quen (thêm điểm thân thiết), gom đủ thì nhận Rèm hạt cườm ở tiệm.
## Hết giờ: xem quảng cáo được thêm giờ (một lần mỗi lượt). Luật ở BeadBoard (scripts/corner/bead_board.gd).
## Số liệu ở data/corner.json, mục "hat_cuom".

const COLORS := ["#e85d8a", "#4f9ad6", "#f2b632", "#4caf6a", "#8f5bd1", "#f4793b", "#3fbfb0", "#a0522d"]

var cfg: Dictionary = {}
var board: BeadBoard
var done := 0               ## số miếng đã đính xong trong lượt
var time_left := 0.0
var time_max := 1.0
var hints_left := 0
var gifts: Dictionary = {}  ## khách quen -> số vòng cườm được tặng trong lượt
var next_in := -1.0
var run_seed := 0
var view: BeadView
var hint_button: Button


func _init() -> void:
	game_id = "hat_cuom"
	title = "Đính hạt cườm"
	cfg = Data.corner.get("hat_cuom", {})


func _build() -> void:
	view = BeadView.new()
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
	# Miếng mẫu để lời hướng dẫn lần đầu chỉ vào.
	new_board(0, 1)


func _place_view() -> void:
	var pr := play_rect()
	view.position = pr.position + Vector2(0, 90)
	view.size = Vector2(pr.size.x, pr.size.y - 90 - 150)
	hint_button.size = Vector2(360, 110)
	hint_button.position = Vector2((size.x - 360) / 2.0, pr.end.y - 120)
	view.place_marks()


func tutorial_targets() -> Dictionary:
	return {"board": view.board_mark, "hint": hint_button}


## Cỡ miếng thứ k: {"w", "h", "colors", "seconds"}.
func board_params(k: int) -> Dictionary:
	var sizes: Array = cfg.get("boards", [[5, 5, 4]])
	var s: Array = sizes[mini(k, sizes.size() - 1)]
	var factor := maxf(1.0 - float(cfg.get("time_step", 0.05)) * k, float(cfg.get("time_min", 0.6)))
	return {"w": int(s[0]), "h": int(s[1]), "colors": int(s[2]),
			"seconds": float(cfg.get("seconds_per_cell", 2.2)) * int(s[0]) * int(s[1]) * factor}


func start_run() -> void:
	super.start_run()
	done = 0
	gifts = {}
	next_in = -1.0
	run_seed = randi()
	new_board(0, run_seed)


func new_board(k: int, seed_value: int) -> void:
	var p := board_params(k)
	board = BeadBoard.generate(int(p["w"]), int(p["h"]), int(p["colors"]), seed_value + k * 7919, int(cfg.get("min_len", 3)))
	time_max = float(p["seconds"])
	time_left = time_max
	hints_left = int(cfg.get("hints_per_board", 1))
	view.reset()
	_update_info()


func _update_info() -> void:
	info.text = "Miếng %d · Nối %d/%d màu · Vòng cườm đã tặng: %d" % [done + 1, board.connected_count(), board.colors(), _gift_count()]
	hint_button.text = "Gợi ý (%d)" % hints_left if hints_left > 0 else "Hết gợi ý"
	hint_button.disabled = hints_left <= 0


func _gift_count() -> int:
	var n := 0
	for v: Variant in gifts.values():
		n += int(v)
	return n


## Gọi từ BeadView sau mỗi lần sợi chỉ thay đổi.
func on_changed(just_connected: bool) -> void:
	_update_info()
	if just_connected:
		Audio.play("ting")
		UI.buzz(true)
	if board.is_done():
		_on_board_done()
	elif board.connected_count() == board.colors() and just_connected:
		say("Nối đủ rồi, phủ kín vải nữa nhé", UI.BLUE)


func use_hint() -> void:
	if not running or paused or hints_left <= 0 or next_in >= 0.0:
		return
	var k := board.hint_color()
	if k < 0:
		return
	hints_left -= 1
	board.reveal(k)
	view.cancel_drag()
	Audio.play("click")
	on_changed(true)


func _on_board_done() -> void:
	done += 1
	view.cancel_drag()
	var line := "Đính xong!"
	if _gift_count() < int(cfg.get("bracelets_per_run", 3)):
		var cid := _gift_target()
		if cid != "":
			gifts[cid] = int(gifts.get(cid, 0)) + 1
			GameState.add_bracelets(1)
			line += " Tặng %s một vòng cườm" % str(Data.cat(cid).get("name", cid))
	say(line)
	Audio.play("star")
	UI.sparkle(self, view.position + view.board_rect().get_center(), Color("#ffd54a"), 30)
	_update_info()
	next_in = 1.2


## Khách quen được tặng vòng cườm: người đang ít điểm thân thiết nhất trong các khách đã mở.
func _gift_target() -> String:
	var best := ""
	var best_pts := 1 << 30
	var friends: Dictionary = Data.friends.get("friends", {})
	for c: Dictionary in GameState.unlocked_customers():
		var cid := str(c.get("id", ""))
		if not friends.has(cid):
			continue
		var pts := Friends.points(cid) + int(gifts.get(cid, 0)) * int(cfg.get("friend_points", 1))
		if pts < best_pts:
			best = cid
			best_pts = pts
	return best


func _process(delta: float) -> void:
	if not running or paused:
		return
	if next_in >= 0.0:
		next_in -= delta
		if next_in < 0.0:
			new_board(done, run_seed)
		return
	time_left = maxf(time_left - delta, 0.0)
	view.queue_redraw()
	if time_left <= 0.0:
		view.cancel_drag()
		offer_continue("Hết giờ!", "Xem quảng cáo, thêm %d giây" % int(cfg.get("extra_seconds", 20)), "hat_cuom_time",
				func() -> void: time_left += float(cfg.get("extra_seconds", 20)))


func show_help() -> void:
	view.cancel_drag()
	super.show_help()


func collect_rewards() -> Dictionary:
	var coins := done * int(cfg.get("coins_per_board", 6))
	var lines: Array = ["Đính xong %d miếng vải" % done]
	if coins > 0:
		lines.append("+%d xu" % coins)
	for cid: String in gifts:
		var add := int(gifts[cid]) * int(cfg.get("friend_points", 1))
		var up := Friends.add_points(cid, add)
		var nm := str(Data.cat(cid).get("name", cid))
		if up > 0:
			lines.append("Tặng %s vòng cườm: lên %d tim!" % [nm, up])
		else:
			lines.append("Tặng %s vòng cườm: +%d điểm thân thiết" % [nm, add])
	gifts = {}
	if not GameState.decor_owned("rem_cuom"):
		var need := int(Data.decor_item("rem_cuom").get("need_bracelets", 12))
		lines.append("Rèm hạt cườm: %d/%d vòng" % [mini(GameState.bracelets_total(), need), need])
	if done > 0:
		Daily.note_corner("hat_cuom", done)
	Friends.updated.emit()
	GameState.save()
	return {"score": done, "lines": lines, "coins": coins}


## Miếng vải, hạt cườm và sợi chỉ: vẽ và nhận kéo.
class BeadView:
	extends Control

	var game
	var board_mark: Control
	var _drag := -1             ## màu đang kéo, -1 nếu không kéo

	func reset() -> void:
		_drag = -1
		place_marks()
		queue_redraw()

	func cancel_drag() -> void:
		_drag = -1
		queue_redraw()

	func place_marks() -> void:
		if board_mark == null or game == null or game.board == null:
			return
		var br := board_rect()
		board_mark.position = br.position
		board_mark.size = br.size

	func cell() -> float:
		var b: BeadBoard = game.board
		return floorf(minf(minf((size.x - 40.0) / b.w, (size.y - 70.0) / b.h), 190.0))

	func board_rect() -> Rect2:
		var b: BeadBoard = game.board
		var c := cell()
		var bs := Vector2(b.w * c, b.h * c)
		return Rect2(Vector2((size.x - bs.x) / 2.0, 60.0), bs)

	func cell_at(p: Vector2) -> Vector2i:
		var br := board_rect()
		var v := ((p - br.position) / cell()).floor()
		return Vector2i(int(v.x), int(v.y))

	func center(c: Vector2i) -> Vector2:
		return board_rect().position + (Vector2(c) + Vector2(0.5, 0.5)) * cell()

	func _draw() -> void:
		if game == null or game.board == null:
			return
		var b: BeadBoard = game.board
		var c := cell()
		var br := board_rect()
		# Thanh thời gian
		var frac: float = clampf(game.time_left / maxf(game.time_max, 0.01), 0.0, 1.0)
		var bar := Rect2(30, 0, size.x - 60, 30)
		draw_rect(bar, Color(1, 1, 1, 0.7))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), UI.GREEN.lerp(UI.ROSE, 1.0 - frac))
		# Khung thêu gỗ và miếng vải
		draw_rect(br.grow(22), Color("#b07a4f"))
		draw_rect(br.grow(10), Color("#d9a877"))
		draw_rect(br, Color("#fbf3e6"))
		# Ô đã có sợi chỉ nhuộm nhạt màu của sợi
		for k: int in b.paths:
			var col := Color(str(COLORS[k % COLORS.size()]))
			for v: Vector2i in b.paths[k]:
				draw_rect(Rect2(br.position + Vector2(v) * c, Vector2(c, c)), Color(col, 0.18))
		# Lỗ kim mờ ở giữa mỗi ô và đường kẻ ô
		for y in b.h:
			for x in b.w:
				var r := Rect2(br.position + Vector2(x, y) * c, Vector2(c, c))
				draw_rect(r, Color("#e8d8c2"), false, 1.5)
				draw_circle(r.get_center(), maxf(2.0, c * 0.03), Color("#d8c3a5"))
		# Sợi chỉ
		var lw := maxf(8.0, c * 0.2)
		for k: int in b.paths:
			var p: Array = b.paths[k]
			if p.size() < 2:
				continue
			var col := Color(str(COLORS[k % COLORS.size()]))
			var pts := PackedVector2Array()
			for v: Vector2i in p:
				pts.append(center(v))
			draw_polyline(pts, col.darkened(0.25), lw + 4.0, true)
			draw_polyline(pts, col, lw, true)
			for pt: Vector2 in pts:
				draw_circle(pt, lw / 2.0 + 2.0, col.darkened(0.25))
				draw_circle(pt, lw / 2.0, col)
			# Hạt cườm nhỏ đính dọc sợi
			for i in range(1, p.size() - 1):
				draw_circle(pts[i], lw * 0.32, col.lightened(0.45))
		# Hạt cườm to ở hai đầu
		for k in b.colors():
			var col := Color(str(COLORS[k % COLORS.size()]))
			var done_k := b.is_joined(k)
			for e: Vector2i in b.ends[k]:
				var ctr := center(e)
				var r := c * 0.34
				if done_k:
					draw_circle(ctr, r + 8.0, Color(col, 0.3))
				draw_circle(ctr + Vector2(2, 4), r, Color(0, 0, 0, 0.15))
				draw_circle(ctr, r, col)
				draw_arc(ctr, r, 0, TAU, 28, col.darkened(0.3), 3.0, true)
				draw_circle(ctr - Vector2(r, r) * 0.35, r * 0.28, Color(1, 1, 1, 0.75))
				draw_circle(ctr, r * 0.16, col.darkened(0.45))

	func _gui_input(event: InputEvent) -> void:
		# Chỉ nghe chuột (chạm trên điện thoại được Godot đổi thành chuột), như các trò khác.
		if game == null or not game.running or game.paused or game.next_in >= 0.0:
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := event as InputEventMouseButton
			if mb.pressed:
				press_at(mb.position)
			else:
				_drag = -1
		elif event is InputEventMouseMotion and _drag >= 0:
			drag_to((event as InputEventMouseMotion).position)

	func press_at(p: Vector2) -> void:
		var b: BeadBoard = game.board
		var was := b.connected_count()
		_drag = b.start(cell_at(p))
		if _drag >= 0:
			Audio.play("click")
			game.on_changed(b.connected_count() > was)
		queue_redraw()

	## Kéo tới điểm p. Ngón tay lướt nhanh qua nhiều ô thì đi từng ô một theo đường thẳng.
	func drag_to(p: Vector2) -> void:
		var b: BeadBoard = game.board
		if _drag < 0:
			return
		var target := cell_at(p)
		var guard := 0
		while guard < 40:
			guard += 1
			var path: Array = b.paths.get(_drag, [])
			if path.is_empty():
				_drag = -1
				break
			var head: Vector2i = path[path.size() - 1]
			if head == target:
				break
			var d := target - head
			var step := Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
			var before := b.is_joined(_drag)
			if not b.extend(_drag, head + step):
				# Thử đi theo trục kia trước khi dừng.
				var alt := Vector2i(0, signi(d.y)) if step.x != 0 else Vector2i(signi(d.x), 0)
				if alt == Vector2i.ZERO or not b.extend(_drag, head + alt):
					break
			game.on_changed(b.is_joined(_drag) and not before)
			if game.board != b or not game.running:
				break
		queue_redraw()
