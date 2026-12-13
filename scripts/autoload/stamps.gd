extends Node
## Thẻ tích dấu hàng tuần (data/stamps.json). Trạng thái ở GameState.stamps_state:
## {"week": ngày thứ Hai của tuần, "count": số dấu, "claimed": [mốc đã nhận], "day": ngày đóng dấu gần nhất, "day_count": số dấu hôm đó, "cards": số thẻ đã đầy}.

signal updated
## Vừa đóng dấu (để hiện thông báo nhỏ): số dấu thêm, lý do.
signal stamped(added: int, text: String)

var cfg: Dictionary = {}
## Ngày giả khi kiểm tra ("YYYY-MM-DD"). "" = ngày thật.
var fake_today: String = ""


func _ready() -> void:
	cfg = Data._load("res://data/stamps.json")
	GameState.order_finished.connect(func(info: Dictionary) -> void:
		if int(info.get("stars", 0)) >= 3:
			add("three_star"))
	Visitors.visited.connect(func(_id: String, _first: bool) -> void: add("visitor"))


func today() -> String:
	return fake_today if fake_today != "" else Time.get_date_string_from_system()


## Ngày thứ Hai của tuần chứa date.
static func week_of(date: String) -> String:
	var unix := Time.get_unix_time_from_datetime_string(date + "T12:00:00")
	var wd := int(Time.get_datetime_dict_from_unix_time(unix).get("weekday", 1))  # 0 = Chủ nhật
	var back := (wd + 6) % 7
	return Time.get_date_string_from_unix_time(unix - back * 86400)


## Ngày còn lại tới hết tuần (tính cả hôm nay).
func days_left() -> int:
	var unix := Time.get_unix_time_from_datetime_string(today() + "T12:00:00")
	var wd := int(Time.get_datetime_dict_from_unix_time(unix).get("weekday", 1))
	return 7 - (wd + 6) % 7


func _st() -> Dictionary:
	var st := GameState.stamps_state
	var week := week_of(today())
	if str(st.get("week", "")) != week:
		var cards := int(st.get("cards", 0))
		st.clear()
		st["week"] = week
		st["count"] = 0
		st["claimed"] = []
		st["cards"] = cards
	return st


func slots() -> int:
	return int(cfg.get("slots", 12))


func count() -> int:
	return int(_st().get("count", 0))


func per_day() -> int:
	return int(cfg.get("per_day", 4))


func today_count() -> int:
	var st := _st()
	return int(st.get("day_count", 0)) if str(st.get("day", "")) == today() else 0


func rewards() -> Array:
	return cfg.get("rewards", [])


func sources() -> Dictionary:
	return cfg.get("sources", {})


func claimed(at: int) -> bool:
	return (_st().get("claimed", []) as Array).has(at)


## Mốc đủ dấu mà chưa nhận.
func ready_count() -> int:
	var n := 0
	for r: Dictionary in rewards():
		var at := int(r.get("at", 0))
		if count() >= at and not claimed(at):
			n += 1
	return n


## Đóng dấu cho một việc (khoá trong sources). Trả về số dấu thật sự thêm (0 nếu hôm nay đã đủ hoặc thẻ đầy).
func add(source: String) -> int:
	if not GameState.tutorial_done:
		return 0
	var src: Dictionary = sources().get(source, {})
	if src.is_empty():
		return 0
	var st := _st()
	if str(st.get("day", "")) != today():
		st["day"] = today()
		st["day_count"] = 0
	var room := mini(per_day() - int(st.get("day_count", 0)), slots() - int(st.get("count", 0)))
	var added := mini(int(src.get("stamps", 1)), room)
	if added <= 0:
		return 0
	st["count"] = int(st.get("count", 0)) + added
	st["day_count"] = int(st.get("day_count", 0)) + added
	if int(st["count"]) >= slots():
		st["cards"] = int(st.get("cards", 0)) + 1
	GameState.save()
	stamped.emit(added, str(src.get("text", "")))
	updated.emit()
	return added


## Nhận quà ở mốc at. Trả về {coins, retry}, {} nếu chưa được nhận.
func claim(at: int) -> Dictionary:
	if count() < at or claimed(at):
		return {}
	for r: Dictionary in rewards():
		if int(r.get("at", 0)) != at:
			continue
		var st := _st()
		var list: Array = st.get("claimed", [])
		list.append(at)
		st["claimed"] = list
		var coins := int(r.get("coins", 0))
		var retry := int(r.get("retry", 0))
		if retry > 0:
			GameState.add_retry_tickets(retry)
		if coins > 0:
			GameState.add_reward_coins(coins)
		else:
			GameState.save()
		updated.emit()
		return {"coins": coins, "retry": retry}
	return {}


static func reward_text(r: Dictionary) -> String:
	var parts: Array = []
	if int(r.get("coins", 0)) > 0:
		parts.append("%d xu" % int(r.get("coins", 0)))
	if int(r.get("retry", 0)) > 0:
		parts.append("%d phiếu làm lại" % int(r.get("retry", 0)))
	return " + ".join(parts)
