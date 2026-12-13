class_name BeadBoard
extends RefCounted
## Luật trò ĐÍNH HẠT CƯỜM (không phụ thuộc giao diện): miếng vải w×h ô, mỗi màu có hai hạt cườm ở hai ô.
## Kéo sợi chỉ nối hai hạt cùng màu đi qua các ô cạnh nhau. Các sợi không cắt nhau, xong khi mọi cặp
## đã nối và sợi chỉ phủ kín cả miếng vải.
## Màn tạo từ một đường đi qua hết mọi ô (xáo bằng phép "backbite"), cắt thành từng đoạn: mỗi đoạn là một
## màu, hai đầu đoạn là hai hạt. Nên màn nào cũng có lời giải. Người chơi tìm cách khác mà vẫn kín vải thì cũng tính.
## Cùng seed ra cùng màn.

var w := 0
var h := 0
## Mỗi màu: [ô hạt đầu, ô hạt cuối] (Vector2i).
var ends: Array = []
## Lời giải: mỗi màu một dãy ô từ hạt đầu tới hạt cuối.
var solution: Array = []
## Sợi chỉ người chơi đang kéo: màu -> dãy ô, bắt đầu từ một hạt.
var paths: Dictionary = {}


## colors: số màu (số cặp hạt). min_len: số ô ít nhất của một sợi (tính cả hai hạt).
static func generate(width: int, height: int, colors: int, seed_value: int, min_len: int = 3) -> BeadBoard:
	var b := BeadBoard.new()
	b.w = width
	b.h = height
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var n := width * height
	colors = clampi(colors, 1, maxi(n / min_len, 1))
	var path := _random_hamiltonian(width, height, rng)
	# Chia n ô thành colors đoạn, mỗi đoạn ít nhất min_len ô, độ dài ngẫu nhiên.
	var lens: Array = []
	for i in colors:
		lens.append(min_len)
	for i in n - colors * min_len:
		var k := rng.randi_range(0, colors - 1)
		lens[k] = int(lens[k]) + 1
	var at := 0
	for i in colors:
		var seg: Array = path.slice(at, at + int(lens[i]))
		at += int(lens[i])
		b.solution.append(seg)
		b.ends.append([seg[0], seg[seg.size() - 1]])
	return b


## Đường đi qua mọi ô đúng một lần: bắt đầu bằng đường rắn bò, rồi xáo nhiều lần bằng phép backbite.
static func _random_hamiltonian(width: int, height: int, rng: RandomNumberGenerator) -> Array:
	var path: Array = []
	for y in height:
		for x in width:
			path.append(Vector2i(x if y % 2 == 0 else width - 1 - x, y))
	var n := path.size()
	if n < 3:
		return path
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for step in n * 40:
		# Đảo chiều ngẫu nhiên để lắc cả hai đầu.
		if rng.randf() < 0.5:
			path.reverse()
		var head: Vector2i = path[n - 1]
		var d: Vector2i = dirs[rng.randi_range(0, 3)]
		var nb := head + d
		if nb.x < 0 or nb.y < 0 or nb.x >= width or nb.y >= height:
			continue
		var i := path.find(nb)
		if i == n - 2:
			continue
		# Nối đầu với ô hàng xóm nb (vị trí i), rồi đảo đoạn sau nb để đầu mới là path[i + 1].
		var tail: Array = path.slice(i + 1)
		tail.reverse()
		path = path.slice(0, i + 1) + tail
	return path


func colors() -> int:
	return ends.size()


func in_board(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


## Màu của hạt ở ô c, -1 nếu không có hạt.
func bead_at(c: Vector2i) -> int:
	for k in ends.size():
		if ends[k][0] == c or ends[k][1] == c:
			return k
	return -1


## Màu của sợi chỉ đi qua ô c, -1 nếu ô trống.
func path_at(c: Vector2i) -> int:
	for k: int in paths:
		if (paths[k] as Array).has(c):
			return k
	return -1


func is_joined(k: int) -> bool:
	if not paths.has(k):
		return false
	var p: Array = paths[k]
	if p.size() < 2:
		return false
	var a: Vector2i = ends[k][0]
	var b: Vector2i = ends[k][1]
	return (p[0] == a and p[p.size() - 1] == b) or (p[0] == b and p[p.size() - 1] == a)


func connected_count() -> int:
	var n := 0
	for k in colors():
		if is_joined(k):
			n += 1
	return n


func filled() -> int:
	var n := 0
	for k: int in paths:
		n += (paths[k] as Array).size()
	# Hạt chưa có sợi chỉ vẫn chiếm ô của nó.
	for k in colors():
		for e: Vector2i in ends[k]:
			if path_at(e) < 0:
				n += 1
	return n


func is_done() -> bool:
	return connected_count() == colors() and filled() == w * h


## Bắt đầu kéo ở ô c. Trả màu đang kéo, -1 nếu ô không bắt đầu được.
## Chạm vào hạt: kéo sợi mới từ hạt đó. Chạm vào giữa sợi: cắt sợi tới ô đó rồi kéo tiếp.
func start(c: Vector2i) -> int:
	if not in_board(c):
		return -1
	var k := bead_at(c)
	if k >= 0:
		paths[k] = [c]
		return k
	k = path_at(c)
	if k >= 0:
		var p: Array = paths[k]
		paths[k] = p.slice(0, p.find(c) + 1)
		return k
	return -1


## Kéo sợi màu k sang ô c (phải cạnh đầu sợi). Trả true nếu sợi thay đổi.
## Lùi về ô cũ của sợi thì cắt bớt. Đi đè sợi màu khác thì sợi kia bị cắt tại đó. Không đi qua hạt màu khác.
func extend(k: int, c: Vector2i) -> bool:
	if not paths.has(k) or not in_board(c):
		return false
	var p: Array = paths[k]
	var head: Vector2i = p[p.size() - 1]
	if absi(head.x - c.x) + absi(head.y - c.y) != 1:
		return false
	var i := p.find(c)
	if i >= 0:
		paths[k] = p.slice(0, i + 1)
		return true
	if is_joined(k):
		return false
	var bk := bead_at(c)
	if bk >= 0 and bk != k:
		return false
	if bk == k and c == p[0]:
		return false
	var other := path_at(c)
	if other >= 0 and other != k:
		var q: Array = paths[other]
		paths[other] = q.slice(0, q.find(c))
		if (paths[other] as Array).is_empty():
			paths.erase(other)
	p.append(c)
	paths[k] = p
	return true


## Gợi ý: đặt sẵn sợi màu k theo lời giải (cắt các sợi khác đang chiếm chỗ). Trả false nếu đã nối rồi.
func reveal(k: int) -> bool:
	if k < 0 or k >= colors():
		return false
	var sol: Array = solution[k]
	for c: Vector2i in sol:
		var other := path_at(c)
		if other >= 0 and other != k:
			var q: Array = paths[other]
			paths[other] = q.slice(0, q.find(c))
			if (paths[other] as Array).is_empty():
				paths.erase(other)
	paths[k] = sol.duplicate()
	return true


## Màu đầu tiên chưa đúng lời giải (để gợi ý), -1 nếu mọi sợi đã nối.
func hint_color() -> int:
	for k in colors():
		if not is_joined(k):
			return k
	# Nối hết mà chưa kín vải: gợi ý sợi đầu tiên đi khác lời giải.
	for k in colors():
		var p: Array = paths.get(k, [])
		if p != solution[k] and p != _reversed(solution[k]):
			return k
	return -1


static func _reversed(a: Array) -> Array:
	var r := a.duplicate()
	r.reverse()
	return r


func clear() -> void:
	paths.clear()
