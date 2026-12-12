class_name Puzzle
extends RefCounted
## Trạng thái một màn xếp chỉ. Mỗi trục (tube) là một mảng màu, phần tử cuối là cuộn trên cùng.
## Luật: chạm trục A rồi trục B, mọi cuộn cùng màu liền nhau trên đỉnh A chuyển sang B
## nếu B trống hoặc đỉnh B cùng màu, tới khi B đầy.

const CAPACITY := 4

var capacity: int = CAPACITY
var tubes: Array = []   ## Array of Array[int], từ dưới lên
var hidden: Array = []  ## Array of Array[bool], cùng hình dạng với tubes


static func from_tubes(t: Array, cap: int = CAPACITY) -> Puzzle:
	var p := Puzzle.new()
	p.capacity = cap
	for tube in t:
		p.tubes.append((tube as Array).duplicate())
		var h: Array = []
		h.resize((tube as Array).size())
		h.fill(false)
		p.hidden.append(h)
	return p


func clone() -> Puzzle:
	var p := Puzzle.new()
	p.capacity = capacity
	p.tubes = tubes.duplicate(true)
	p.hidden = hidden.duplicate(true)
	return p


func tube_count() -> int:
	return tubes.size()


func color_count() -> int:
	var seen := {}
	for t in tubes:
		for c in t:
			seen[c] = true
	return seen.size()


func top_color(i: int) -> int:
	var t: Array = tubes[i]
	return -1 if t.is_empty() else int(t[t.size() - 1])


## Số cuộn cùng màu liền nhau trên đỉnh trục i.
func top_run(i: int) -> int:
	var t: Array = tubes[i]
	if t.is_empty():
		return 0
	var c: int = t[t.size() - 1]
	var n := 0
	for k in range(t.size() - 1, -1, -1):
		if int(t[k]) == c:
			n += 1
		else:
			break
	return n


func is_full(i: int) -> bool:
	return (tubes[i] as Array).size() >= capacity


func is_tube_done(i: int) -> bool:
	var t: Array = tubes[i]
	return t.size() == capacity and top_run(i) == capacity


func is_uniform(i: int) -> bool:
	var t: Array = tubes[i]
	return not t.is_empty() and top_run(i) == t.size()


func can_move(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= tubes.size() or b >= tubes.size():
		return false
	if (tubes[a] as Array).is_empty() or is_full(b):
		return false
	if is_tube_done(a):
		return false
	var tb := top_color(b)
	return tb == -1 or tb == top_color(a)


## Số cuộn sẽ chuyển nếu đi nước a -> b (0 nếu không hợp lệ).
func move_amount(a: int, b: int) -> int:
	if not can_move(a, b):
		return 0
	return mini(top_run(a), capacity - (tubes[b] as Array).size())


## Thực hiện nước đi, trả về số cuộn đã chuyển.
func move(a: int, b: int) -> int:
	var n := move_amount(a, b)
	if n == 0:
		return 0
	var ta: Array = tubes[a]
	var tb: Array = tubes[b]
	var ha: Array = hidden[a]
	var hb: Array = hidden[b]
	for _k in n:
		tb.append(ta.pop_back())
		ha.pop_back()
		hb.append(false)  # cuộn vừa chuyển luôn lộ màu
	if not ha.is_empty():
		ha[ha.size() - 1] = false  # lộ cuộn mới trên đỉnh
	return n


func is_solved() -> bool:
	for i in tubes.size():
		var t: Array = tubes[i]
		if t.is_empty():
			continue
		if not is_tube_done(i):
			return false
	return true


func add_tube() -> void:
	tubes.append([])
	hidden.append([])


## Còn nước đi có ích không (bỏ qua nước dời cả trục một màu sang trục trống).
func has_useful_move() -> bool:
	for a in tubes.size():
		for b in tubes.size():
			if not can_move(a, b):
				continue
			if (tubes[b] as Array).is_empty() and is_uniform(a):
				continue
			return true
	return false


## Che mọi cuộn trừ cuộn trên cùng (màn bí ẩn).
func hide_below_top() -> void:
	for i in tubes.size():
		var h: Array = hidden[i]
		for k in h.size():
			h[k] = k < h.size() - 1


func is_hidden(i: int, k: int) -> bool:
	return bool((hidden[i] as Array)[k])


## Khoá chuẩn hoá để bộ giải nhận ra trạng thái trùng (thứ tự trục không quan trọng).
func key() -> String:
	var parts: PackedStringArray = []
	for t in tubes:
		var s := ""
		for c in t:
			s += char(65 + int(c))
		parts.append(s)
	parts.sort()
	return "|".join(parts)
