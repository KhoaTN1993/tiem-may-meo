extends Node
## Trạng thái game: xu, sao, ngày, nâng cấp, khách đã phục vụ, mã giảm giá.
## Lưu vào user://save.json sau mỗi thay đổi và khi app bị đưa xuống nền/thoát.

signal changed
## Vừa chấm xong một đơn. info: customer, garment, stars, coins, perfect (chọn đúng cả 3), scores.
## Story (cốt truyện) và Daily (việc hôm nay) nghe tín hiệu này để tính tiến độ.
signal order_finished(info: Dictionary)
## Vừa mua một cấp nâng cấp.
signal upgrade_bought(id: String)

## Đường dẫn file lưu (bản kiểm tra đổi sang file riêng để không đụng tiến trình thật).
var save_path := "user://save.json"
const CUSTOMERS_PER_DAY := 5
## Điểm tính cho một mini-game bị bỏ qua.
const SKIPPED_SCORE := 75
const MINIGAMES: Array[String] = ["measure", "cut", "sew"]

var coins: int = 0
var stars: int = 0
var day: int = 1
var served_today: int = 0
var day_coins: int = 0
var day_stars: int = 0
## id nâng cấp -> cấp đã mua (0..3)
var upgrades: Dictionary = {}
## id các khách đã từng phục vụ
var served: Array = []
var total_served: int = 0
var three_star_count: int = 0
## id các loại đồ đã may ít nhất một lần (mở khóa trong Thử đồ tự do)
var made_garments: Array = []
var coupon_unlocked: bool = false
var coupon_popup_pending: bool = false
var music_on: bool = true
var sfx_on: bool = true
## Đã xem hết hướng dẫn lượt đầu chưa.
var tutorial_done: bool = false
## Các bước hướng dẫn đã hiện trong lần mở game này (không lưu).
var tutorial_seen: Array = []
## Lời chỉ dẫn một lần (khi mở tính năng mới, trò mới...): các bước đã xem, có lưu.
var guide_seen: Array = []
## Góc trò chơi: kỷ lục từng trò (best_ui_do, best_xau_kim), số "đồ phẳng phiu" (flat) và cuộn chỉ (spools) đang giữ.
var corner_state: Dictionary = {}
## Tiến trình cốt truyện, do autoload Story đọc/ghi (xem scripts/autoload/story.gd).
var story_state: Dictionary = {}
## Việc hôm nay, do autoload Daily đọc/ghi (xem scripts/autoload/daily.gd).
var daily_state: Dictionary = {}
## Cuộn chỉ màu hiếm từ Kệ chỉ: { id màu: số cuộn }.
var rare_spools_state: Dictionary = {}
## Sổ khách quen, do autoload Friends đọc/ghi (xem scripts/autoload/friends.gd).
var friends_state: Dictionary = {}
## Đồ trang trí: owned (đã mua), shown (đang bày). Xem data/decor.json.
var decor_state: Dictionary = {}
## Sự kiện theo ngày (Tết): lixi_day = ngày đã nhận lì xì gần nhất. Do autoload Events đọc/ghi.
var event_state: Dictionary = {}
## Mèo hiếm đã gặp (autoload Visitors).
var visitors_state: Dictionary = {}
## Mèo phụ việc Mun (autoload Helper).
var helper_state: Dictionary = {}
## Thẻ tích dấu hàng tuần (autoload Stamps).
var stamps_state: Dictionary = {}
## Mở hết trò nhỏ bất kể tiến trình (chỉ dùng khi kiểm tra). Không lưu.
var all_games_open: bool = false
## Tên các trò nhỏ vừa mở ở đơn gần nhất (phòng thử đồ báo rồi xóa). Không lưu.
var new_games: Array = []
## Album ảnh khách mặc đồ (autoload Album).
var album_state: Dictionary = {}
## Chế độ Thư thả: thước chậm, vùng rộng, thêm giờ, không trượt bước, khách không bỏ về.
var relaxed: bool = false
## Rung khi chạm đúng/sai (máy có hỗ trợ).
var haptics_on: bool = true
## Số đơn 3 sao liên tiếp (data/difficulty.json, combo).
var combo: int = 0
## Lượt làm lại bước may miễn phí: đã dùng bao nhiêu trong ngày retry_day.
var retries_used: int = 0
var retry_day: int = 0
## Ngày đã nhận gấp đôi xu bằng quảng cáo (mỗi ngày một lần).
var doubled_day: int = 0

## Đơn đang làm (không lưu): customer, request, choice, scores, result.
var order: Dictionary = {}
var _last_customer: String = ""


func _ready() -> void:
	load_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


# ---------- Lưu / đọc ----------

func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_error("Không lưu được tiến trình: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(_to_dict(), "\t"))


func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not (parsed is Dictionary):
		push_warning("File lưu bị hỏng, bắt đầu lại từ đầu.")
		return
	var d: Dictionary = parsed
	coins = int(d.get("coins", 0))
	stars = int(d.get("stars", 0))
	day = maxi(1, int(d.get("day", 1)))
	served_today = int(d.get("served_today", 0))
	day_coins = int(d.get("day_coins", 0))
	day_stars = int(d.get("day_stars", 0))
	upgrades = {}
	var saved_upgrades: Dictionary = d.get("upgrades", {})
	for id: String in saved_upgrades:
		upgrades[id] = int(saved_upgrades[id])
	served = d.get("served", [])
	total_served = int(d.get("total_served", 0))
	three_star_count = int(d.get("three_star_count", 0))
	made_garments = d.get("made_garments", [])
	coupon_unlocked = bool(d.get("coupon_unlocked", false))
	coupon_popup_pending = bool(d.get("coupon_popup_pending", false))
	music_on = bool(d.get("music_on", true))
	sfx_on = bool(d.get("sfx_on", true))
	# File lưu cũ chưa có cờ này: đã phục vụ khách rồi thì coi như đã xem hướng dẫn.
	tutorial_done = bool(d.get("tutorial_done", total_served > 0))
	var saved_story: Variant = d.get("story", {})
	story_state = saved_story if saved_story is Dictionary else {}
	var saved_daily: Variant = d.get("daily", {})
	daily_state = saved_daily if saved_daily is Dictionary else {}
	var saved_rare: Variant = d.get("rare_spools", {})
	rare_spools_state = saved_rare if saved_rare is Dictionary else {}
	var saved_friends: Variant = d.get("friends", {})
	friends_state = saved_friends if saved_friends is Dictionary else {}
	var saved_decor: Variant = d.get("decor", {})
	decor_state = saved_decor if saved_decor is Dictionary else {}
	var saved_event: Variant = d.get("event", {})
	event_state = saved_event if saved_event is Dictionary else {}
	var saved_visitors: Variant = d.get("visitors", {})
	visitors_state = saved_visitors if saved_visitors is Dictionary else {}
	var saved_helper: Variant = d.get("helper", {})
	helper_state = saved_helper if saved_helper is Dictionary else {}
	var saved_stamps: Variant = d.get("stamps", {})
	stamps_state = saved_stamps if saved_stamps is Dictionary else {}
	var saved_album: Variant = d.get("album", {})
	album_state = saved_album if saved_album is Dictionary else {}
	relaxed = bool(d.get("relaxed", false))
	haptics_on = bool(d.get("haptics_on", true))
	combo = int(d.get("combo", 0))
	retries_used = int(d.get("retries_used", 0))
	retry_day = int(d.get("retry_day", 0))
	doubled_day = int(d.get("doubled_day", 0))
	var saved_corner: Variant = d.get("corner", {})
	corner_state = saved_corner if saved_corner is Dictionary else {}
	var saved_guide: Variant = d.get("guide_seen", [])
	guide_seen = saved_guide if saved_guide is Array else []


func _to_dict() -> Dictionary:
	return {
		"coins": coins, "stars": stars, "day": day,
		"served_today": served_today, "day_coins": day_coins, "day_stars": day_stars,
		"upgrades": upgrades, "served": served, "total_served": total_served,
		"three_star_count": three_star_count, "made_garments": made_garments,
		"coupon_unlocked": coupon_unlocked, "coupon_popup_pending": coupon_popup_pending,
		"music_on": music_on, "sfx_on": sfx_on,
		"tutorial_done": tutorial_done,
		"story": story_state, "daily": daily_state, "friends": friends_state, "rare_spools": rare_spools_state,
		"decor": decor_state, "event": event_state, "visitors": visitors_state, "helper": helper_state, "stamps": stamps_state, "album": album_state,
		"relaxed": relaxed, "haptics_on": haptics_on, "combo": combo,
		"retries_used": retries_used, "retry_day": retry_day, "doubled_day": doubled_day,
		"guide_seen": guide_seen, "corner": corner_state,
	}


func _commit() -> void:
	save()
	changed.emit()


func reset_all() -> void:
	var keep_music := music_on
	var keep_sfx := sfx_on
	var keep_relaxed := relaxed
	var keep_haptics := haptics_on
	coins = 0
	stars = 0
	day = 1
	served_today = 0
	day_coins = 0
	day_stars = 0
	upgrades = {}
	served = []
	total_served = 0
	three_star_count = 0
	made_garments = []
	coupon_unlocked = false
	coupon_popup_pending = false
	music_on = keep_music
	sfx_on = keep_sfx
	relaxed = keep_relaxed
	haptics_on = keep_haptics
	combo = 0
	retries_used = 0
	retry_day = 0
	doubled_day = 0
	tutorial_done = false
	tutorial_seen = []
	guide_seen = []
	var keep_plays: Variant = corner_state.get("plays", null)
	corner_state = {}
	if keep_plays != null:
		corner_state["plays"] = keep_plays  # chơi lại từ đầu không làm đầy lại lượt hôm nay
	order = {}
	story_state = {}
	daily_state = {}
	friends_state = {}
	rare_spools_state = {}
	decor_state = {}
	event_state = {}
	visitors_state = {}
	helper_state = {}
	stamps_state = {}
	album_state = {}
	SaveGame.reset_progress()
	Story.ensure_started()
	Daily.refresh()
	_commit()


# ---------- Cài đặt ----------

func set_music(on: bool) -> void:
	music_on = on
	_commit()
	Audio.refresh_music()


func set_sfx(on: bool) -> void:
	sfx_on = on
	_commit()


func set_relaxed(on: bool) -> void:
	relaxed = on
	_commit()


func set_haptics(on: bool) -> void:
	haptics_on = on
	_commit()


# ---------- Độ khó ----------

## Một số trong data/difficulty.json.
func diff(key: String, default_value: float) -> float:
	return float(Data.difficulty.get(key, default_value))


func diff_group(key: String) -> Dictionary:
	var v: Variant = Data.difficulty.get(key, {})
	return v if v is Dictionary else {}


## Luật khó (trượt bước, khách bỏ về) có áp dụng hôm nay không: tắt ở chế độ Thư thả và những ngày đầu.
func strict() -> bool:
	return not relaxed and day >= int(diff("from_day", 2))


## Điểm một bước may dưới mức này là chưa đạt (-1 nếu không áp dụng).
func fail_score() -> int:
	return int(diff("fail_score", 50)) if strict() else -1


## Còn lượt làm lại miễn phí hôm nay không.
func free_retries_left() -> int:
	var used := retries_used if retry_day == day else 0
	return maxi(int(diff("free_retries_per_day", 2)) - used, 0)


func use_free_retry() -> bool:
	if free_retries_left() <= 0:
		return false
	if retry_day != day:
		retry_day = day
		retries_used = 0
	retries_used += 1
	_commit()
	return true


func is_rush() -> bool:
	return bool(order.get("rush", false))


## Đơn gấp: chỉ đơn thường, từ ngày rush.from_day, cứ rush.every khách có một đơn.
func _roll_rush() -> bool:
	if relaxed:
		return false
	var r := diff_group("rush")
	if r.is_empty() or day < int(r.get("from_day", 4)):
		return false
	var every := maxi(int(r.get("every", 4)), 2)
	return (total_served + 1) % every == 0


## Xu thưởng cho chuỗi đơn 3 sao (đã tính đơn vừa xong).
func combo_bonus(streak: int) -> int:
	var c := diff_group("combo")
	if c.is_empty() or streak < int(c.get("min", 2)):
		return 0
	return mini(streak * int(c.get("bonus_per", 5)), int(c.get("cap", 25)))


## Hôm nay đã nhận gấp đôi xu chưa.
func can_double_day() -> bool:
	return doubled_day != day and day_coins > 0


## Nhận thêm số xu đã kiếm trong ngày (sau khi xem quảng cáo). Trả về số xu được cộng.
func double_day_coins() -> int:
	if not can_double_day():
		return 0
	var amount := day_coins
	doubled_day = day
	coins += amount
	_commit()
	return amount


# ---------- Hướng dẫn lượt đầu ----------

## Bước hướng dẫn này có cần hiện không (chưa xem hết hướng dẫn và chưa hiện bước này).
func tutorial_wants(step_id: String) -> bool:
	return not tutorial_done and not tutorial_seen.has(step_id)


func tutorial_mark_seen(step_id: String) -> void:
	if not tutorial_seen.has(step_id):
		tutorial_seen.append(step_id)


## Lời chỉ dẫn một lần (Tutorial.once): chưa xem thì true.
## Trò nhỏ mở dần theo số khách đã may xong (data/shop_info.json, game_unlock). Mua gói Trọn bộ thì mở hết.
func game_unlock_at(id: String) -> int:
	for g: Dictionary in Data.shop_info.get("game_unlock", []):
		if str(g.get("id", "")) == id:
			return int(g.get("at", 0))
	return 0


func game_unlocked(id: String) -> bool:
	return all_games_open or total_served >= game_unlock_at(id) or Ads.no_ads()


func game_name(id: String) -> String:
	for g: Dictionary in Data.shop_info.get("game_unlock", []):
		if str(g.get("id", "")) == id:
			return str(g.get("name", id))
	return id


## Trò khóa gần mở nhất: {"id", "name", "at", "left"}; rỗng nếu đã mở hết.
func next_game() -> Dictionary:
	for g: Dictionary in Data.shop_info.get("game_unlock", []):
		var id := str(g.get("id", ""))
		if not game_unlocked(id):
			return {"id": id, "name": str(g.get("name", id)), "at": int(g.get("at", 0)), "left": int(g.get("at", 0)) - total_served}
	return {}


## Trò đã mở mà người chơi chưa vào Góc trò chơi xem (để hiện chấm đỏ ở màn đầu).
func games_unseen() -> int:
	var n := 0
	for g: Dictionary in Data.shop_info.get("game_unlock", []):
		var id := str(g.get("id", ""))
		if game_unlocked(id) and guide_wants("game_" + id):
			n += 1
	return n


func mark_games_seen() -> void:
	var changed := false
	for g: Dictionary in Data.shop_info.get("game_unlock", []):
		var id := str(g.get("id", ""))
		if game_unlocked(id) and not guide_seen.has("game_" + id):
			guide_seen.append("game_" + id)
			changed = true
	if changed:
		save()


func guide_wants(step_id: String) -> bool:
	return not guide_seen.has(step_id)


func guide_mark_seen(step_id: String) -> void:
	if not guide_seen.has(step_id):
		guide_seen.append(step_id)
		save()


func finish_tutorial() -> void:
	tutorial_done = true
	_commit()


## Nút "Xem lại hướng dẫn" trong Cài đặt.
func restart_tutorial() -> void:
	tutorial_done = false
	tutorial_seen = []
	guide_seen = []
	_commit()


# ---------- Góc trò chơi ----------

func corner_cfg(game: String) -> Dictionary:
	return Data.corner.get(game, {})


func corner_best(game: String) -> int:
	return int(corner_state.get("best_" + game, 0))


## Ghi kết quả một lượt. Trả true nếu là kỷ lục mới.
func corner_record(game: String, score: int) -> bool:
	var better := score > corner_best(game)
	if better:
		corner_state["best_" + game] = score
	corner_state["runs_" + game] = int(corner_state.get("runs_" + game, 0)) + 1
	_commit()
	return better


## Số "đồ phẳng phiu" (từ Ủi đồ) đang giữ: mỗi cái làm đơn may sau đó được trả thêm.
func flat_items() -> int:
	return int(corner_state.get("flat", 0))


## Số cuộn chỉ mới (từ Xâu kim) đang giữ: mỗi cuộn làm bước May của một đơn dễ hơn.
func spools() -> int:
	return int(corner_state.get("spools", 0))


## Cộng thêm, không quá mức giữ tối đa. Trả số thật sự được cộng.
func add_flat(n: int) -> int:
	var cap := int(corner_cfg("ui_do").get("flat_cap", 10))
	var before := flat_items()
	corner_state["flat"] = clampi(before + n, 0, cap)
	_commit()
	return flat_items() - before


func add_spools(n: int) -> int:
	var cap := int(corner_cfg("xau_kim").get("spool_cap", 10))
	var before := spools()
	corner_state["spools"] = clampi(before + n, 0, cap)
	_commit()
	return spools() - before


## Kéo vàng ("scissors") / kim vàng ("needle") từ Thử thách May và Cắt.
func golds(kind: String) -> int:
	return int(corner_state.get("gold_" + kind, 0))


func add_gold(kind: String, n: int) -> int:
	var cap := int(corner_cfg("thu_thach").get("gold_cap", 5))
	var before := golds(kind)
	corner_state["gold_" + kind] = clampi(before + n, 0, cap)
	_commit()
	return golds(kind) - before


## Thông số một mảnh thứ piece (0, 1, 2...) của Thử thách May và Cắt.
func challenge_params(piece: int) -> Dictionary:
	var c := corner_cfg("thu_thach")
	var g: Dictionary = Data.garments.pick_random()
	var colors: Array = Data.colors.filter(func(x: Dictionary) -> bool: return color_unlocked(str(x.get("id", ""))))
	var col: Dictionary = colors.pick_random()
	var speed := minf(float(c.get("speed_start", 1.0)) + float(c.get("speed_step", 0.06)) * piece, float(c.get("speed_max", 1.9)))
	var time_factor := maxf(float(c.get("time_start", 1.0)) - float(c.get("time_step", 0.04)) * piece, float(c.get("time_min", 0.6)))
	var tol := maxf(float(c.get("tolerance_start", 55.0)) - float(c.get("tolerance_step", 1.5)) * piece, float(c.get("tolerance_min", 34.0)))
	return {
		"fabric_color": "#" + Color(str(col.get("hex", "#f29bb8"))).to_html(false),
		"sew_speed": speed,
		"sew_tolerance": tol,
		"time_factor": time_factor,
		"cut_shape": Data.cut_shapes.get(str(g.get("shape", "shirt")), []),
	}


## Điểm cần đạt ở mảnh thứ piece.
func challenge_pass(piece: int) -> int:
	var c := corner_cfg("thu_thach")
	return mini(int(c.get("pass_score", 60)) + int(c.get("pass_step", 2)) * piece, int(c.get("pass_max", 80)))


## Mảnh vải hiếm (từ Ghép mảnh vải) đã có cho họa tiết pid. Đủ "scraps" thì họa tiết mở.
func scraps(pid: String) -> int:
	return int(corner_state.get("scraps_" + pid, 0))


func pattern_need(pid: String) -> int:
	return int(Data.pattern(pid).get("scraps", 0))


func pattern_unlocked(pid: String) -> bool:
	return pid == "" or pid == "tron" or (not Data.pattern(pid).is_empty() and scraps(pid) >= pattern_need(pid))


## Họa tiết kế tiếp chưa mở: {id, name, count, need}, hoặc {} nếu đã mở hết.
func pattern_in_progress() -> Dictionary:
	for p: Dictionary in Data.patterns:
		var pid := str(p.get("id", ""))
		if not pattern_unlocked(pid):
			return {"id": pid, "name": str(p.get("name", pid)), "count": scraps(pid), "need": pattern_need(pid)}
	return {}


## Thêm 1 mảnh vải hiếm cho họa tiết kế tiếp. Trả {id, name, count, need, opened} hoặc {} nếu đã mở hết.
func add_scrap() -> Dictionary:
	var p := pattern_in_progress()
	if p.is_empty():
		return {}
	var pid := str(p["id"])
	corner_state["scraps_" + pid] = scraps(pid) + 1
	_commit()
	return {"id": pid, "name": p["name"], "count": scraps(pid), "need": pattern_need(pid), "opened": pattern_unlocked(pid)}


## Thông số tấm chăn thứ k (0, 1, 2...) của Ghép mảnh vải: {w, h, max_size, rotate, seconds}.
func quilt_params(k: int) -> Dictionary:
	var c := corner_cfg("ghep_vai")
	var sizes: Array = c.get("sizes", [[4, 4, 4]])
	var s: Array = sizes[mini(k, sizes.size() - 1)]
	var cells := int(s[0]) * int(s[1])
	var factor := maxf(1.0 - float(c.get("time_step", 0.06)) * k, float(c.get("time_min", 0.55)))
	return {
		"w": int(s[0]), "h": int(s[1]), "max_size": int(s[2]),
		"rotate": k >= int(c.get("rotate_from", 2)),
		"max_pieces": int(c.get("max_pieces", 10)),
		"seconds": float(c.get("seconds_per_cell", 2.6)) * cells * factor,
	}


## Bàn thứ k (0, 1, 2...) của Tìm đồ thất lạc: số món cần tìm, số đồ bày lẫn, cỡ đồ (so với item_px) và số giây.
func clutter_params(k: int) -> Dictionary:
	var c := corner_cfg("tim_do")
	var targets := mini(int(c.get("targets_start", 5)) + int(c.get("targets_step", 1)) * k, int(c.get("targets_max", 10)))
	var factor := maxf(1.0 - float(c.get("time_step", 0.06)) * k, float(c.get("time_min", 0.6)))
	return {
		"targets": targets,
		"decoys": mini(int(c.get("decoys_start", 14)) + int(c.get("decoys_step", 4)) * k, int(c.get("decoys_max", 40))),
		"size": maxf(1.0 - float(c.get("size_step", 0.05)) * k, float(c.get("size_min", 0.7))),
		"seconds": float(c.get("seconds_per_target", 9)) * targets * factor,
	}


## Phiếu làm lại (từ Tìm đồ thất lạc): bước may chưa đạt thì làm lại không cần xem quảng cáo.
func retry_tickets() -> int:
	return int(corner_state.get("retry_tickets", 0))


## Cộng (hoặc trừ, n âm) phiếu làm lại, không quá ticket_cap. Trả số thật sự thay đổi.
func add_retry_tickets(n: int) -> int:
	var cap := int(corner_cfg("tim_do").get("ticket_cap", 5))
	var before := retry_tickets()
	corner_state["retry_tickets"] = clampi(before + n, 0, cap)
	_commit()
	return retry_tickets() - before


## Tổng số vòng cườm đã đính (Đính hạt cườm), để nhận Rèm hạt cườm ở màn Trang trí.
func bracelets_total() -> int:
	return int(corner_state.get("bracelets_total", 0))


func add_bracelets(n: int) -> void:
	corner_state["bracelets_total"] = bracelets_total() + maxi(n, 0)
	_commit()


## LƯỢT CHƠI MỖI NGÀY ở các trò nhỏ (data/corner.json, mục "luot_choi"). Lưu trong corner_state["plays"]:
## {"date": "YYYY-MM-DD", "used": {trò: số lượt đã chơi}, "ad": {trò: số lượt thêm nhờ quảng cáo}}.
## Chỉ giới hạn ở bản Android chưa mua Trọn bộ (Ads.no_ads()). Kiểm tra đặt force_play_limit để bật ở máy khác.
var force_play_limit := false
const UNLIMITED := 999


func plays_limited() -> bool:
	if Ads.no_ads():
		return false
	return force_play_limit or (OS.has_feature("android") and not Portal.on_crazygames())


func _plays_today() -> Dictionary:
	var today := Time.get_date_string_from_system()
	var p: Variant = corner_state.get("plays", {})
	if not (p is Dictionary) or str((p as Dictionary).get("date", "")) != today:
		p = {"date": today, "used": {}, "ad": {}}
		corner_state["plays"] = p
	return p


## Số lượt còn chơi được hôm nay ở trò id (UNLIMITED khi không giới hạn).
func plays_left(id: String) -> int:
	if not plays_limited():
		return UNLIMITED
	var p := _plays_today()
	var total := int(corner_cfg("luot_choi").get("free_per_day", 3)) + int((p["ad"] as Dictionary).get(id, 0))
	return maxi(total - int((p["used"] as Dictionary).get(id, 0)), 0)


## Dùng một lượt khi bắt đầu chơi. Trả false nếu hết lượt (không trừ gì).
func use_play(id: String) -> bool:
	if not plays_limited():
		return true
	if plays_left(id) <= 0:
		return false
	var used: Dictionary = _plays_today()["used"]
	used[id] = int(used.get(id, 0)) + 1
	_commit()
	return true


## Còn được xem quảng cáo thêm lượt mấy lần hôm nay ở trò id.
func ad_plays_left(id: String) -> int:
	var ad: Dictionary = _plays_today()["ad"]
	return maxi(int(corner_cfg("luot_choi").get("ad_plays_per_day", 5)) - int(ad.get(id, 0)), 0)


## Xem quảng cáo xong: thêm 1 lượt cho trò id. Trả false nếu hôm nay đã thêm đủ.
func add_ad_play(id: String) -> bool:
	if ad_plays_left(id) <= 0:
		return false
	var ad: Dictionary = _plays_today()["ad"]
	ad[id] = int(ad.get(id, 0)) + 1
	_commit()
	return true


## Tổng số hộp quà đã gói (Gói quà), để nhận Chồng hộp quà ở màn Trang trí.
func gifts_total() -> int:
	return int(corner_state.get("gifts_total", 0))


func add_gifts(n: int) -> void:
	corner_state["gifts_total"] = gifts_total() + maxi(n, 0)
	_commit()


## Cúc đẹp (từ Ghép cúc áo) đang giữ: mỗi chiếc làm đơn may sau đó được trả thêm.
func fancy_buttons() -> int:
	return int(corner_state.get("fancy_buttons", 0))


## Tổng số cúc đẹp đã từng gom (để nhận Lọ cúc đẹp ở màn Trang trí).
func buttons_total() -> int:
	return int(corner_state.get("buttons_total", 0))


## Cộng cúc đẹp, không quá mức giữ tối đa. Trả số thật sự được cộng (tổng đã gom vẫn tính đủ n).
func add_fancy_buttons(n: int) -> int:
	var cap := int(corner_cfg("ghep_cuc").get("fancy_cap", 10))
	var before := fancy_buttons()
	corner_state["fancy_buttons"] = clampi(before + n, 0, cap)
	corner_state["buttons_total"] = buttons_total() + maxi(n, 0)
	_commit()
	return fancy_buttons() - before


## Khách thứ k (0, 1, 2...) của Ghép cúc áo: {"targets": {loại cúc: số cần}, "moves": số nước}.
## Loại cúc được chọn bằng rng để mỗi lượt khác nhau.
func button_order(k: int, rng: RandomNumberGenerator) -> Dictionary:
	var c := corner_cfg("ghep_cuc")
	var orders: Array = c.get("orders", [[2, 10, 14]])
	var o: Array = orders[mini(k, orders.size() - 1)]
	var count := int(o[1])
	if k >= orders.size():
		count = mini(count + int(c.get("count_step", 1)) * (k - orders.size() + 1), int(c.get("count_max", 20)))
	var pool: Array = range(int(c.get("kinds", 6)))
	var targets := {}
	for i in mini(int(o[0]), pool.size()):
		var kind: int = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		targets[kind] = count
	return {"targets": targets, "moves": int(o[2])}


# ---------- Nâng cấp ----------

func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_max_level(id: String) -> int:
	var costs: Array = Data.upgrade(id).get("costs", [])
	return costs.size()


## Hiệu quả của nâng cấp ở cấp hiện tại (đọc từ "values" trong upgrades.json).
func upgrade_value(id: String) -> float:
	var values: Array = Data.upgrade(id).get("values", [0])
	if values.is_empty():
		return 0.0
	var lv := clampi(upgrade_level(id), 0, values.size() - 1)
	return float(values[lv])


## Giá lên cấp tiếp theo, -1 nếu đã tối đa.
func upgrade_cost(id: String) -> int:
	var costs: Array = Data.upgrade(id).get("costs", [])
	var lv := upgrade_level(id)
	if lv >= costs.size():
		return -1
	return int(costs[lv])


func buy_upgrade(id: String) -> bool:
	var cost := upgrade_cost(id)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	upgrades[id] = upgrade_level(id) + 1
	upgrade_bought.emit(id)
	_commit()
	return true


## Cộng xu thưởng (chương truyện, việc hôm nay). Không tính vào xu kiếm được trong ngày.
func add_reward_coins(amount: int) -> void:
	coins += amount
	_commit()


## Cộng (số dương) hoặc trừ (số âm) xu từ các mini-game ngoài tiệm, ví dụ Kệ chỉ. Không xuống dưới 0.
func change_coins(delta: int) -> void:
	coins = maxi(coins + delta, 0)
	_commit()


# ---------- Màu hiếm (cuộn chỉ từ Kệ chỉ) ----------

func rare_cfg() -> Dictionary:
	return Data.rare_colors


func rare_need() -> int:
	return int(rare_cfg().get("spools", 4))


func rare_spools(color_id: String) -> int:
	return int(rare_spools_state.get(color_id, 0))


func color_unlocked(color_id: String) -> bool:
	var c: Dictionary = Data.color(color_id)
	return not bool(c.get("rare", false)) or rare_spools(color_id) >= rare_need()


## Thắng một màn Kệ chỉ: thêm một cuộn cho màu hiếm đầu tiên chưa mở.
## Trả {id, name, count, need, opened (vừa mở màu)}, hoặc {} nếu đã mở hết. Tự lưu.
func add_rare_spool() -> Dictionary:
	for c: Dictionary in Data.colors:
		var cid := str(c.get("id", ""))
		if not bool(c.get("rare", false)) or color_unlocked(cid):
			continue
		rare_spools_state[cid] = rare_spools(cid) + 1
		save()
		return {"id": cid, "name": str(c.get("name", cid)), "count": rare_spools(cid), "need": rare_need(), "opened": color_unlocked(cid)}
	return {}


## Màu hiếm đang gom (chưa thêm cuộn): {id, name, count, need}, hoặc {} nếu đã mở hết.
func rare_in_progress() -> Dictionary:
	for c: Dictionary in Data.colors:
		var cid := str(c.get("id", ""))
		if bool(c.get("rare", false)) and not color_unlocked(cid):
			return {"id": cid, "name": str(c.get("name", cid)), "count": rare_spools(cid), "need": rare_need()}
	return {}


## Đơn màu hiếm (khi đã mở ít nhất một màu hiếm), hoặc {}.
func pick_rare_request() -> Dictionary:
	var cfg := rare_cfg()
	if randf() >= float(cfg.get("chance", 0.0)):
		return {}
	var list: Array = (cfg.get("requests", []) as Array).filter(func(r: Dictionary) -> bool:
		return color_unlocked(str(r.get("color", ""))) and request_fabric_ok(r))
	if list.is_empty():
		return {}
	var req: Dictionary = (list.pick_random() as Dictionary).duplicate()
	req["rare"] = true
	req["bonus"] = int(cfg.get("bonus", 25))
	return req


func fabric_unlocked(fabric_id: String) -> bool:
	var need: String = str(Data.fabric(fabric_id).get("unlock_upgrade", ""))
	return need == "" or upgrade_level(need) > 0


# ---------- Trang trí tiệm ----------

func decor_owned(id: String) -> bool:
	return (decor_state.get("owned", []) as Array).has(id)


func decor_shown(id: String) -> bool:
	return (decor_state.get("shown", []) as Array).has(id)


## Danh sách id đồ trang trí đang bày.
func shown_decor() -> Array:
	return (decor_state.get("shown", []) as Array).duplicate()


## Đồ cần gom đủ cúc đẹp (need_buttons), vòng cườm (need_bracelets) hay hộp quà (need_gifts) thì đã đủ chưa. Đồ thường luôn true.
func decor_ready(id: String) -> bool:
	var item := Data.decor_item(id)
	return buttons_total() >= int(item.get("need_buttons", 0)) and bracelets_total() >= int(item.get("need_bracelets", 0)) \
			and gifts_total() >= int(item.get("need_gifts", 0))


## Mua đồ trang trí: trừ xu, bày luôn. Trả về false nếu đã có hoặc không đủ xu.
func buy_decor(id: String) -> bool:
	var item := Data.decor_item(id)
	var price := int(item.get("price", 0))
	if item.is_empty() or decor_owned(id) or coins < price or not decor_ready(id):
		return false
	coins -= price
	var owned: Array = decor_state.get("owned", [])
	owned.append(id)
	decor_state["owned"] = owned
	var shown: Array = decor_state.get("shown", [])
	shown.append(id)
	decor_state["shown"] = shown
	_commit()
	return true


## Bày ra / cất đi đồ đã mua.
func toggle_decor(id: String) -> void:
	if not decor_owned(id):
		return
	var shown: Array = decor_state.get("shown", [])
	if shown.has(id):
		shown.erase(id)
	else:
		shown.append(id)
	decor_state["shown"] = shown
	_commit()


# ---------- Ngày & khách ----------

func unlocked_customers() -> Array:
	var list: Array = []
	for c: Dictionary in Data.customers:
		if customer_unlocked(c):
			list.append(c)
	return list


## Khách đã ghé tiệm được chưa: đủ ngày (unlock_day) và, nếu có unlock_chapter, đã tới chương đó.
func customer_unlocked(c: Dictionary) -> bool:
	if int(c.get("unlock_day", 1)) > day:
		return false
	var need_chapter := int(c.get("unlock_chapter", 0))
	return need_chapter <= 0 or Story.chapter_index() + 1 >= need_chapter


## Khách mới sẽ mở vào ngày mai (để báo trong tổng kết ngày).
## Khách mở theo chương thì do truyện giới thiệu, không báo ở đây.
func customers_unlocking_on(target_day: int) -> Array:
	var list: Array = []
	for c: Dictionary in Data.customers:
		if int(c.get("unlock_day", 1)) == target_day and int(c.get("unlock_chapter", 0)) <= 0:
			list.append(c)
	return list


func day_finished() -> bool:
	return served_today >= CUSTOMERS_PER_DAY


func start_new_day() -> void:
	day += 1
	served_today = 0
	day_coins = 0
	day_stars = 0
	order = {}
	_commit()


## Cấp yêu cầu cao nhất được ra vào một ngày (1 = nói rõ, 2–3 = có gợi ý).
func max_request_level(on_day: int = -1) -> int:
	var d := day if on_day < 0 else on_day
	var best := 1
	for lv: Dictionary in Data.request_levels:
		if int(lv.get("from_day", 1)) <= d:
			best = maxi(best, int(lv.get("level", 1)))
	return best


## Các id khách chấp nhận cho key ("garment"/"fabric"/"color"). Mảng rỗng = gì cũng được.
static func request_options(req: Dictionary, key: String) -> Array:
	var v: Variant = req.get(key, "*")
	if v is Array:
		return (v as Array).map(func(x: Variant) -> String: return str(x))
	if str(v) == "*" or str(v) == "":
		return []
	return [str(v)]


static func request_accepts(req: Dictionary, key: String, id: String) -> bool:
	var opts := request_options(req, key)
	return opts.is_empty() or opts.has(id)


func request_fabric_ok(req: Dictionary) -> bool:
	var opts := request_options(req, "fabric")
	if opts.is_empty():
		return true
	for f: String in opts:
		if fabric_unlocked(f):
			return true
	return false


## Tạo đơn mới: chọn ngẫu nhiên một khách đã mở và một yêu cầu hợp với ngày hôm nay
## (cấp gợi ý đã mở, vải đã có).
func new_order() -> Dictionary:
	var featured: Dictionary = Story.featured_pick()
	if not featured.is_empty() and not Data.customer(str(featured.get("customer", ""))).is_empty():
		return _new_featured_order(featured)
	var pool := unlocked_customers()
	if pool.is_empty():
		pool = Data.customers.duplicate()
	if pool.size() > 1:
		pool = pool.filter(func(c: Dictionary) -> bool: return str(c.get("id", "")) != _last_customer)
	var cust: Dictionary = pool.pick_random()
	# Khách quen đủ 2 tim thỉnh thoảng đặt đơn đặc biệt (data/friends.json).
	var special: Dictionary = Friends.pick_special(str(cust.get("id", "")))
	if not special.is_empty():
		_last_customer = str(cust.get("id", ""))
		order = {"customer": _last_customer, "request": special, "choice": {}, "scores": {}}
		return order
	# Trong sự kiện Tết, khách thỉnh thoảng đặt đơn Tết (data/events.json).
	var event_req: Dictionary = Events.pick_request(str(cust.get("id", "")))
	if not event_req.is_empty():
		_last_customer = str(cust.get("id", ""))
		order = {"customer": _last_customer, "request": event_req, "choice": {}, "scores": {}}
		return order
	# Đã mở màu hiếm thì khách thỉnh thoảng đặt đồ màu đó (data/garments.json, rare_colors).
	var rare_req := pick_rare_request()
	if not rare_req.is_empty():
		_last_customer = str(cust.get("id", ""))
		order = {"customer": _last_customer, "request": rare_req, "choice": {}, "scores": {}}
		return order
	var requests: Array = cust.get("requests", [])
	var max_lv := max_request_level()
	var ok_requests: Array = requests.filter(func(r: Dictionary) -> bool: return int(r.get("level", 1)) <= max_lv and request_fabric_ok(r))
	if ok_requests.is_empty():
		ok_requests = requests.filter(func(r: Dictionary) -> bool: return request_fabric_ok(r))
	if ok_requests.is_empty():
		ok_requests = requests
	_last_customer = str(cust.get("id", ""))
	order = {
		"customer": _last_customer,
		"request": ok_requests.pick_random(),
		"choice": {},
		"scores": {},
		"rush": _roll_rush(),
	}
	return order


## Đơn của khách chính trong chương truyện (featured trong data/story.json).
## Có garment thì chọn yêu cầu đặt đúng loại đồ đó.
func _new_featured_order(featured: Dictionary) -> Dictionary:
	var cust: Dictionary = Data.customer(str(featured.get("customer", "")))
	var requests: Array = cust.get("requests", [])
	var want := str(featured.get("garment", ""))
	if want != "":
		var same: Array = requests.filter(func(r: Dictionary) -> bool: return request_options(r, "garment").has(want))
		if not same.is_empty():
			requests = same
	var max_lv := max_request_level()
	var ok_requests: Array = requests.filter(func(r: Dictionary) -> bool: return int(r.get("level", 1)) <= max_lv and request_fabric_ok(r))
	if ok_requests.is_empty():
		ok_requests = requests.filter(func(r: Dictionary) -> bool: return request_fabric_ok(r))
	if ok_requests.is_empty():
		ok_requests = requests
	_last_customer = str(cust.get("id", ""))
	order = {
		"customer": _last_customer,
		"request": ok_requests.pick_random(),
		"choice": {},
		"scores": {},
	}
	return order


func has_open_order() -> bool:
	return not order.is_empty() and not order.has("result")


func set_choice(garment_id: String, fabric_id: String, color_id: String, pattern_id: String = "tron") -> void:
	order["choice"] = {"garment": garment_id, "fabric": fabric_id, "color": color_id, "pattern": pattern_id}
	order["scores"] = {}


## score < 0 nghĩa là bỏ qua mini-game này.
func set_minigame_score(id: String, score: int) -> void:
	var scores: Dictionary = order.get("scores", {})
	scores[id] = score
	order["scores"] = scores


## Số lựa chọn đúng (0..3) quy ra điểm 0..100.
func choice_score() -> int:
	var req: Dictionary = order.get("request", {})
	var choice: Dictionary = order.get("choice", {})
	var right := 0
	for key: String in ["garment", "fabric", "color"]:
		if request_accepts(req, key, str(choice.get(key, "-"))):
			right += 1
	return roundi(right * 100.0 / 3.0)


## Chấm điểm đơn hiện tại, cộng xu/sao, lưu. Gọi nhiều lần vẫn chỉ tính một lần.
func finish_order() -> Dictionary:
	if order.has("result"):
		return order["result"]
	var req: Dictionary = order.get("request", {})
	var choice: Dictionary = order.get("choice", {})
	var scores: Dictionary = order.get("scores", {})

	var cs := choice_score()
	var mini_total := 0.0
	var skipped := false
	for id: String in MINIGAMES:
		var s := int(scores.get(id, -1))
		if s < 0:
			skipped = true
			s = SKIPPED_SCORE
		mini_total += s
	var final_score := roundi(0.4 * cs + 0.2 * mini_total)
	var got := 1
	if final_score >= 85:
		got = 3
	elif final_score >= 60:
		got = 2
	if skipped:
		got = mini(got, 2)
	# Làm quá ẩu thì khách bỏ về: không sao, không xu (xin may lại được một lần bằng quảng cáo).
	var left := strict() and final_score < int(diff("leave_score", 40))
	if left:
		got = 0

	var garment_opts := request_options(req, "garment")
	var priced := str(choice.get("garment", ""))
	if not garment_opts.is_empty() and not garment_opts.has(priced):
		priced = str(garment_opts[0])
	var price := float(Data.garment(priced).get("price", 40))
	var mult: float = [0.0, 0.5, 0.8, 1.0][got]
	var bonus := 1.0 + upgrade_value("guong_vang")
	if str(choice.get("fabric", "")) == "lua":
		bonus += upgrade_value("ke_vai_lua")
	var earned := 0 if left else roundi(price * mult * bonus + upgrade_value("bien_hieu"))
	# Đơn gấp: thưởng thêm một phần tiền công khi được từ 2 sao.
	var rush_bonus := 0
	if is_rush() and got >= 2:
		rush_bonus = roundi(price * float(diff_group("rush").get("bonus", 0.5)))
	earned += rush_bonus
	# Đơn đặc biệt của khách quen và đơn Tết: thưởng thêm khi được từ 2 sao.
	var has_bonus := bool(req.get("special", false)) or bool(req.get("event", false)) or bool(req.get("rare", false))
	var special_bonus := int(req.get("bonus", 0)) if has_bonus and got >= 2 else 0
	earned += special_bonus
	# Đồ phẳng phiu (ủi ở Góc trò chơi): khách trả thêm một phần tiền công.
	var flat_bonus := 0
	if not left and flat_items() > 0:
		flat_bonus = roundi(price * mult * float(corner_cfg("ui_do").get("flat_bonus", 0.2)))
		corner_state["flat"] = flat_items() - 1
	earned += flat_bonus
	# Đồ có họa tiết (mở ở Ghép mảnh vải): khách trả thêm khi được từ 2 sao.
	var pattern_bonus := 0
	if not left and got >= 2 and not str(choice.get("pattern", "tron")) in ["", "tron"]:
		pattern_bonus = roundi(price * mult * Data.pattern_bonus)
	earned += pattern_bonus
	# Cúc đẹp (gom ở Ghép cúc áo): khách trả thêm một phần tiền công.
	var button_bonus := 0
	if not left and fancy_buttons() > 0:
		button_bonus = roundi(price * mult * float(corner_cfg("ghep_cuc").get("fancy_bonus", 0.15)))
		corner_state["fancy_buttons"] = fancy_buttons() - 1
	earned += button_bonus
	# Chuỗi đơn 3 sao liên tiếp.
	combo = combo + 1 if got == 3 else 0
	var streak_bonus := combo_bonus(combo)
	earned += streak_bonus

	coins += earned
	stars += got
	day_coins += earned
	day_stars += got
	served_today += 1
	var cid := str(order.get("customer", ""))
	if left:
		var gone := {"score": final_score, "stars": 0, "coins": 0, "skipped": skipped, "choice_score": cs, "special_bonus": 0, "event": bool(req.get("event", false)), "left": true, "rush_bonus": 0, "combo": 0, "combo_bonus": 0}
		order["result"] = gone
		_commit()
		return gone
	total_served += 1
	for g: Dictionary in Data.shop_info.get("game_unlock", []):
		if int(g.get("at", 0)) == total_served and not Ads.no_ads():
			new_games.append(str(g.get("name", "")))
	if not served.has(cid):
		served.append(cid)
	var gid := str(choice.get("garment", ""))
	if gid != "" and not made_garments.has(gid):
		made_garments.append(gid)
	if got == 3:
		three_star_count += 1
	var coupon: Dictionary = Data.shop_info.get("coupon", {})
	if not coupon_unlocked and three_star_count >= int(coupon.get("unlock_three_star", 5)):
		coupon_unlocked = true
		coupon_popup_pending = true

	var result := {"score": final_score, "stars": got, "coins": earned, "skipped": skipped, "choice_score": cs, "special_bonus": special_bonus, "event": bool(req.get("event", false)), "rare": bool(req.get("rare", false)), "left": false, "rush_bonus": rush_bonus, "combo": combo, "combo_bonus": streak_bonus, "flat_bonus": flat_bonus, "pattern_bonus": pattern_bonus, "button_bonus": button_bonus}
	order["result"] = result
	order_finished.emit({
		"customer": cid, "garment": gid, "stars": got, "coins": earned,
		"perfect": cs >= 100, "garment_right": request_accepts(req, "garment", gid),
		"scores": scores.duplicate(),
	})
	_commit()
	return result


func clear_order() -> void:
	order = {}


## Khách bỏ về thì được xin may lại một lần (sau khi xem quảng cáo): bỏ kết quả, chấm lại từ bước Đo.
func can_redo_order() -> bool:
	var result: Dictionary = order.get("result", {})
	return bool(result.get("left", false)) and not bool(order.get("redo_used", false))


func redo_order() -> bool:
	if not can_redo_order():
		return false
	order.erase("result")
	order["scores"] = {}
	order["redo_used"] = true
	served_today = maxi(served_today - 1, 0)
	_commit()
	return true


func mark_coupon_seen() -> void:
	coupon_popup_pending = false
	_commit()


## Tham số độ khó cho mini-game, lấy theo nâng cấp và ngày.
func minigame_params() -> Dictionary:
	var cid := str(order.get("customer", "bin"))
	var c: Dictionary = Data.customer(cid)
	var choice: Dictionary = order.get("choice", {})
	var g: Dictionary = Data.garment(str(choice.get("garment", "")))
	var f: Dictionary = Data.fabric(str(choice.get("fabric", "")))
	var sew: Dictionary = f.get("sew", {})
	var days := mini(day - 1, int(diff("speed_max_days", 20)))
	var speed := 1.0 + days * diff("speed_per_day", 0.035)
	var zone := upgrade_value("thuoc_day") * maxf(1.0 - days * diff("zone_shrink_per_day", 0.0125), diff("zone_min_factor", 0.72))
	var sew_speed := upgrade_value("may_moi") * float(sew.get("speed", 1.0)) * (1.0 + days * diff("sew_speed_per_day", 0.015))
	var tolerance := float(sew.get("tolerance", 55.0))
	# Cuộn chỉ mới (từ Xâu kim): dùng một cuộn cho cả đơn, đường may dễ giữ hơn.
	if not order.is_empty() and not order.has("spool_used") and spools() > 0:
		order["spool_used"] = true
		corner_state["spools"] = spools() - 1
		save()
	var fresh_thread := bool(order.get("spool_used", false))
	if fresh_thread:
		tolerance *= float(corner_cfg("xau_kim").get("spool_tolerance", 1.15))
	# Kéo vàng, kim vàng (từ Thử thách May và Cắt): mỗi món dùng cho một đơn.
	for kind: String in ["scissors", "needle"]:
		if not order.is_empty() and not order.has("gold_" + kind) and golds(kind) > 0:
			order["gold_" + kind] = true
			corner_state["gold_" + kind] = golds(kind) - 1
			save()
	var gold_scissors := bool(order.get("gold_scissors", false))
	var gold_needle := bool(order.get("gold_needle", false))
	if gold_needle:
		tolerance *= float(corner_cfg("thu_thach").get("needle_tolerance", 1.2))
	var time_factor := 1.0
	if is_rush():
		time_factor *= float(diff_group("rush").get("time_factor", 0.75))
	if relaxed:
		var rx := diff_group("relaxed")
		speed *= float(rx.get("speed", 0.8))
		sew_speed *= float(rx.get("speed", 0.8))
		zone *= float(rx.get("zone", 1.4))
		tolerance *= float(rx.get("zone", 1.4))
		time_factor *= float(rx.get("time", 1.25))
	return {
		"cat_id": cid,
		"fur": str(c.get("fur", "#f4a259")),
		"fabric_color": "#" + Data.color_value(str(choice.get("color", "hong"))).to_html(false),
		"zone_width": zone,
		"speed": speed,
		"sew_speed": sew_speed,
		"sew_tolerance": tolerance,
		"time_factor": time_factor,
		"cut_shape": Data.cut_shapes.get(str(g.get("shape", "shirt")), []),
		"measure_parts": g.get("measure", []),
		"fresh_thread": fresh_thread,
		"gold_needle": gold_needle,
		"cut_slack": float(corner_cfg("thu_thach").get("cut_slack", 12.0)) if gold_scissors else 0.0,
	}


## Đơn mẫu để chạy thử riêng một màn (F6) khi chưa có đơn thật.
func ensure_demo_order() -> void:
	if not order.is_empty():
		return
	new_order()
	var req: Dictionary = order["request"]
	var pick := func(key: String, fallback: String) -> String:
		var opts := request_options(req, key)
		return fallback if opts.is_empty() else str(opts[0])
	set_choice(pick.call("garment", "vest"), pick.call("fabric", "cotton"), pick.call("color", "trang"))
	for id: String in MINIGAMES:
		set_minigame_score(id, 90)
