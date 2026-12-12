class_name Solver
extends RefCounted
## Bộ giải tìm kiếm theo chiều sâu có nhớ trạng thái. Dùng để kiểm tra màn tạo ra giải được,
## và để đưa ra gợi ý từ trạng thái hiện tại của người chơi.

var max_nodes := 40000
var nodes := 0
var _visited := {}
var _path: Array = []


## Trả về danh sách nước đi [[a, b], ...]; mảng rỗng nếu đã xong; null nếu không tìm thấy.
static func solve(p: Puzzle, budget: int = 40000) -> Variant:
	var s := Solver.new()
	s.max_nodes = budget
	var work := p.clone()
	if work.is_solved():
		return []
	if s._dfs(work):
		return s._path.duplicate()
	return null


func _dfs(p: Puzzle) -> bool:
	if p.is_solved():
		return true
	nodes += 1
	if nodes > max_nodes:
		return false
	var k := p.key()
	if _visited.has(k):
		return false
	_visited[k] = true
	for mv in _ordered_moves(p):
		var a: int = mv[0]
		var b: int = mv[1]
		var saved_a: Array = (p.tubes[a] as Array).duplicate()
		var saved_b: Array = (p.tubes[b] as Array).duplicate()
		var saved_ha: Array = (p.hidden[a] as Array).duplicate()
		var saved_hb: Array = (p.hidden[b] as Array).duplicate()
		p.move(a, b)
		_path.append([a, b])
		if _dfs(p):
			return true
		_path.pop_back()
		p.tubes[a] = saved_a
		p.tubes[b] = saved_b
		p.hidden[a] = saved_ha
		p.hidden[b] = saved_hb
		if nodes > max_nodes:
			return false
	return false


static func _ordered_moves(p: Puzzle) -> Array:
	var scored: Array = []
	var empty_target_used := false
	var n := p.tube_count()
	# Trục trống đầu tiên là đại diện cho mọi trục trống (đối xứng).
	var first_empty := -1
	for i in n:
		if (p.tubes[i] as Array).is_empty():
			first_empty = i
			break
	for a in n:
		if (p.tubes[a] as Array).is_empty() or p.is_tube_done(a):
			continue
		var run := p.top_run(a)
		for b in n:
			if not p.can_move(a, b):
				continue
			var tb: Array = p.tubes[b]
			var score := 0
			if tb.is_empty():
				if b != first_empty or p.is_uniform(a):
					continue
				score = 1
			else:
				var room := p.capacity - tb.size()
				score = 10
				if room >= run:
					score += 5  # chuyển trọn khối màu
				if p.is_uniform(b):
					score += 5  # gom vào trục đã một màu
				if run == (p.tubes[a] as Array).size():
					score += 3  # làm trống trục nguồn
			scored.append([score, a, b])
	scored.sort_custom(func(x, y): return x[0] > y[0])
	var out: Array = []
	for s in scored:
		out.append([s[1], s[2]])
	return out
