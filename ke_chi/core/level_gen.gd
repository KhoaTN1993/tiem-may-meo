class_name LevelGen
extends RefCounted
## Tạo màn theo số thứ tự. Cùng một số màn luôn ra cùng một màn (mọi máy, mọi nền tảng),
## và mỗi màn đều được bộ giải kiểm tra là giải được trước khi đưa cho người chơi.

const MAX_COLORS := 12
const EMPTY_TUBES := 2
## Giới hạn số trạng thái bộ giải được thử khi tạo màn. Màn khó giải quá thì bỏ, thử màn khác,
## để máy yếu và bản web vẫn tạo màn nhanh.
const GEN_BUDGET := 2000


static func params(level: int) -> Dictionary:
	var colors: int
	if level <= 2:
		colors = 3
	elif level <= 5:
		colors = 4
	else:
		colors = mini(5 + int((level - 6) / 8), MAX_COLORS)
	var mystery := level >= 20 and level % 4 == 0
	return {"colors": colors, "empties": EMPTY_TUBES, "mystery": mystery}


static func generate(level: int) -> Puzzle:
	var prm := params(level)
	var colors: int = prm["colors"]
	var rng := RandomNumberGenerator.new()
	var attempt := 0
	while true:
		rng.seed = _seed_for(level, attempt)
		var p := _deal(rng, colors, prm["empties"])
		attempt += 1
		if p == null:
			continue
		var sol: Variant = Solver.solve(p, GEN_BUDGET)
		if sol == null:
			continue
		# Màn quá dễ thì đổi (trừ mấy màn đầu để làm quen).
		if level > 3 and (sol as Array).size() < colors + 2 and attempt < 40:
			continue
		if prm["mystery"]:
			p.hide_below_top()
		return p
	return null  # không bao giờ tới đây


static func _seed_for(level: int, attempt: int) -> int:
	return int(level) * 1000003 + attempt * 7919 + 20261212


static func _deal(rng: RandomNumberGenerator, colors: int, empties: int) -> Puzzle:
	var pool: Array = []
	for c in colors:
		for _k in Puzzle.CAPACITY:
			pool.append(c)
	# Fisher-Yates bằng rng riêng để kết quả cố định theo seed.
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var tubes: Array = []
	for c in colors:
		tubes.append(pool.slice(c * Puzzle.CAPACITY, (c + 1) * Puzzle.CAPACITY))
	for _e in empties:
		tubes.append([])
	var p := Puzzle.from_tubes(tubes)
	for i in colors:
		if p.top_run(i) >= 3:
			return null  # trục gần như đã xong sẵn thì chán
	return p
