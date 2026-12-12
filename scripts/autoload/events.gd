extends Node
## Sự kiện theo ngày trên máy (data/events.json), hiện có Tết.
## Trong sự kiện: nhạc riêng, đơn Tết có thưởng, lì xì mỗi ngày, đồ trang trí Tết treo miễn phí.
## Trạng thái (ngày đã nhận lì xì) lưu ở GameState.event_state.

## Để kiểm tra: đặt ngày giả dạng "2027-01-30". Để trống là dùng ngày trên máy.
var today_override := ""


func _ready() -> void:
	refresh_music()


func today() -> String:
	if today_override != "":
		return today_override
	return Time.get_date_string_from_system()


## Sự kiện đang diễn ra hôm nay, {} nếu không có.
func active() -> Dictionary:
	var d := today()
	for ev: Dictionary in Data.events:
		if str(ev.get("start", "")) <= d and d <= str(ev.get("end", "")):
			return ev
	return {}


func is_active() -> bool:
	return not active().is_empty()


## Đổi nhạc nền theo sự kiện (gọi lại khi đổi ngày giả để thử).
func refresh_music() -> void:
	Audio.use_music(str(active().get("music", "music")))


## Đơn Tết cho khách cid (theo tỉ lệ chance), {} nếu không ra đơn Tết.
func pick_request(cid: String) -> Dictionary:
	var ev := active()
	if ev.is_empty() or randf() >= float(ev.get("chance", 0.0)):
		return {}
	var all: Dictionary = ev.get("requests", {})
	var list: Array = (all.get(cid, []) as Array).filter(func(r: Dictionary) -> bool: return GameState.request_fabric_ok(r))
	if list.is_empty():
		return {}
	var req: Dictionary = (list.pick_random() as Dictionary).duplicate()
	req["event"] = true
	req["bonus"] = int(ev.get("bonus", 0))
	return req


## Đồ trang trí treo miễn phí trong sự kiện.
func decor() -> Array:
	return active().get("decor", [])


## Hôm nay đã có lì xì chờ nhận chưa (mỗi ngày trên máy một lần).
func lixi_ready() -> bool:
	var ev := active()
	return not ev.is_empty() and int(ev.get("lixi", 0)) > 0 and str(GameState.event_state.get("lixi_day", "")) != today()


## Nhận lì xì hôm nay, trả về số xu (0 nếu không có).
func claim_lixi() -> int:
	if not lixi_ready():
		return 0
	var amount := int(active().get("lixi", 0))
	GameState.event_state["lixi_day"] = today()
	GameState.add_reward_coins(amount)
	return amount
