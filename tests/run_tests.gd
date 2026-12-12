extends SceneTree
## Kiểm tra lõi trò Kệ chỉ (ke_chi/core), chạy không màn hình:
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
