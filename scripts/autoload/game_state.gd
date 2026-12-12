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
## Tiến trình cốt truyện, do autoload Story đọc/ghi (xem scripts/autoload/story.gd).
var story_state: Dictionary = {}
## Việc hôm nay, do autoload Daily đọc/ghi (xem scripts/autoload/daily.gd).
var daily_state: Dictionary = {}
## Sổ khách quen, do autoload Friends đọc/ghi (xem scripts/autoload/friends.gd).
var friends_state: Dictionary = {}
## Đồ trang trí: owned (đã mua), shown (đang bày). Xem data/decor.json.
var decor_state: Dictionary = {}
## Sự kiện theo ngày (Tết): lixi_day = ngày đã nhận lì xì gần nhất. Do autoload Events đọc/ghi.
var event_state: Dictionary = {}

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
	var saved_friends: Variant = d.get("friends", {})
	friends_state = saved_friends if saved_friends is Dictionary else {}
	var saved_decor: Variant = d.get("decor", {})
	decor_state = saved_decor if saved_decor is Dictionary else {}
	var saved_event: Variant = d.get("event", {})
	event_state = saved_event if saved_event is Dictionary else {}


func _to_dict() -> Dictionary:
	return {
		"coins": coins, "stars": stars, "day": day,
		"served_today": served_today, "day_coins": day_coins, "day_stars": day_stars,
		"upgrades": upgrades, "served": served, "total_served": total_served,
		"three_star_count": three_star_count, "made_garments": made_garments,
		"coupon_unlocked": coupon_unlocked, "coupon_popup_pending": coupon_popup_pending,
		"music_on": music_on, "sfx_on": sfx_on,
		"tutorial_done": tutorial_done,
		"story": story_state, "daily": daily_state, "friends": friends_state,
		"decor": decor_state, "event": event_state,
	}


func _commit() -> void:
	save()
	changed.emit()


func reset_all() -> void:
	var keep_music := music_on
	var keep_sfx := sfx_on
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
	tutorial_done = false
	tutorial_seen = []
	order = {}
	story_state = {}
	daily_state = {}
	friends_state = {}
	decor_state = {}
	event_state = {}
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


# ---------- Hướng dẫn lượt đầu ----------

## Bước hướng dẫn này có cần hiện không (chưa xem hết hướng dẫn và chưa hiện bước này).
func tutorial_wants(step_id: String) -> bool:
	return not tutorial_done and not tutorial_seen.has(step_id)


func tutorial_mark_seen(step_id: String) -> void:
	if not tutorial_seen.has(step_id):
		tutorial_seen.append(step_id)


func finish_tutorial() -> void:
	tutorial_done = true
	_commit()


## Nút "Xem lại hướng dẫn" trong Cài đặt.
func restart_tutorial() -> void:
	tutorial_done = false
	tutorial_seen = []
	_commit()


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


## Mua đồ trang trí: trừ xu, bày luôn. Trả về false nếu đã có hoặc không đủ xu.
func buy_decor(id: String) -> bool:
	var item := Data.decor_item(id)
	var price := int(item.get("price", 0))
	if item.is_empty() or decor_owned(id) or coins < price:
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


func set_choice(garment_id: String, fabric_id: String, color_id: String) -> void:
	order["choice"] = {"garment": garment_id, "fabric": fabric_id, "color": color_id}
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

	var garment_opts := request_options(req, "garment")
	var priced := str(choice.get("garment", ""))
	if not garment_opts.is_empty() and not garment_opts.has(priced):
		priced = str(garment_opts[0])
	var price := float(Data.garment(priced).get("price", 40))
	var mult: float = [0.0, 0.5, 0.8, 1.0][got]
	var bonus := 1.0 + upgrade_value("guong_vang")
	if str(choice.get("fabric", "")) == "lua":
		bonus += upgrade_value("ke_vai_lua")
	var earned := roundi(price * mult * bonus + upgrade_value("bien_hieu"))
	# Đơn đặc biệt của khách quen và đơn Tết: thưởng thêm khi được từ 2 sao.
	var has_bonus := bool(req.get("special", false)) or bool(req.get("event", false))
	var special_bonus := int(req.get("bonus", 0)) if has_bonus and got >= 2 else 0
	earned += special_bonus

	coins += earned
	stars += got
	day_coins += earned
	day_stars += got
	served_today += 1
	total_served += 1
	var cid := str(order.get("customer", ""))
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

	var result := {"score": final_score, "stars": got, "coins": earned, "skipped": skipped, "choice_score": cs, "special_bonus": special_bonus, "event": bool(req.get("event", false))}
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


func mark_coupon_seen() -> void:
	coupon_popup_pending = false
	_commit()


## Tham số độ khó cho mini-game, lấy theo nâng cấp và ngày.
func minigame_params() -> Dictionary:
	var cid := str(order.get("customer", "bin"))
	var c: Dictionary = Data.customer(cid)
	var choice: Dictionary = order.get("choice", {})
	return {
		"cat_id": cid,
		"fur": str(c.get("fur", "#f4a259")),
		"fabric_color": "#" + Data.color_value(str(choice.get("color", "hong"))).to_html(false),
		"zone_width": upgrade_value("thuoc_day"),
		"speed": 1.0 + mini(day - 1, 10) * 0.04,
		"sew_speed": upgrade_value("may_moi"),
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
