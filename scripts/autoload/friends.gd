extends Node
## Sổ khách quen (data/friends.json): mỗi đơn xong, khách được cộng điểm thân thiết bằng số sao.
## Đủ điểm thì khách lên một tim (tối đa 3) và kể một chuyện riêng:
##   tim 1: chuyện làm quen
##   tim 2: mở "đơn đặc biệt" của khách (thưởng thêm xu)
##   tim 3: khách tặng quà xu
## Trạng thái nằm trong GameState.friends_state để lưu chung file save.json:
##   points: { id khách: điểm thân thiết }
##   queue: chuyện riêng chờ chiếu, dạng "bin:2"
##   special_next: { id khách: true } = lần tới khách ghé chắc chắn đặt đơn đặc biệt

## Phát khi điểm thân thiết thay đổi (màn Sổ khách quen vẽ lại).
signal updated

## Thay đổi vừa có mà màn hình chưa báo (phòng thử đồ đọc rồi xoá):
## [{customer, add, level_up (cấp tim mới, 0 nếu không lên)}]
var just_gained: Array = []


func _ready() -> void:
	GameState.order_finished.connect(_on_order_finished)


func _st() -> Dictionary:
	var st := GameState.friends_state
	if not st.has("points"):
		st["points"] = {}
		st["queue"] = []
		st["special_next"] = {}
	return st


func _info(customer_id: String) -> Dictionary:
	var all: Dictionary = Data.friends.get("friends", {})
	return all.get(customer_id, {})


## Số điểm cần cho từng tim, ví dụ [6, 15, 30].
func thresholds() -> Array:
	return Data.friends.get("hearts", [6, 15, 30])


func max_level() -> int:
	return thresholds().size()


func points(customer_id: String) -> int:
	return int((_st()["points"] as Dictionary).get(customer_id, 0))


## Số tim (0..3) tính từ điểm.
func level(customer_id: String) -> int:
	return level_for_points(points(customer_id))


func level_for_points(pts: int) -> int:
	var lv := 0
	for t: Variant in thresholds():
		if pts >= int(t):
			lv += 1
	return lv


## Điểm cần cho tim kế tiếp, -1 nếu đã đủ tim.
func next_threshold(customer_id: String) -> int:
	var lv := level(customer_id)
	if lv >= max_level():
		return -1
	return int(thresholds()[lv])


## Tiến độ tới tim kế tiếp (0..1), đủ tim thì 1.
func level_ratio(customer_id: String) -> float:
	var lv := level(customer_id)
	if lv >= max_level():
		return 1.0
	var start := 0 if lv == 0 else int(thresholds()[lv - 1])
	var target := int(thresholds()[lv])
	return clampf(float(points(customer_id) - start) / maxf(1.0, target - start), 0.0, 1.0)


## Đã mở đơn đặc biệt của khách chưa (tim 2).
func special_unlocked(customer_id: String) -> bool:
	return level(customer_id) >= 2 and not (_info(customer_id).get("special", {}) as Dictionary).is_empty()


## Đơn đặc biệt cho lần ghé này: lần đầu sau khi mở thì chắc chắn, sau đó theo special_chance.
## Trả về yêu cầu (có "special": true, "bonus": xu) hoặc {} nếu không.
func pick_special(customer_id: String) -> Dictionary:
	if not special_unlocked(customer_id):
		return {}
	var req: Dictionary = _info(customer_id).get("special", {})
	if not GameState.request_fabric_ok(req):
		return {}
	var nexts: Dictionary = _st()["special_next"]
	if bool(nexts.get(customer_id, false)):
		nexts.erase(customer_id)
		return req
	if randf() < float(Data.friends.get("special_chance", 0.3)):
		return req
	return {}


# ---------- Chuyện riêng chờ chiếu ----------

func has_pending() -> bool:
	return not (_st()["queue"] as Array).is_empty()


## Lấy (và bỏ khỏi hàng chờ) chuyện riêng đầu tiên: {title, lines} cho StoryScene.
func pop_pending() -> Dictionary:
	var queue: Array = _st()["queue"]
	if queue.is_empty():
		return {}
	var item: String = queue.pop_front()
	GameState.save()
	return scene_for(item.get_slice(":", 0), int(item.get_slice(":", 1)))


## Chuyện riêng tim thứ lv (1..3) của khách (để chiếu hoặc xem lại).
func scene_for(customer_id: String, lv: int) -> Dictionary:
	var stories: Array = _info(customer_id).get("stories", [])
	if lv < 1 or lv > stories.size():
		return {}
	return stories[lv - 1]


# ---------- Tính điểm ----------

func _on_order_finished(info: Dictionary) -> void:
	var cid := str(info.get("customer", ""))
	var add := clampi(int(info.get("stars", 0)), 0, 3)
	if cid == "" or _info(cid).is_empty() or add <= 0:
		return
	var up := add_points(cid, add)
	just_gained.append({"customer": cid, "add": add, "level_up": up})
	updated.emit()


## Cộng điểm thân thiết (đơn may xong, hoặc trò Nhớ số đo). Lên tim thì xếp chuyện riêng chờ chiếu ở tiệm.
## Trả cấp tim mới nếu vừa lên tim, không thì 0. Không tự lưu file.
func add_points(cid: String, add: int) -> int:
	if cid == "" or _info(cid).is_empty() or add <= 0:
		return 0
	var st := _st()
	var old_lv := level(cid)
	(st["points"] as Dictionary)[cid] = points(cid) + add
	var new_lv := level(cid)
	for lv in range(old_lv + 1, new_lv + 1):
		(st["queue"] as Array).append("%s:%d" % [cid, lv])
		if lv == 2:
			(st["special_next"] as Dictionary)[cid] = true
		if lv == max_level():
			GameState.add_reward_coins(int(_info(cid).get("gift_coins", 0)))
	return new_lv if new_lv > old_lv else 0
