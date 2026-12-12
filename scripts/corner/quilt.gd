class_name Quilt
extends RefCounted
## Luật trò GHÉP MẢNH VẢI (không phụ thuộc giao diện): khung chăn w×h ô, mỗi mảnh vải là một khối ô vuông liền nhau.
## Màn được tạo bằng cách cắt chính khung chăn thành mảnh (giống Kệ chỉ: màn nào đưa ra cũng giải được),
## nên ghép kín khung là luôn làm được. Mảnh chưa đặt thì xoay được 90 độ.

var w := 0
var h := 0
## Mỗi mảnh: {"shape": Array[Vector2i] (đã chuẩn hoá, góc trên trái là 0,0), "color": int,
## "at": Vector2i (ô đặt góc trên trái, (-1,-1) = còn ở khay), "answer": Array[Vector2i] (chỗ đúng khi tạo màn)}
var pieces: Array = []
var grid := PackedInt32Array()   ## mỗi ô: -1 trống, i = mảnh thứ i


static func generate(width: int, height: int, seed_value: int, min_size: int = 2, max_size: int = 4,
		max_pieces: int = 10, rotate: bool = false, colors: int = 8) -> Quilt:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var parts: Array = []
	for _attempt in 300:
		parts = _cut(rng, width, height, min_size, max_size)
		if not parts.is_empty() and parts.size() <= max_pieces:
			break
		parts = []
	if parts.is_empty():
		parts = _strips(width, height)
	var q := Quilt.new()
	q.w = width
	q.h = height
	q.grid.resize(width * height)
	q.grid.fill(-1)
	var palette: Array = range(colors)
	_shuffle(rng, palette)
	_shuffle(rng, parts)
	for i in parts.size():
		var cells: Array = parts[i]
		var shape := normalize(cells)
		if rotate:
			for _k in rng.randi_range(0, 3):
				shape = rotated(shape)
		q.pieces.append({"shape": shape, "color": int(palette[i % palette.size()]), "at": Vector2i(-1, -1), "answer": cells})
	return q


## Cắt khung thành các khối liền nhau cỡ min..max ô. Trả [] nếu có khối nhỏ hơn min (thử lại seed khác).
static func _cut(rng: RandomNumberGenerator, width: int, height: int, min_size: int, max_size: int) -> Array:
	var owner := PackedInt32Array()
	owner.resize(width * height)
	owner.fill(-1)
	var parts: Array = []
	for y in height:
		for x in width:
			if owner[y * width + x] != -1:
				continue
			var id := parts.size()
			var region: Array = [Vector2i(x, y)]
			owner[y * width + x] = id
			var target := rng.randi_range(min_size, max_size)
			while region.size() < target:
				var options: Array = []
				for c: Vector2i in region:
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var n := c + d
						if n.x >= 0 and n.y >= 0 and n.x < width and n.y < height and owner[n.y * width + n.x] == -1 and not options.has(n):
							options.append(n)
				if options.is_empty():
					break
				var pick: Vector2i = options[rng.randi_range(0, options.size() - 1)]
				owner[pick.y * width + pick.x] = id
				region.append(pick)
			if region.size() < min_size:
				return []
			parts.append(region)
	return parts


## Dự phòng: cắt từng hàng thành dải 2 ô (dải 3 ô ở cuối hàng lẻ).
static func _strips(width: int, height: int) -> Array:
	var parts: Array = []
	for y in height:
		var x := 0
		while x < width:
			var n := 3 if width - x == 3 else mini(2, width - x)
			var cells: Array = []
			for k in n:
				cells.append(Vector2i(x + k, y))
			parts.append(cells)
			x += n
	return parts


static func _shuffle(rng: RandomNumberGenerator, arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


## Dời khối về góc trên trái (0,0) và xếp ô theo thứ tự cố định.
static func normalize(cells: Array) -> Array:
	var lo := Vector2i(1 << 20, 1 << 20)
	for c: Vector2i in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
	var out: Array = []
	for c: Vector2i in cells:
		out.append(c - lo)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return out


## Xoay 90 độ theo chiều kim đồng hồ.
static func rotated(cells: Array) -> Array:
	var out: Array = []
	for c: Vector2i in cells:
		out.append(Vector2i(-c.y, c.x))
	return normalize(out)


static func extent(shape: Array) -> Vector2i:
	var hi := Vector2i.ZERO
	for c: Vector2i in shape:
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	return hi + Vector2i.ONE


func size_of(i: int) -> int:
	return (pieces[i]["shape"] as Array).size()


func is_placed(i: int) -> bool:
	return (pieces[i]["at"] as Vector2i).x >= 0


func rotate_piece(i: int) -> bool:
	if is_placed(i):
		return false
	pieces[i]["shape"] = rotated(pieces[i]["shape"])
	return true


func can_place(i: int, at: Vector2i) -> bool:
	if is_placed(i):
		return false
	for c: Vector2i in pieces[i]["shape"]:
		var p := at + c
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or grid[p.y * w + p.x] != -1:
			return false
	return true


func place(i: int, at: Vector2i) -> bool:
	if not can_place(i, at):
		return false
	for c: Vector2i in pieces[i]["shape"]:
		var p := at + c
		grid[p.y * w + p.x] = i
	pieces[i]["at"] = at
	return true


func remove(i: int) -> void:
	if not is_placed(i):
		return
	for k in grid.size():
		if grid[k] == i:
			grid[k] = -1
	pieces[i]["at"] = Vector2i(-1, -1)


func piece_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= w or cell.y >= h:
		return -1
	return grid[cell.y * w + cell.x]


func filled() -> int:
	var n := 0
	for v in grid:
		if v != -1:
			n += 1
	return n


func is_done() -> bool:
	return filled() == w * h


## Đặt mọi mảnh vào chỗ đúng lúc tạo màn (dùng cho kiểm tra và gợi ý).
func solve() -> bool:
	for i in pieces.size():
		remove(i)
	for i in pieces.size():
		var want := normalize(pieces[i]["answer"])
		for _k in 4:
			if pieces[i]["shape"] == want:
				break
			rotate_piece(i)
		var lo := Vector2i(1 << 20, 1 << 20)
		for c: Vector2i in pieces[i]["answer"]:
			lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		if not place(i, lo):
			return false
	return is_done()
