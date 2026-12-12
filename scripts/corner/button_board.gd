class_name ButtonBoard
extends RefCounted
## Luật trò GHÉP CÚC ÁO (không phụ thuộc giao diện): bàn w×h ô, mỗi ô một chiếc cúc loại 0..kinds-1.
## Đổi chỗ hai cúc cạnh nhau, chỉ được khi tạo thành hàng 3 cúc cùng loại trở lên (ngang hoặc dọc).
## Hàng bị xoá, cúc phía trên rơi xuống, cúc mới thả từ trên. Hàng từ 4 cúc thì "đường chỉ" quét sạch
## cả hàng ngang (hoặc cột dọc) của nó. Hết nước đổi thì bàn tự xáo lại. Cùng seed ra cùng diễn biến.

const EMPTY := -1

var w := 0
var h := 0
var kinds := 5
var cells := PackedInt32Array()
var rng := RandomNumberGenerator.new()


static func create(width: int, height: int, kind_count: int, seed_value: int) -> ButtonBoard:
	var b := ButtonBoard.new()
	b.w = width
	b.h = height
	b.kinds = kind_count
	b.rng.seed = seed_value
	b.cells.resize(width * height)
	b.fill_fresh()
	return b


func at(c: Vector2i) -> int:
	return cells[c.y * w + c.x]


func set_at(c: Vector2i, v: int) -> void:
	cells[c.y * w + c.x] = v


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


## Bày lại cả bàn: không có hàng 3 sẵn và còn ít nhất một nước đổi.
func fill_fresh() -> void:
	for _attempt in 100:
		for y in h:
			for x in w:
				var options: Array = range(kinds)
				if x >= 2 and at(Vector2i(x - 1, y)) == at(Vector2i(x - 2, y)):
					options.erase(at(Vector2i(x - 1, y)))
				if y >= 2 and at(Vector2i(x, y - 1)) == at(Vector2i(x, y - 2)):
					options.erase(at(Vector2i(x, y - 1)))
				set_at(Vector2i(x, y), int(options[rng.randi_range(0, options.size() - 1)]))
		if has_move():
			return


## Các ô thuộc hàng 3+ cùng loại. Trả {"cells": Array[Vector2i], "lines": Array (mỗi hàng 4+: ["row", y] hoặc ["col", x])}.
func find_matches() -> Dictionary:
	var hit := {}
	var lines: Array = []
	for y in h:
		var x := 0
		while x < w:
			var k := at(Vector2i(x, y))
			var n := 1
			while x + n < w and k != EMPTY and at(Vector2i(x + n, y)) == k:
				n += 1
			if k != EMPTY and n >= 3:
				for i in n:
					hit[Vector2i(x + i, y)] = true
				if n >= 4:
					lines.append(["row", y])
			x += n
	for x in w:
		var y := 0
		while y < h:
			var k := at(Vector2i(x, y))
			var n := 1
			while y + n < h and k != EMPTY and at(Vector2i(x, y + n)) == k:
				n += 1
			if k != EMPTY and n >= 3:
				for i in n:
					hit[Vector2i(x, y + i)] = true
				if n >= 4:
					lines.append(["col", x])
			y += n
	return {"cells": hit.keys(), "lines": lines}


func adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


## Đổi hai cúc có tạo được hàng không (không làm đổi bàn).
func can_swap(a: Vector2i, b: Vector2i) -> bool:
	if not inside(a) or not inside(b) or not adjacent(a, b):
		return false
	_swap_raw(a, b)
	var ok := not (find_matches()["cells"] as Array).is_empty()
	_swap_raw(a, b)
	return ok


func _swap_raw(a: Vector2i, b: Vector2i) -> void:
	var t := at(a)
	set_at(a, at(b))
	set_at(b, t)


func has_move() -> bool:
	return not find_move().is_empty()


## Một nước đổi được (dùng cho gợi ý): [a, b], hoặc [] nếu hết nước.
func find_move() -> Array:
	for y in h:
		for x in w:
			var a := Vector2i(x, y)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if can_swap(a, a + d):
					return [a, a + d]
	return []


## Đổi chỗ rồi xoá dây chuyền. Trả các bước để giao diện diễn lại:
## [{"cleared": Array[Vector2i], "counts": {loại: số cúc}, "cells": PackedInt32Array (bàn sau khi rơi và thả cúc mới)}].
## Đổi không tạo hàng thì trả [] và bàn giữ nguyên.
func swap(a: Vector2i, b: Vector2i) -> Array:
	if not can_swap(a, b):
		return []
	_swap_raw(a, b)
	var steps: Array = []
	for _guard in 50:
		var m := find_matches()
		var hit: Array = m["cells"]
		if hit.is_empty():
			break
		var gone := {}
		for c: Vector2i in hit:
			gone[c] = true
		for line: Array in m["lines"]:
			if str(line[0]) == "row":
				for x in w:
					gone[Vector2i(x, int(line[1]))] = true
			else:
				for y in h:
					gone[Vector2i(int(line[1]), y)] = true
		var counts := {}
		for c: Vector2i in gone.keys():
			var k := at(c)
			counts[k] = int(counts.get(k, 0)) + 1
			set_at(c, EMPTY)
		_fall_and_refill()
		steps.append({"cleared": gone.keys(), "counts": counts, "cells": cells.duplicate(), "lines": m["lines"]})
	if not has_move():
		fill_fresh()
		if not steps.is_empty():
			steps[steps.size() - 1]["cells"] = cells.duplicate()
			steps[steps.size() - 1]["shuffled"] = true
	return steps


func _fall_and_refill() -> void:
	for x in w:
		var write := h - 1
		for y in range(h - 1, -1, -1):
			var k := at(Vector2i(x, y))
			if k != EMPTY:
				set_at(Vector2i(x, write), k)
				write -= 1
		for y in range(write, -1, -1):
			set_at(Vector2i(x, y), rng.randi_range(0, kinds - 1))
