extends SceneTree
## Kiểm tra lõi trò Kệ chỉ (ke_chi/core) và trò Ghép mảnh vải (scripts/corner/quilt.gd), chạy không màn hình:
## godot --headless --path . -s res://tests/run_tests.gd

var failures := 0
var checks := 0


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	_test_rules()
	_test_hidden()
	_test_solver()
	_test_generator()
	_test_progress()
	_test_quilt()
	_test_button_board()
	_test_clutter()
	_test_bead_board()
	_test_ribbon_board()
	print("--- %d checks, %d failures, %d ms ---" % [checks, failures, Time.get_ticks_msec() - t0])
	quit(1 if failures > 0 else 0)


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)
		print("FAIL: ", msg)


func _test_rules() -> void:
	var p := Puzzle.from_tubes([[0, 1, 1], [1], [], [0, 0, 0]])
	check(p.top_run(0) == 2, "top_run đếm khối cùng màu")
	check(p.can_move(0, 1), "được đặt lên cùng màu")
	check(not p.can_move(1, 3), "không đặt lên khác màu")
	check(p.can_move(0, 2), "được đặt vào trục trống")
	check(p.move_amount(0, 1) == 2, "chuyển tối đa 2 vì trục đích còn 3 chỗ")
	check(p.move(0, 1) == 2, "move trả số cuộn")
	check(p.tubes[1] == [1, 1, 1], "trục đích đúng")
	check(p.move(0, 3) == 1 and p.is_tube_done(3), "trục đầy một màu là xong")
	check(not p.can_move(3, 2), "không bốc từ trục đã xong")
	check(p.move(1, 2) == 3, "chuyển hết sang trục trống")
	check(not p.is_solved(), "chưa xong vì trục 2 mới 3 cuộn")
	var q := Puzzle.from_tubes([[2, 2, 2, 2], [], [3, 3, 3, 3]])
	check(q.is_solved(), "nhận ra màn đã xong")
	var full := Puzzle.from_tubes([[0], [0, 0, 0, 0]])
	check(not full.can_move(0, 1), "không đặt vào trục đầy")
	var c := p.clone()
	c.move(2, 0)
	check(p.tubes[0].is_empty(), "clone không làm đổi bản gốc")
	check(Puzzle.from_tubes([[0, 1], [1, 0]]).key() == Puzzle.from_tubes([[1, 0], [0, 1]]).key(), "khoá không phụ thuộc thứ tự trục")


func _test_hidden() -> void:
	var p := Puzzle.from_tubes([[0, 1, 2, 3], [3], [], []])
	p.hide_below_top()
	check(p.is_hidden(0, 0) and p.is_hidden(0, 2) and not p.is_hidden(0, 3), "che dưới đỉnh")
	p.move(0, 1)
	check(not p.is_hidden(0, 2), "lộ cuộn mới trên đỉnh")
	check(not p.is_hidden(1, 1), "cuộn vừa chuyển lộ màu")


func _test_solver() -> void:
	var p := Puzzle.from_tubes([[0, 1, 0, 1], [1, 0, 1, 0], [], []])
	var sol: Variant = Solver.solve(p)
	check(sol != null, "giải được màn 2 màu")
	if sol != null:
		var w := p.clone()
		for mv in sol:
			check(w.move(mv[0], mv[1]) > 0, "nước đi trong lời giải hợp lệ")
		check(w.is_solved(), "áp lời giải thì xong màn")
	var stuck := Puzzle.from_tubes([[0, 1, 0, 1], [1, 0, 1, 0]])
	check(Solver.solve(stuck) == null, "báo không giải được khi kẹt")


func _test_generator() -> void:
	var worst := 0
	var a := LevelGen.generate(7)
	var b := LevelGen.generate(7)
	check(a.key() == b.key(), "cùng số màn ra cùng màn")
	var levels: Array = range(1, 121)
	for extra in [150, 200, 250, 300, 400, 500, 750, 1000]:
		levels.append(extra)
	for lv in levels:
		var s := Time.get_ticks_msec()
		var p := LevelGen.generate(lv)
		var ms := Time.get_ticks_msec() - s
		worst = maxi(worst, ms)
		var prm := LevelGen.params(lv)
		check(p != null, "tạo được màn %d" % lv)
		check(p.color_count() == prm["colors"], "màn %d đúng số màu" % lv)
		check(p.tube_count() == prm["colors"] + prm["empties"], "màn %d đúng số trục" % lv)
		check(not p.is_solved(), "màn %d chưa xong sẵn" % lv)
		var sol: Variant = Solver.solve(p, 200000)
		check(sol != null, "màn %d giải được" % lv)
		if sol != null:
			var w := p.clone()
			for mv in sol:
				w.move(mv[0], mv[1])
			check(w.is_solved(), "lời giải màn %d đúng" % lv)
	print("tạo màn chậm nhất: %d ms" % worst)


func _test_progress() -> void:
	var tet27 := Progress.day_of(2027, 2, 6)
	check(Progress.tet_year(tet27) == 2027 and Progress.tet_first_day(tet27) == tet27, "Mùng 1 Tết 2027 là 6/2")
	check(Progress.in_tet(Progress.day_of(2027, 1, 23)) and Progress.in_tet(Progress.day_of(2027, 2, 21)), "sự kiện Tết 2027 từ 23/01 đến 21/02")
	check(not Progress.in_tet(Progress.day_of(2027, 1, 22)) and not Progress.in_tet(Progress.day_of(2027, 2, 22)), "ngoài khoảng đó không phải Tết")
	check(not Progress.in_tet(Progress.day_of(2026, 12, 12)), "hôm nay chưa phải Tết")
	check(Progress.in_tet(Progress.day_of(2028, 1, 26)) and Progress.tet_year(Progress.day_of(2028, 1, 20)) == 2028, "Tết 2028 cũng có")
	check(Progress.lixi_amount(tet27) == 888, "Mùng 1 lì xì 888 xu")
	var other := Progress.lixi_amount(tet27 + 1)
	check(other in Progress.LIXI, "ngày khác lì xì theo vòng")
	check(Progress.tet_bonus(20) == 10, "thưởng Tết thêm 50%")
	check(Progress.outfits_done(1) == 0 and Progress.outfits_done(6) == 1 and Progress.outfits_done(41) == 8, "đếm bộ đồ đã may")
	check(Progress.levels_to_next_outfit(1) == 5 and Progress.levels_to_next_outfit(5) == 1 and Progress.levels_to_next_outfit(6) == 5, "còn mấy màn xong bộ tiếp")
	var c := Progress.outfit_counts(46, 8)
	check(c[0] == 2 and c[1] == 1 and c[7] == 1, "đếm từng kiểu đồ (màn 46: 9 bộ, kiểu 0 may 2 lần)")
	check(Progress.next_streak(-1, 0, 100) == 1, "lần đầu nhận quà là ngày 1")
	check(Progress.next_streak(99, 3, 100) == 4, "nhận liền ngày thì tăng chuỗi")
	check(Progress.next_streak(97, 5, 100) == 1, "bỏ ngày thì về ngày 1")
	check(Progress.next_streak(99, 7, 100) == 1, "qua ngày 7 thì quay lại ngày 1")
	check(not Progress.daily_available(100, 100) and Progress.daily_available(99, 100), "mỗi ngày nhận một lần")
	check(Progress.daily_reward(1) == 20 and Progress.daily_reward(7) == 150, "quà ngày 1 và ngày 7")


func _connected(cells: Array) -> bool:
	var seen: Array = [cells[0]]
	var i := 0
	while i < seen.size():
		var c: Vector2i = seen[i]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if cells.has(c + d) and not seen.has(c + d):
				seen.append(c + d)
		i += 1
	return seen.size() == cells.size()


func _test_quilt() -> void:
	var r := Quilt.rotated([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)])
	check(r == Quilt.normalize([Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2)]), "xoay chữ L 90 độ")
	check(Quilt.rotated(Quilt.rotated(Quilt.rotated(Quilt.rotated(r)))) == r, "xoay 4 lần về như cũ")
	var sizes := [[3, 3], [4, 3], [4, 4], [5, 4], [5, 5], [6, 5], [6, 6]]
	for k in 40:
		var wh: Array = sizes[k % sizes.size()]
		var big := mini(5, maxi(3, ceili(int(wh[0]) * int(wh[1]) / 8.0)) + k % 2)
		var q := Quilt.generate(wh[0], wh[1], 1000 + k, 2, big, 10, k % 2 == 1)
		var total := 0
		var ok_shape := true
		for i in q.pieces.size():
			var cells: Array = q.pieces[i]["answer"]
			total += cells.size()
			if cells.size() < 2 or not _connected(cells):
				ok_shape = false
		check(total == q.w * q.h, "mảnh phủ đúng %dx%d ô (seed %d)" % [q.w, q.h, k])
		check(ok_shape, "mỗi mảnh liền nhau, từ 2 ô (seed %d)" % k)
		check(q.pieces.size() <= 10, "không quá 10 mảnh (seed %d)" % k)
		check(q.solve(), "khung %dx%d ghép kín được (seed %d)" % [q.w, q.h, k])
	var a := Quilt.generate(5, 5, 77, 2, 4, 10, true)
	var b := Quilt.generate(5, 5, 77, 2, 4, 10, true)
	check(str(a.pieces) == str(b.pieces), "cùng seed ra cùng màn")
	var q2 := Quilt.generate(3, 2, 5, 2, 3, 10, false)
	var s0: Array = q2.pieces[0]["shape"]
	check(q2.can_place(0, Vector2i(0, 0)) or q2.can_place(0, Vector2i(1, 0)) or q2.can_place(0, Vector2i(0, 1)), "đặt được mảnh vào khung trống")
	check(not q2.can_place(0, Vector2i(5, 5)), "không đặt ra ngoài khung")
	var spot := Vector2i(0, 0)
	q2.place(0, spot)
	check(q2.is_placed(0) and q2.filled() == s0.size(), "đặt mảnh tô đúng số ô")
	check(not q2.rotate_piece(0), "mảnh đã đặt không xoay")
	if q2.pieces.size() > 1:
		check(not q2.can_place(1, spot), "không đè lên mảnh khác")
	q2.remove(0)
	check(q2.filled() == 0 and not q2.is_placed(0), "nhấc mảnh ra trả ô trống")
	check(not q2.is_done(), "khung trống chưa xong")


## Luật Ghép cúc áo: bàn mới không có hàng sẵn, chỉ đổi được khi tạo hàng, cúc rơi và thả mới đủ ô.
func _test_button_board() -> void:
	for k in 30:
		var b := ButtonBoard.create(7, 8, 6, 500 + k)
		check((b.find_matches()["cells"] as Array).is_empty(), "bàn cúc mới không có hàng 3 sẵn (seed %d)" % k)
		check(b.has_move(), "bàn cúc mới còn nước đổi (seed %d)" % k)
	var a := ButtonBoard.create(7, 8, 6, 77)
	var same := ButtonBoard.create(7, 8, 6, 77)
	check(a.cells == same.cells, "cùng seed ra cùng bàn cúc")
	# Bàn dựng tay 4x4: hàng dưới 0 0 1 5. Đổi (2,3) với (3,3) không ăn, đổi (2,2) với (2,3) thành 0 0 0 5 mới ăn.
	var b := ButtonBoard.new()
	b.w = 4
	b.h = 4
	b.kinds = 6
	b.rng.seed = 3
	b.cells = PackedInt32Array([2, 3, 4, 5, 3, 4, 5, 2, 4, 5, 0, 3, 0, 0, 1, 5])
	check(not b.can_swap(Vector2i(0, 0), Vector2i(2, 0)), "không đổi được hai cúc không cạnh nhau")
	check(not b.can_swap(Vector2i(2, 3), Vector2i(3, 3)), "đổi mà không tạo hàng thì không được")
	var before := b.cells.duplicate()
	check(b.swap(Vector2i(2, 3), Vector2i(3, 3)).is_empty() and b.cells == before, "đổi hỏng thì bàn giữ nguyên")
	var steps := b.swap(Vector2i(2, 2), Vector2i(2, 3))
	check(steps.size() >= 1 and int((steps[0]["counts"] as Dictionary).get(0, 0)) == 3, "đổi tạo hàng 3: ba cúc loại 0 rơi vào hộp")
	var full := true
	for v in b.cells:
		if v < 0 or v >= 6:
			full = false
	check(full and (b.find_matches()["cells"] as Array).is_empty(), "sau dây chuyền: bàn kín cúc, không còn hàng chờ xoá")
	check(b.has_move(), "sau một nước vẫn còn nước đổi (hết thì tự xáo)")
	# Hàng 4 cúc quét sạch cả hàng ngang.
	var c := ButtonBoard.new()
	c.w = 5
	c.h = 3
	c.kinds = 6
	c.rng.seed = 9
	c.cells = PackedInt32Array([2, 3, 1, 4, 5, 4, 5, 1, 3, 2, 1, 1, 5, 1, 1])
	var line_steps := c.swap(Vector2i(2, 1), Vector2i(2, 2))
	check(not line_steps.is_empty() and (line_steps[0]["cleared"] as Array).size() == 5 and (line_steps[0]["lines"] as Array).size() == 1, "hàng 4 cúc quét sạch cả hàng ngang 5 ô")


func _test_clutter() -> void:
	var area := Vector2(960, 1000)
	for k in 30:
		var targets := 5 + k % 6
		var decoys := 14 + (k % 7) * 4
		var px := 130.0 * (1.0 - 0.05 * (k % 7))
		var c := Clutter.generate(area, 18, targets, decoys, px, 900 + k)
		var t := c.targets()
		check(t.size() == targets, "bàn bừa có đủ %d món cần tìm (seed %d)" % [targets, k])
		var kinds := {}
		for i: int in t:
			kinds[int(c.pieces[i]["kind"])] = true
		check(kinds.size() == targets, "món cần tìm không trùng loại (seed %d)" % k)
		var ok := true
		for q: Dictionary in c.pieces:
			var p: Vector2 = q["pos"]
			if p.x < 0 or p.y < 0 or p.x > area.x or p.y > area.y:
				ok = false
			if not bool(q["target"]) and kinds.has(int(q["kind"])):
				ok = false
		check(ok, "đồ nằm trong bàn, đồ bày lẫn khác loại món cần tìm (seed %d)" % k)
		var reach := true
		for i: int in t:
			if c.target_at(c.pieces[i]["pos"]) != i:
				reach = false
		check(reach, "chạm đúng tâm món nào cũng trúng món đó (seed %d)" % k)
		check(c.order.size() == c.pieces.size(), "thứ tự vẽ đủ mọi món (seed %d)" % k)
	var a := Clutter.generate(area, 18, 6, 20, 120.0, 5)
	var b := Clutter.generate(area, 18, 6, 20, 120.0, 5)
	check(a.pieces == b.pieces and a.order == b.order, "cùng seed ra cùng bàn bừa")
	var t0: int = a.targets()[0]
	check(a.target_at(Vector2(a.pieces[t0]["pos"]) + Vector2(200, 200)) != t0, "chạm xa món thì không trúng món đó")
	check(a.find(t0) and not a.find(t0), "tìm một món chỉ tính một lần")
	check(a.left() == 5 and not a.is_done(), "còn 5 món")
	for i: int in a.targets():
		a.find(i)
	check(a.is_done(), "tìm hết thì xong bàn")


func _test_ribbon_board() -> void:
	for spec: Array in [[4, 4], [5, 6], [7, 7], [8, 8]]:
		for k in 15:
			var b := RibbonBoard.generate(spec[0], spec[1], 500 + k)
			# Lời giải: mọi khúc nối khít, không chĩa ra mép, liền một dải (cây khung nên số cạnh = số ô − 1).
			var ok := true
			var links := 0
			for y in b.h:
				for x in b.w:
					var c := Vector2i(x, y)
					var m := b.mask_solution(c)
					if m == 0:
						ok = false
					for d: int in RibbonBoard.DIRS:
						if m & d:
							var n: Vector2i = c + RibbonBoard.STEP[d]
							if not b.in_board(n) or (b.mask_solution(n) & RibbonBoard.opposite(d)) == 0:
								ok = false
							links += 1
			check(ok and links / 2 == b.cells() - 1, "nắp %dx%d: lời giải nối khít thành một dải (seed %d)" % [spec[0], spec[1], k])
			check(not b.is_done() and b.wrong_count() * 2 >= b.cells(), "nắp %dx%d: lúc đầu xoay lộn ít nhất nửa số ô (seed %d)" % [spec[0], spec[1], k])
			# Chạm đủ số lần cần ở từng ô thì xong.
			for y in b.h:
				for x in b.w:
					var c := Vector2i(x, y)
					for t in b.taps_needed(c):
						b.rotate(c)
			check(b.is_done() and b.wrong_count() == 0 and b.loose_ends() == 0, "nắp %dx%d: xoay đúng từng ô thì xong (seed %d)" % [spec[0], spec[1], k])
	var a := RibbonBoard.generate(6, 6, 42)
	var a2 := RibbonBoard.generate(6, 6, 42)
	check(a.solution == a2.solution and a.turns == a2.turns, "cùng seed thì cùng nắp hộp")
	check(a.bow == Vector2i(3, 3), "nơ ở giữa nắp")
	var c0 := Vector2i(1, 2)
	var m0 := a.mask(c0)
	for i in 4:
		a.rotate(c0)
	check(a.mask(c0) == m0 and not a.rotate(Vector2i(-1, 0)), "xoay 4 lần về như cũ, ô ngoài nắp không xoay")
	check(RibbonBoard.rotate_mask(RibbonBoard.UP, 1) == RibbonBoard.RIGHT and RibbonBoard.rotate_mask(RibbonBoard.LEFT | RibbonBoard.UP, 1) == (RibbonBoard.UP | RibbonBoard.RIGHT), "xoay theo chiều kim đồng hồ")
	# Gợi ý: mỗi lần sửa một ô, gần nơ trước, tới khi xong.
	var guard := 0
	var near_first := true
	var last_d := -1
	while not a.is_done() and guard < 100:
		guard += 1
		var hc := a.hint_cell()
		var dist := absi(hc.x - a.bow.x) + absi(hc.y - a.bow.y)
		if dist < last_d:
			near_first = false
		last_d = dist
		a.fix(hc)
	check(a.is_done() and guard <= 36 and near_first, "gợi ý lần lượt sửa từ ô gần nơ ra xa tới khi gói xong")
	check(a.hint_cell() == Vector2i(-1, -1) and not a.fix(Vector2i(0, 0)), "xong rồi thì hết ô để gợi ý")
	# Một nắp làm tay 2x2: chữ U quanh nơ, một ô xoay lệch thì còn đầu hở.
	var u := RibbonBoard.new()
	u.w = 2
	u.h = 2
	u.bow = Vector2i(1, 1)
	u.solution = [RibbonBoard.RIGHT | RibbonBoard.DOWN, RibbonBoard.LEFT, RibbonBoard.UP | RibbonBoard.RIGHT, RibbonBoard.LEFT]
	u.turns = [0, 0, 0, 0]
	check(u.is_done() and u.lit().size() == 4, "nắp 2x2 đúng: liền một dải về nơ")
	u.rotate(Vector2i(1, 0))
	check(not u.is_done() and u.loose_ends() > 0 and not u.lit().has(Vector2i(1, 0)), "xoay lệch một ô: có đầu hở, ô đó không nối về nơ")


func _test_bead_board() -> void:
	for spec: Array in [[5, 5, 4], [6, 6, 6], [7, 7, 7], [8, 8, 8]]:
		for k in 15:
			var b := BeadBoard.generate(spec[0], spec[1], spec[2], 300 + k)
			check(b.colors() == spec[2], "miếng %dx%d có %d màu (seed %d)" % [spec[0], spec[1], spec[2], k])
			# Lời giải phủ kín, không trùng ô, mỗi sợi đi qua ô cạnh nhau và dài ít nhất 3.
			var seen := {}
			var ok := true
			for p: Array in b.solution:
				if p.size() < 3:
					ok = false
				for i in p.size():
					var c: Vector2i = p[i]
					if seen.has(c) or not b.in_board(c):
						ok = false
					seen[c] = true
					if i > 0:
						var d: Vector2i = c - (p[i - 1] as Vector2i)
						if absi(d.x) + absi(d.y) != 1:
							ok = false
			check(ok and seen.size() == spec[0] * spec[1], "lời giải hợp lệ và phủ kín vải (%dx%d seed %d)" % [spec[0], spec[1], k])
			# Đi theo lời giải bằng start/extend thì xong miếng.
			for ci in b.colors():
				var p: Array = b.solution[ci]
				b.start(p[0])
				for i in range(1, p.size()):
					b.extend(ci, p[i])
			check(b.is_done(), "đi theo lời giải thì xong miếng (%dx%d seed %d)" % [spec[0], spec[1], k])
	var a := BeadBoard.generate(6, 6, 5, 42)
	var a2 := BeadBoard.generate(6, 6, 5, 42)
	check(a.ends == a2.ends and a.solution == a2.solution, "cùng seed ra cùng miếng hạt cườm")
	# Luật kéo chỉ trên miếng dựng tay 3x3, hai màu: màu 0 ở hàng trên, màu 1 vòng qua 6 ô dưới.
	var b := BeadBoard.new()
	b.w = 3
	b.h = 3
	b.ends = [[Vector2i(0, 0), Vector2i(2, 0)], [Vector2i(0, 1), Vector2i(0, 2)]]
	b.solution = [[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
			[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2)]]
	check(b.start(Vector2i(1, 1)) == -1, "chạm ô trống không bắt đầu được")
	check(b.start(Vector2i(0, 0)) == 0, "chạm hạt thì kéo sợi màu đó")
	check(not b.extend(0, Vector2i(2, 0)), "không nhảy qua ô không cạnh nhau")
	check(b.extend(0, Vector2i(1, 0)) and b.extend(0, Vector2i(1, 1)), "kéo qua ô trống")
	check(not b.extend(0, Vector2i(0, 2)), "không kéo sang ô chéo")
	check(b.extend(0, Vector2i(1, 0)) and (b.paths[0] as Array).size() == 2, "lùi về ô cũ thì cắt bớt sợi")
	check(b.extend(0, Vector2i(2, 0)) and b.is_joined(0) and b.connected_count() == 1, "nối hai hạt cùng màu")
	check(not b.extend(0, Vector2i(2, 1)), "sợi đã nối thì không kéo dài thêm")
	check(b.start(Vector2i(0, 2)) == 1 and b.extend(1, Vector2i(1, 2)) and b.extend(1, Vector2i(1, 1)), "kéo sợi thứ hai qua ô trống")
	check(b.extend(1, Vector2i(1, 0)), "đi đè lên sợi khác được")
	check(b.path_at(Vector2i(1, 0)) == 1 and not b.is_joined(0) and (b.paths[0] as Array).size() == 1, "đi đè sợi khác thì sợi kia bị cắt")
	check(not b.extend(1, Vector2i(0, 0)), "không đi qua hạt màu khác")
	b.clear()
	check(b.hint_color() == 0 and b.reveal(0) and b.is_joined(0), "gợi ý đặt sẵn một sợi đúng")
	b.reveal(1)
	check(b.is_done(), "gợi ý hết thì xong miếng")
	b.paths[1] = [Vector2i(0, 1), Vector2i(0, 2)]
	check(b.connected_count() == 2 and not b.is_done(), "nối đủ mà chưa kín vải thì chưa xong")
	check(b.hint_color() == 1, "chưa kín vải thì gợi ý sợi đi khác lời giải")
