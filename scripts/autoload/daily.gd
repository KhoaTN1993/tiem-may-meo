extends Node
## Việc hôm nay (data/daily.json): mỗi ngày theo lịch trên máy có 3 việc nhỏ.
## Xong việc nào thì bấm Nhận để lấy xu, xong cả 3 thì có thưởng thêm theo chuỗi ngày liên tiếp.
## Không cần mạng. Trạng thái nằm trong GameState.daily_state:
##   date: ngày của bộ việc ("2026-12-12")
##   tasks: [{type, n, reward, text, param, progress, claimed}]
##   bonus_claimed: đã nhận thưởng xong cả 3 chưa
##   streak, streak_date: số ngày liên tiếp có nhận ít nhất một việc, ngày gần nhất được tính

## Phát khi một việc vừa đủ tiến độ (để màn hình báo "Xong việc").
signal task_completed(text: String)
signal updated

const TASKS_PER_DAY := 3

## Việc vừa xong mà màn hình chưa báo (phòng thử đồ đọc rồi xoá).
var just_completed: Array = []


func _ready() -> void:
	refresh()
	GameState.order_finished.connect(_on_order_finished)


func _st() -> Dictionary:
	return GameState.daily_state


static func today() -> String:
	return Time.get_date_string_from_system()


static func day_before(date: String) -> String:
	var unix := Time.get_unix_time_from_datetime_string(date + "T12:00:00")
	return Time.get_date_string_from_unix_time(unix - 86400)


## Sang ngày mới thì ra bộ việc mới. Gọi trước khi đọc tasks().
func refresh() -> void:
	var st := _st()
	if str(st.get("date", "")) == today() and not (st.get("tasks", []) as Array).is_empty():
		return
	st["date"] = today()
	st["tasks"] = _generate(today())
	st["bonus_claimed"] = false
	GameState.save()
	updated.emit()


func tasks() -> Array:
	refresh()
	return _st().get("tasks", [])


func streak() -> int:
	var st := _st()
	var last := str(st.get("streak_date", ""))
	# Chuỗi đứt nếu hôm qua và hôm nay đều chưa nhận việc nào.
	if last != today() and last != day_before(today()):
		return 0
	return int(st.get("streak", 0))


static func is_done(task: Dictionary) -> bool:
	return int(task.get("progress", 0)) >= int(task.get("n", 1))


## Số việc đã xong mà chưa nhận xu (để hiện chấm báo).
func ready_count() -> int:
	var count := 0
	for t: Dictionary in tasks():
		if is_done(t) and not bool(t.get("claimed", false)):
			count += 1
	if all_claimed() and not bool(_st().get("bonus_claimed", false)):
		count += 1
	return count


func claimed_count() -> int:
	var count := 0
	for t: Dictionary in tasks():
		if bool(t.get("claimed", false)):
			count += 1
	return count


func all_claimed() -> bool:
	return claimed_count() >= tasks().size()


func bonus_claimed() -> bool:
	return bool(_st().get("bonus_claimed", false))


## Thưởng khi xong cả 3 việc (tính theo chuỗi ngày hiện tại).
func bonus_amount() -> int:
	var cfg: Dictionary = Data.daily
	var days := mini(maxi(streak(), 1), int(cfg.get("streak_cap", 7)))
	return int(cfg.get("all_bonus", 50)) + int(cfg.get("streak_bonus", 10)) * days


## Nhận xu của việc thứ index. Trả về số xu nhận được (0 nếu chưa nhận được).
func claim(index: int) -> int:
	var list := tasks()
	if index < 0 or index >= list.size():
		return 0
	var t: Dictionary = list[index]
	if not is_done(t) or bool(t.get("claimed", false)):
		return 0
	t["claimed"] = true
	_count_streak()
	var reward := int(t.get("reward", 0))
	GameState.add_reward_coins(reward)
	updated.emit()
	return reward


func claim_bonus() -> int:
	if not all_claimed() or bonus_claimed():
		return 0
	_st()["bonus_claimed"] = true
	var reward := bonus_amount()
	GameState.add_reward_coins(reward)
	Stamps.add("daily_bonus")
	updated.emit()
	return reward


func _count_streak() -> void:
	var st := _st()
	var last := str(st.get("streak_date", ""))
	if last == today():
		return
	st["streak"] = int(st.get("streak", 0)) + 1 if last == day_before(today()) else 1
	st["streak_date"] = today()


# ---------- Ra việc ----------

func _generate(date: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(date)
	var templates: Array = (Data.daily.get("tasks", []) as Array).duplicate()
	# Xáo bằng rng riêng để cả ngày ra cùng một bộ việc.
	for i in range(templates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = templates[i]
		templates[i] = templates[j]
		templates[j] = tmp
	var list: Array = []
	for tpl: Dictionary in templates:
		if list.size() >= TASKS_PER_DAY:
			break
		var task := _make_task(tpl, rng)
		if not task.is_empty():
			list.append(task)
	return list


func _make_task(tpl: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var counts: Array = tpl.get("counts", [1])
	var n := int(counts[rng.randi_range(0, counts.size() - 1)]) if not counts.is_empty() else 1
	var type := str(tpl.get("type", ""))
	# Trò nhỏ chưa mở thì không ra việc cho trò đó.
	if GameState.game_unlock_at(type) > 0 and not GameState.game_unlocked(type):
		return {}
	var param := ""
	var text := str(tpl.get("text", ""))
	match type:
		"garment":
			var pool := _garments_in_season()
			if pool.is_empty():
				return {}
			param = str(pool[rng.randi_range(0, pool.size() - 1)])
			text = text.replace("{garment}", str(Data.garment(param).get("name", param)).to_lower())
		"minigame":
			var names: Dictionary = Data.daily.get("minigame_names", {})
			var ids: Array = GameState.MINIGAMES
			param = str(ids[rng.randi_range(0, ids.size() - 1)])
			text = text.replace("{minigame}", str(names.get(param, param)))
	return {
		"type": type, "n": n, "param": param,
		"min_score": int(tpl.get("min_score", 90)),
		"reward": int(tpl.get("reward", 30)),
		"text": text.replace("{n}", str(n)),
		"progress": 0, "claimed": false,
	}


## Loại đồ mà khách đã mở hay đặt (để việc "May … bộ X" làm được trong ngày).
func _garments_in_season() -> Array:
	var counts: Dictionary = {}
	var max_lv := GameState.max_request_level()
	for c: Dictionary in GameState.unlocked_customers():
		for r: Dictionary in c.get("requests", []):
			if int(r.get("level", 1)) > max_lv:
				continue
			for g: String in GameState.request_options(r, "garment"):
				counts[g] = int(counts.get(g, 0)) + 1
	# Chỉ lấy loại đồ có từ 2 yêu cầu trở lên cho dễ gặp.
	var list: Array = []
	for g: String in counts:
		if int(counts[g]) >= 2:
			list.append(g)
	list.sort()
	return list


# ---------- Tính tiến độ ----------

## Thắng một màn ở mini-game Kệ chỉ (Góc trò chơi). Tính cho việc loại "ke_chi".
## Trả các việc vừa xong để Kệ chỉ tự báo (không dồn vào just_completed của phòng thử đồ).
func note_ke_chi_win() -> Array:
	Stamps.add("corner")
	return note_corner("ke_chi", 1)


## Tiến độ ở một trò của Góc trò chơi. type: "ke_chi", "ui_do" (cộng dồn số bộ ủi xong),
## "xau_kim" (lấy số kim cao nhất trong một lượt), "nho_so_do" (cộng dồn số khách nhớ đúng), "thu_thach" (số mảnh cao nhất trong một lượt). Trả các việc vừa xong.
func note_corner(type: String, value: int) -> Array:
	refresh()
	var done: Array = []
	for t: Dictionary in tasks():
		if is_done(t) or str(t.get("type", "")) != type:
			continue
		var n := int(t.get("n", 1))
		var now := int(t.get("progress", 0))
		var next := maxi(now, value) if type in ["xau_kim", "thu_thach", "ghep_vai", "ghep_cuc", "tim_do", "hat_cuom", "goi_qua"] else now + value
		t["progress"] = mini(next, n)
		if is_done(t):
			done.append(str(t.get("text", "")))
			task_completed.emit(str(t.get("text", "")))
	GameState.save()
	updated.emit()
	return done


func _on_order_finished(info: Dictionary) -> void:
	refresh()
	var stars := int(info.get("stars", 0))
	var scores: Dictionary = info.get("scores", {})
	for t: Dictionary in tasks():
		if is_done(t):
			continue
		var add := 0
		match str(t.get("type", "")):
			"serve":
				add = 1
			"three_star":
				add = 1 if stars >= 3 else 0
			"perfect_choice":
				add = 1 if bool(info.get("perfect", false)) else 0
			"coins":
				add = int(info.get("coins", 0))
			"garment":
				if str(info.get("garment", "")) == str(t.get("param", "")) and bool(info.get("garment_right", false)):
					add = 1
			"minigame":
				if int(scores.get(str(t.get("param", "")), -1)) >= int(t.get("min_score", 90)):
					add = 1
		if add <= 0:
			continue
		t["progress"] = mini(int(t.get("progress", 0)) + add, int(t.get("n", 1)))
		if is_done(t):
			just_completed.append(str(t.get("text", "")))
			task_completed.emit(str(t.get("text", "")))
	updated.emit()
