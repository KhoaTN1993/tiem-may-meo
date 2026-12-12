extends Node
## Cốt truyện theo chương (data/story.json): mục tiêu của chương đang chơi, tiến độ,
## đoạn truyện chờ chiếu (mở đầu, kết chương) và khách chính của chương.
## Trạng thái nằm trong GameState.story_state để lưu chung file save.json:
##   chapter: số thứ tự chương đang chơi (bằng số chương = đã xong hết)
##   progress: { "chỉ số mục tiêu": số đã làm }
##   queue: các đoạn truyện chờ chiếu, dạng "c1:intro" / "c1:outro"
##   featured_next: khách tiếp theo có phải là khách chính của chương không
##   intro_for: id chương đã được xếp đoạn mở đầu (để bản cập nhật thêm chương mới
##     vẫn chiếu mở đầu cho người đã chơi xong hết các chương cũ)

signal progressed

## Khi chưa xong chương, khách chính ghé với xác suất này (ngoài lần đầu chắc chắn ghé).
const FEATURED_CHANCE := 0.35


func _ready() -> void:
	ensure_started()
	GameState.order_finished.connect(_on_order_finished)
	GameState.upgrade_bought.connect(_on_upgrade_bought)


func _st() -> Dictionary:
	return GameState.story_state


## Lần đầu chơi (hoặc file lưu cũ chưa có truyện): bắt đầu chương 1, chờ chiếu đoạn mở đầu.
## Bản cập nhật thêm chương thì người đã xong hết chương cũ được xếp đoạn mở đầu chương mới.
func ensure_started() -> void:
	var st := _st()
	if not st.has("chapter"):
		st["chapter"] = 0
		st["progress"] = {}
		st["queue"] = []
		st["featured_next"] = true
		_queue_intro()
		return
	if all_done():
		return
	var id := str(current_chapter().get("id", ""))
	if not st.has("intro_for"):
		# File lưu từ bản cũ (4 chương): ai đang ở chương 5 trở đi là vừa có chương mới.
		if chapter_index() < OLD_CHAPTER_COUNT:
			st["intro_for"] = id
			return
	if str(st.get("intro_for", "")) != id:
		st["featured_next"] = true
		_queue_intro()


## Số chương của bản trước khi có chương 5 (dùng cho file lưu cũ).
const OLD_CHAPTER_COUNT := 4


func _queue_intro() -> void:
	if all_done():
		return
	var st := _st()
	var id := str(current_chapter().get("id", ""))
	var queue: Array = st.get("queue", [])
	if not queue.has("%s:intro" % id):
		queue.append("%s:intro" % id)
	st["queue"] = queue
	st["intro_for"] = id


func chapter_index() -> int:
	return int(_st().get("chapter", 0))


func chapter_count() -> int:
	return Data.chapters.size()


func all_done() -> bool:
	return chapter_index() >= chapter_count()


## Chương đang chơi, {} nếu đã xong hết.
func current_chapter() -> Dictionary:
	if all_done():
		return {}
	return Data.chapters[chapter_index()]


func goal_progress(goal_index: int) -> int:
	var progress: Dictionary = _st().get("progress", {})
	return int(progress.get(str(goal_index), 0))


static func goal_target(goal: Dictionary) -> int:
	return maxi(1, int(goal.get("count", 1)))


## Các dòng mục tiêu của chương đang chơi, ví dụ "Phục vụ 5 khách: 2/5".
func goal_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	var goals: Array = current_chapter().get("goals", [])
	for i in goals.size():
		var g: Dictionary = goals[i]
		var target := goal_target(g)
		lines.append("%s: %d/%d" % [str(g.get("text", "")), mini(goal_progress(i), target), target])
	return lines


## Tiến độ chung của chương (0..1) để vẽ thanh tiến độ.
func chapter_ratio() -> float:
	var goals: Array = current_chapter().get("goals", [])
	if goals.is_empty():
		return 1.0
	var total := 0.0
	for i in goals.size():
		var target := goal_target(goals[i])
		total += minf(1.0, float(goal_progress(i)) / target)
	return total / goals.size()


## Khách chính của chương cho đơn sắp tới ({} = chọn khách như thường).
func featured_pick() -> Dictionary:
	var ch := current_chapter()
	var featured: Dictionary = ch.get("featured", {})
	if featured.is_empty():
		return {}
	var st := _st()
	if bool(st.get("featured_next", false)):
		st["featured_next"] = false
		return featured
	if randf() < FEATURED_CHANCE:
		return featured
	return {}


# ---------- Đoạn truyện chờ chiếu ----------

## Có đoạn truyện loại kind ("intro"/"outro") đang chờ không.
func has_pending(kind: String) -> bool:
	for item: String in _st().get("queue", []):
		if item.ends_with(":" + kind):
			return true
	return false


## Lấy (và bỏ khỏi hàng chờ) đoạn truyện loại kind đầu tiên.
## Trả về {title, lines} để StoryScene chiếu, {} nếu không có.
func pop_pending(kind: String) -> Dictionary:
	var queue: Array = _st().get("queue", [])
	for i in queue.size():
		var item: String = queue[i]
		if item.ends_with(":" + kind):
			queue.remove_at(i)
			GameState.save()
			return scene_for(item.get_slice(":", 0), kind, true)
	return {}


## Đoạn truyện của chương id (để chiếu hoặc xem lại trong Sổ truyện).
## with_reward: đoạn kết có thêm dòng báo xu thưởng (chỉ khi vừa xong chương).
func scene_for(chapter_id: String, kind: String, with_reward: bool = false) -> Dictionary:
	for i in chapter_count():
		var ch: Dictionary = Data.chapters[i]
		if str(ch.get("id", "")) != chapter_id:
			continue
		var lines: Array = (ch.get(kind, []) as Array).duplicate()
		var title := "Chương %d · %s" % [i + 1, str(ch.get("title", ""))]
		if kind == "outro":
			title = "Xong chương %d!" % (i + 1)
			var reward := int(ch.get("reward_coins", 0))
			if reward > 0 and with_reward:
				lines.append({"who": "", "text": "Thưởng chương: +%d xu" % reward, "reward": true})
		return {"title": title, "lines": lines}
	return {}


# ---------- Tính tiến độ ----------

func _on_order_finished(info: Dictionary) -> void:
	if all_done():
		return
	var goals: Array = current_chapter().get("goals", [])
	var stars := int(info.get("stars", 0))
	for i in goals.size():
		var g: Dictionary = goals[i]
		var add := 0
		match str(g.get("type", "")):
			"serve":
				add = 1
			"three_star":
				add = 1 if stars >= 3 else 0
			"coins":
				add = int(info.get("coins", 0))
			"garment_star":
				if str(info.get("garment", "")) == str(g.get("garment", "")) and bool(info.get("garment_right", true)) and stars >= int(g.get("stars", 3)):
					add = 1
			"customer_star":
				if str(info.get("customer", "")) == str(g.get("customer", "")) and stars >= int(g.get("stars", 3)):
					add = 1
		_add_progress(i, add)
	_check_complete()


func _on_upgrade_bought(_id: String) -> void:
	if all_done():
		return
	var goals: Array = current_chapter().get("goals", [])
	for i in goals.size():
		if str((goals[i] as Dictionary).get("type", "")) == "buy_upgrade":
			_add_progress(i, 1)
	_check_complete()


func _add_progress(goal_index: int, amount: int) -> void:
	if amount <= 0:
		return
	var progress: Dictionary = _st().get("progress", {})
	progress[str(goal_index)] = goal_progress(goal_index) + amount
	_st()["progress"] = progress


## Xong hết mục tiêu: thưởng xu, chờ chiếu đoạn kết, sang chương mới (chờ chiếu đoạn mở đầu).
## GameState tự lưu ngay sau khi phát tín hiệu.
func _check_complete() -> void:
	var ch := current_chapter()
	var goals: Array = ch.get("goals", [])
	for i in goals.size():
		if goal_progress(i) < goal_target(goals[i]):
			progressed.emit()
			return
	var st := _st()
	var queue: Array = st.get("queue", [])
	queue.append("%s:outro" % str(ch.get("id", "")))
	GameState.coins += int(ch.get("reward_coins", 0))
	st["chapter"] = chapter_index() + 1
	st["progress"] = {}
	st["featured_next"] = true
	st["queue"] = queue
	_queue_intro()
	progressed.emit()
