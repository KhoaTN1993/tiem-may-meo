extends CornerGame
## Trò TÌM ĐỒ THẤT LẠC: bàn may của ông chủ bừa bộn, tìm đủ các món trong danh sách trước khi hết giờ.
## Chạm đúng món là tìm được; chạm trượt mất vài giây. Bàn sau nhiều món cần tìm hơn, nhiều đồ bày lẫn hơn,
## đồ nhỏ hơn và ít giờ hơn. Lâu không tìm được món nào thì một món khẽ lấp lánh gợi ý.
## Mỗi bàn dọn xong được 1 phiếu làm lại (tối đa vài phiếu mỗi lượt): bước may ở tiệm chưa đạt thì dùng phiếu làm lại.
## Hết giờ: xem quảng cáo được thêm giờ (một lần mỗi lượt). Số liệu ở data/corner.json, mục "tim_do".
## Bàn tạo bằng Clutter (scripts/corner/clutter.gd), đồ vẽ bằng ClutterArt (scripts/ui/clutter_art.gd).

var cfg: Dictionary = {}
var clutter: Clutter
var done := 0               ## số bàn đã tìm đủ trong lượt
var found := 0              ## tổng số món tìm được trong lượt
var time_left := 0.0
var time_max := 1.0
var tickets_got := 0        ## phiếu làm lại nhận trong lượt
var next_in := -1.0         ## đếm lùi sang bàn mới
var idle := 0.0             ## số giây từ lần tìm được gần nhất (để gợi ý)
var run_seed := 0
var view: TableView


func _init() -> void:
	game_id = "tim_do"
	title = "Tìm đồ thất lạc"
	cfg = Data.corner.get("tim_do", {})


func _build() -> void:
	view = TableView.new()
	view.game = self
	add_child(view)
	view.table_mark = Control.new()
	view.list_mark = Control.new()
	for m: Control in [view.table_mark, view.list_mark]:
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(m)
	resized.connect(_place_view)
	_place_view()
	# Bàn mẫu để lời hướng dẫn lần đầu chỉ vào.
	new_table(0, 1)


func _place_view() -> void:
	var pr := play_rect()
	view.position = pr.position + Vector2(0, 90)
	view.size = Vector2(pr.size.x, pr.size.y - 90)
	view.place_marks()


func tutorial_targets() -> Dictionary:
	return {"table": view.table_mark, "list": view.list_mark}


func start_run() -> void:
	super.start_run()
	done = 0
	found = 0
	tickets_got = 0
	next_in = -1.0
	run_seed = randi()
	new_table(0, run_seed)


func new_table(k: int, seed_value: int) -> void:
	var p := GameState.clutter_params(k)
	var names: Array = cfg.get("items", [])
	var area := view.table_rect().size if view.size.x > 10.0 else Vector2(920, 1000)
	var item_px := float(cfg.get("item_px", 130)) * float(p["size"])
	clutter = Clutter.generate(area, maxi(names.size(), 2), int(p["targets"]), int(p["decoys"]), item_px, seed_value + k * 7919)
	time_max = float(p["seconds"])
	time_left = time_max
	idle = 0.0
	view.reset()
	_update_info()


func _update_info() -> void:
	info.text = "Bàn %d · Còn %d món · Phiếu làm lại: %d" % [done + 1, clutter.left() if clutter else 0, GameState.retry_tickets()]


## Gọi từ TableView khi chạm (tọa độ trong mặt bàn).
func tap(p: Vector2) -> void:
	if not running or paused or next_in >= 0.0:
		return
	var i := clutter.target_at(p)
	if i >= 0 and clutter.find(i):
		found += 1
		idle = 0.0
		Audio.play("ting")
		UI.buzz(true)
		UI.sparkle(self, view.position + view.table_rect().position + Vector2(clutter.pieces[i]["pos"]), Color("#ffd54a"), 16)
		view.mark_found(i)
		_update_info()
		if clutter.is_done():
			_on_table_done()
		return
	var pen := float(cfg.get("wrong_penalty", 3))
	time_left = maxf(time_left - pen, 0.0)
	Audio.play("oops")
	say("Trượt! -%d giây" % int(pen), UI.ROSE)
	view.miss_at(p)


func _on_table_done() -> void:
	done += 1
	var bonus := ""
	if tickets_got < int(cfg.get("tickets_per_run", 2)):
		var n := GameState.add_retry_tickets(1)
		if n > 0:
			tickets_got += n
			bonus = " +1 phiếu làm lại"
	say("Tìm đủ rồi!" + bonus)
	Audio.play("star")
	_update_info()
	next_in = 1.0


## Món đang được gợi ý (lâu không tìm được món nào), -1 nếu chưa tới lúc.
func hint_index() -> int:
	if idle < float(cfg.get("hint_after", 12)) or clutter == null:
		return -1
	for i: int in clutter.targets():
		if not bool(clutter.pieces[i]["found"]):
			return i
	return -1


func _process(delta: float) -> void:
	view.tick(delta)
	if not running or paused:
		return
	if next_in >= 0.0:
		next_in -= delta
		if next_in < 0.0:
			new_table(done, run_seed)
		return
	time_left = maxf(time_left - delta, 0.0)
	idle += delta
	if time_left <= 0.0:
		offer_continue("Hết giờ!", "Xem quảng cáo, thêm %d giây" % int(cfg.get("extra_seconds", 15)), "tim_do_time",
				func() -> void: time_left += float(cfg.get("extra_seconds", 15)))


func collect_rewards() -> Dictionary:
	var coins := done * int(cfg.get("coins_per_table", 6)) + found
	var lines: Array = ["Dọn xong %d bàn · Tìm được %d món" % [done, found]]
	if coins > 0:
		lines.append("+%d xu" % coins)
	if tickets_got > 0:
		lines.append("+%d phiếu làm lại (bước may ở tiệm chưa đạt thì làm lại không cần quảng cáo)" % tickets_got)
	elif done > 0 and GameState.retry_tickets() >= int(cfg.get("ticket_cap", 5)):
		lines.append("Phiếu làm lại đã đầy (%d phiếu)" % GameState.retry_tickets())
	if done > 0:
		Daily.note_corner("tim_do", done)
	return {"score": done, "lines": lines, "coins": coins}


## Mặt bàn bừa bộn và danh sách món cần tìm: vẽ và nhận chạm.
class TableView:
	extends Control

	const SCRAPS := ["#f29bb8", "#8fd3c1", "#f5d76e", "#9db8e8", "#f4a259", "#c3a6e0", "#a8d672", "#e98b7b"]
	const LIST_H := 290.0

	var game
	var table_mark: Control
	var list_mark: Control
	var _fade: Dictionary = {}      ## món vừa tìm -> độ mờ còn lại (1 -> 0)
	var _misses: Array = []         ## [vị trí, thời gian còn] dấu chạm trượt
	var _t := 0.0

	func reset() -> void:
		_fade.clear()
		_misses.clear()
		place_marks()
		queue_redraw()

	func place_marks() -> void:
		if table_mark == null:
			return
		var tr := table_rect()
		table_mark.position = tr.position
		table_mark.size = tr.size
		var lr := list_rect()
		list_mark.position = lr.position
		list_mark.size = lr.size

	func table_rect() -> Rect2:
		return Rect2(20, 50, size.x - 40, size.y - LIST_H - 80)

	func list_rect() -> Rect2:
		return Rect2(0, size.y - LIST_H, size.x, LIST_H)

	func mark_found(i: int) -> void:
		_fade[i] = 1.0
		queue_redraw()

	func miss_at(p: Vector2) -> void:
		_misses.append([p, 0.5])
		queue_redraw()

	func tick(delta: float) -> void:
		_t += delta
		for k: int in _fade.keys():
			_fade[k] = float(_fade[k]) - delta * 2.0
			if float(_fade[k]) <= 0.0:
				_fade.erase(k)
		for m: Array in _misses:
			m[1] = float(m[1]) - delta
		_misses = _misses.filter(func(m: Array) -> bool: return float(m[1]) > 0.0)
		queue_redraw()

	func _draw() -> void:
		if game == null or game.clutter == null:
			return
		var c: Clutter = game.clutter
		# Thanh thời gian
		var frac: float = clampf(game.time_left / maxf(game.time_max, 0.01), 0.0, 1.0)
		var bar := Rect2(30, 0, size.x - 60, 30)
		draw_rect(bar, Color(1, 1, 1, 0.7))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), UI.GREEN.lerp(UI.ROSE, 1.0 - frac))
		# Mặt bàn gỗ
		var tr := table_rect()
		draw_rect(tr.grow(16), Color("#7a4b2c"))
		draw_rect(tr, Color("#c58b5a"))
		for y in range(int(tr.position.y) + 40, int(tr.end.y), 90):
			draw_line(Vector2(tr.position.x, y), Vector2(tr.end.x, y + 6), Color("#a8713f", 0.6), 3.0)
		draw_set_transform(tr.position, 0.0, Vector2.ONE)
		# Vải vụn lót dưới, có đường chỉ khâu
		for s: Dictionary in c.scraps:
			var col := Color(str(SCRAPS[int(s["color"]) % SCRAPS.size()]))
			var half: Vector2 = s["size"] / 2.0
			draw_set_transform(tr.position + Vector2(s["pos"]), float(s["rot"]), Vector2.ONE)
			draw_rect(Rect2(-half, s["size"]), col)
			draw_rect(Rect2(-half + Vector2(10, 10), s["size"] - Vector2(20, 20)), Color(1, 1, 1, 0.7), false, 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Đồ trên bàn, món sau đè món trước
		var hint: int = game.hint_index()
		for i: int in c.order:
			var q: Dictionary = c.pieces[i]
			var alpha := 1.0
			if bool(q["found"]):
				if not _fade.has(i):
					continue
				alpha = float(_fade[i])
			var pos: Vector2 = tr.position + Vector2(q["pos"])
			var px := float(q["size"])
			if bool(q["found"]):
				px *= 1.0 + (1.0 - alpha) * 0.4
			ClutterArt.draw_item(self, int(q["kind"]), pos, float(q["rot"]), px, alpha)
		# Gợi ý vẽ sau cùng để không bị đồ khác che: vòng vàng khẽ nhấp nháy quanh một món.
		if hint >= 0:
			var hq: Dictionary = c.pieces[hint]
			var hp: Vector2 = tr.position + Vector2(hq["pos"])
			var glow := 0.45 + 0.35 * sin(_t * 5.0)
			var hr := float(hq["size"]) * (0.62 + 0.05 * sin(_t * 5.0))
			draw_circle(hp, hr, Color(1, 0.95, 0.45, glow * 0.35))
			draw_arc(hp, hr, 0, TAU, 40, Color(1, 0.8, 0.2, glow), 6.0, true)
		for m: Array in _misses:
			var p: Vector2 = tr.position + (m[0] as Vector2)
			var a := float(m[1]) * 2.0
			draw_line(p + Vector2(-18, -18), p + Vector2(18, 18), Color(UI.ROSE, a), 6.0)
			draw_line(p + Vector2(18, -18), p + Vector2(-18, 18), Color(UI.ROSE, a), 6.0)
		_draw_list(c)

	## Danh sách món cần tìm: thẻ có hình và tên, món đã tìm được gạch đi.
	func _draw_list(c: Clutter) -> void:
		var lr := list_rect()
		draw_rect(lr, Color("#fff6e8"))
		draw_rect(lr, Color("#d9a877"), false, 4.0)
		var names: Array = game.cfg.get("items", [])
		var t: Array = c.targets()
		if t.is_empty():
			return
		var cols := ceili(t.size() / 2.0) if t.size() > 5 else t.size()
		var rows := 2 if t.size() > 5 else 1
		var cw := (lr.size.x - 20) / cols
		var ch := (lr.size.y - 20) / rows
		var font := ThemeDB.fallback_font
		for n in t.size():
			var i: int = t[n]
			var q: Dictionary = c.pieces[i]
			var cell := Rect2(lr.position + Vector2(10 + (n % cols) * cw, 10 + (n / cols) * ch), Vector2(cw, ch))
			var icon := minf(ch * 0.6, cw * 0.72)
			var done := bool(q["found"])
			ClutterArt.draw_item(self, int(q["kind"]), cell.position + Vector2(cw / 2.0, icon / 2.0 + 6), 0.0, icon, 0.35 if done else 1.0)
			var nm := str(names[int(q["kind"])]) if int(q["kind"]) < names.size() else "?"
			# Chữ tự thu nhỏ cho vừa ô (tên dài như Đồng hồ quýt).
			var fs := 28 if rows == 2 else 32
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			while tw > cw - 10 and fs > 18:
				fs -= 1
				tw = font.get_string_size(nm, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			var base := cell.position + Vector2(maxf((cw - tw) / 2.0, 2.0), ch - 10)
			draw_string(font, base, nm, HORIZONTAL_ALIGNMENT_LEFT, cw - 4, fs, UI.TEXT if not done else Color(UI.TEXT, 0.4))
			if done:
				draw_line(cell.position + Vector2(cw * 0.15, icon / 2.0 + 6), cell.position + Vector2(cw * 0.85, icon / 2.0 + 6), UI.GREEN, 6.0)

	func _gui_input(event: InputEvent) -> void:
		# Chỉ nghe chuột (chạm trên điện thoại được Godot đổi thành chuột), như các trò khác.
		if game == null:
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				var tr := table_rect()
				if tr.has_point(mb.position):
					game.tap(mb.position - tr.position)
