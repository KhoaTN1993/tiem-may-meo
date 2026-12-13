class_name RibbonBoard
extends RefCounted
## Luật trò GÓI QUÀ, không phụ thuộc giao diện.
## Nắp hộp quà chia ô, mỗi ô có một khúc ruy băng (thẳng, cong, chữ T, chữ thập hay một đầu). Chạm ô thì
## khúc ruy băng xoay 90 độ theo chiều kim đồng hồ. Xong khi mọi khúc nối khít với nhau, không còn đầu hở,
## và cả dải ruy băng liền một mạch về chiếc nơ ở giữa nắp.
## Hướng ghi bằng bit: lên 1, phải 2, xuống 4, trái 8. Màn tạo từ một cây khung ngẫu nhiên nên luôn có lời giải.

const UP := 1
const RIGHT := 2
const DOWN := 4
const LEFT := 8
const DIRS := [UP, RIGHT, DOWN, LEFT]
const STEP := {1: Vector2i(0, -1), 2: Vector2i(1, 0), 4: Vector2i(0, 1), 8: Vector2i(-1, 0)}

var w := 0
var h := 0
var bow := Vector2i.ZERO        ## ô có chiếc nơ (giữa nắp)
var solution: Array = []        ## mặt nạ hướng của từng ô ở lời giải, chỉ số y * w + x
var turns: Array = []           ## số lần đã xoay 90 độ so với lời giải (0..3)


## Tạo nắp w×h từ seed. Cây khung ngẫu nhiên kiểu Prim cho nhiều nhánh rẽ, rồi xoay ngẫu nhiên từng ô.
static func generate(width: int, height: int, seed_value: int) -> RibbonBoard:
	var b := RibbonBoard.new()
	b.w = maxi(width, 2)
	b.h = maxi(height, 2)
	b.bow = Vector2i(b.w / 2, b.h / 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	b.solution = []
	b.solution.resize(b.w * b.h)
	b.solution.fill(0)
	var inside := {b.bow: true}
	var frontier: Array = []   ## [ô trong cây, hướng ra ngoài]
	b._push_frontier(b.bow, inside, frontier)
	while not frontier.is_empty():
		var i := rng.randi_range(0, frontier.size() - 1)
		var e: Array = frontier[i]
		frontier.remove_at(i)
		var from: Vector2i = e[0]
		var d: int = e[1]
		var to: Vector2i = from + STEP[d]
		if inside.has(to):
			continue
		# Không cho ô nào thành chữ thập quá sớm: chữ thập giữ được, nhưng hiếm hơn cho đẹp mắt.
		if _bits(b.mask_solution(from)) >= 3 and rng.randf() < 0.6 and frontier.size() > 1:
			frontier.append(e)
			continue
		b.solution[b.idx(from)] = int(b.solution[b.idx(from)]) | d
		b.solution[b.idx(to)] = int(b.solution[b.idx(to)]) | opposite(d)
		inside[to] = true
		b._push_frontier(to, inside, frontier)
	b.turns = []
	b.turns.resize(b.w * b.h)
	for guard in 50:
		for i in b.turns.size():
			b.turns[i] = rng.randi_range(0, 3)
		if b.wrong_count() * 2 >= b.w * b.h:
			break
	return b


func _push_frontier(c: Vector2i, inside: Dictionary, frontier: Array) -> void:
	for d: int in DIRS:
		var n: Vector2i = c + STEP[d]
		if in_board(n) and not inside.has(n):
			frontier.append([c, d])


static func opposite(d: int) -> int:
	return {1: 4, 2: 8, 4: 1, 8: 2}[d]


static func rotate_mask(m: int, times: int) -> int:
	var r := m
	for i in posmod(times, 4):
		r = ((r << 1) | (r >> 3)) & 15
	return r


static func _bits(m: int) -> int:
	var n := 0
	for d: int in DIRS:
		if m & d:
			n += 1
	return n


func idx(c: Vector2i) -> int:
	return c.y * w + c.x


func in_board(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func cells() -> int:
	return w * h


func mask_solution(c: Vector2i) -> int:
	return int(solution[idx(c)])


## Mặt nạ hướng hiện tại của ô c.
func mask(c: Vector2i) -> int:
	return rotate_mask(int(solution[idx(c)]), int(turns[idx(c)]))


## Ô c đang chĩa ra hướng d và ô bên cạnh chĩa ngược lại.
func linked(c: Vector2i, d: int) -> bool:
	var n: Vector2i = c + STEP[d]
	return (mask(c) & d) != 0 and in_board(n) and (mask(n) & opposite(d)) != 0


## Xoay ô c 90 độ theo chiều kim đồng hồ. Trả false nếu c ở ngoài nắp.
func rotate(c: Vector2i) -> bool:
	if not in_board(c):
		return false
	turns[idx(c)] = (int(turns[idx(c)]) + 1) % 4
	return true


## Các ô đang nối liền về chiếc nơ (theo các khúc khít nhau).
func lit() -> Dictionary:
	var seen := {bow: true}
	var stack: Array = [bow]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d: int in DIRS:
			if linked(c, d):
				var n: Vector2i = c + STEP[d]
				if not seen.has(n):
					seen[n] = true
					stack.append(n)
	return seen


## Số đầu ruy băng còn hở (chĩa ra mép nắp hay vào ô không chĩa lại).
func loose_ends() -> int:
	var n := 0
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			for d: int in DIRS:
				if (mask(c) & d) != 0 and not linked(c, d):
					n += 1
	return n


func is_done() -> bool:
	return loose_ends() == 0 and lit().size() == cells()


## Số ô đang khác hướng lời giải (ô thẳng xoay 180 độ vẫn tính là đúng).
func wrong_count() -> int:
	var n := 0
	for i in solution.size():
		if rotate_mask(int(solution[i]), int(turns[i])) != int(solution[i]):
			n += 1
	return n


## Ô nên gợi ý: ô sai hướng gần chiếc nơ nhất. Không còn ô sai thì trả (-1, -1).
func hint_cell() -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := 1 << 30
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			if mask(c) == mask_solution(c):
				continue
			var dist := absi(c.x - bow.x) + absi(c.y - bow.y)
			if dist < best_d:
				best = c
				best_d = dist
	return best


## Đặt ô c về đúng hướng lời giải. Trả false nếu ô đã đúng sẵn.
func fix(c: Vector2i) -> bool:
	if not in_board(c) or mask(c) == mask_solution(c):
		return false
	turns[idx(c)] = 0
	return true


## Số lần chạm ít nhất để ô c về đúng hướng (0..3).
func taps_needed(c: Vector2i) -> int:
	for t in 4:
		if rotate_mask(mask(c), t) == mask_solution(c):
			return t
	return 0
