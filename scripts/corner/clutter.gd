class_name Clutter
extends RefCounted
## Luật trò TÌM ĐỒ THẤT LẠC (không phụ thuộc giao diện): một bàn may bừa bộn rộng size, có vải vụn,
## đồ cần tìm (mỗi loại một món, không trùng loại nào khác trên bàn) và đồ bày lẫn (chỉ thuộc các loại không cần tìm).
## Đồ cần tìm không nằm sát nhau, đồ bày lẫn không che tâm đồ cần tìm, nên món nào cũng chạm được.
## Cùng seed ra cùng bàn.

var size := Vector2.ZERO
var item_size := 100.0
## Mỗi món: {"kind": int, "pos": Vector2, "rot": float, "size": float, "target": bool, "found": bool}.
var pieces: Array = []
## Thứ tự vẽ (chỉ số trong pieces), món sau đè món trước.
var order: Array = []
## Vải vụn lót dưới: {"pos": Vector2, "size": Vector2, "rot": float, "color": int}.
var scraps: Array = []


## kinds: tổng số loại đồ. targets/decoys: số món cần tìm/bày lẫn. item_px: cỡ một món (điểm ảnh).
static func generate(area: Vector2, kinds: int, targets: int, decoys: int, item_px: float, seed_value: int) -> Clutter:
	var c := Clutter.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	c.size = area
	c.item_size = item_px
	targets = mini(targets, kinds - 1)
	var all: Array = range(kinds)
	var want: Array = []
	for i in targets:
		want.append(all.pop_at(rng.randi_range(0, all.size() - 1)))
	var margin := item_px * 0.6
	var lo := Vector2(margin, margin)
	var hi := area - Vector2(margin, margin)
	# Đồ cần tìm: cách nhau ít nhất 1.1 cỡ món (thử nhiều lần, bàn chật thì nới dần).
	var gap := item_px * 1.1
	for kind: int in want:
		var best := Vector2.ZERO
		for attempt in 300:
			var p := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
			var ok := true
			for q: Dictionary in c.pieces:
				if (q["pos"] as Vector2).distance_to(p) < gap * (1.0 - attempt / 600.0):
					ok = false
					break
			best = p
			if ok:
				break
		c.pieces.append({"kind": kind, "pos": best, "rot": rng.randf_range(-0.9, 0.9), "size": item_px, "target": true, "found": false})
	# Đồ bày lẫn: loại khác, không che tâm đồ cần tìm.
	var keep := item_px * 0.75
	for i in decoys:
		var p := Vector2.ZERO
		for attempt in 200:
			p = Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
			if c._clear_of_targets(p, keep):
				break
		if not c._clear_of_targets(p, keep):
			continue
		var kind: int = all[rng.randi_range(0, all.size() - 1)] if not all.is_empty() else 0
		c.pieces.append({"kind": kind, "pos": p, "rot": rng.randf_range(-PI, PI), "size": item_px * rng.randf_range(0.8, 1.1), "target": false, "found": false})
	c.order = range(c.pieces.size())
	for i in range(c.order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = c.order[i]
		c.order[i] = c.order[j]
		c.order[j] = t
	var n_scraps := 6 + (targets + decoys) / 4
	for i in n_scraps:
		# Vải vụn nằm gọn trong bàn dù xoay thế nào (tâm cách mép ít nhất nửa đường chéo).
		var sz := Vector2(rng.randf_range(1.2, 2.6), rng.randf_range(0.8, 1.8)) * item_px
		var r := minf(sz.length() / 2.0, minf(area.x, area.y) / 2.0)
		c.scraps.append({
			"pos": Vector2(rng.randf_range(r, area.x - r), rng.randf_range(r, area.y - r)),
			"size": sz, "rot": rng.randf_range(-PI, PI), "color": rng.randi_range(0, 7),
		})
	return c


func _clear_of_targets(p: Vector2, dist: float) -> bool:
	for q: Dictionary in pieces:
		if bool(q["target"]) and (q["pos"] as Vector2).distance_to(p) < dist:
			return false
	return true


## Món cần tìm (chưa tìm) gần chỗ chạm p nhất, trong bán kính 0.6 cỡ món. -1 nếu chạm trượt.
func target_at(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in pieces.size():
		var q: Dictionary = pieces[i]
		if not bool(q["target"]) or bool(q["found"]):
			continue
		var d := (q["pos"] as Vector2).distance_to(p)
		if d <= float(q["size"]) * 0.6 and d < best_d:
			best = i
			best_d = d
	return best


func find(i: int) -> bool:
	if i < 0 or i >= pieces.size() or not bool(pieces[i]["target"]) or bool(pieces[i]["found"]):
		return false
	pieces[i]["found"] = true
	return true


## Các món cần tìm (chỉ số), theo thứ tự tạo.
func targets() -> Array:
	var out: Array = []
	for i in pieces.size():
		if bool(pieces[i]["target"]):
			out.append(i)
	return out


func left() -> int:
	var n := 0
	for i: int in targets():
		if not bool(pieces[i]["found"]):
			n += 1
	return n


func is_done() -> bool:
	return left() == 0
