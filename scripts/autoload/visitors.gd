extends Node
## Mèo hiếm (data/visitors.json): không đặt đơn, chỉ ghé chơi khi tiệm bày đúng đồ trang trí.
## Mỗi ngày tung một lần trước khách đầu tiên. Lần đầu gặp thì để lại quà và ghi vào Sổ sưu tập.
## Trạng thái lưu ở GameState.visitors_state: {"met": {id: số lần ghé}, "rolled_day": ngày đã tung, "first_day": {id: ngày gặp đầu}}.

## Có mèo hiếm vừa ghé (để Thẻ tích dấu, Album... nghe).
signal visited(id: String, first: bool)

var cfg: Dictionary = {}
var list: Array = []
## Bỏ qua xúc xắc khi kiểm tra: "" = tung thật, id = mèo đó chắc chắn ghé (nếu đủ điều kiện).
var force_next: String = ""
## Tắt mèo hiếm (kiểm tra tự động tắt để khách thường vào tiệm như cũ).
var enabled: bool = true


func _ready() -> void:
	cfg = Data._load("res://data/visitors.json")
	list = cfg.get("visitors", [])


func _st() -> Dictionary:
	return GameState.visitors_state


func info(id: String) -> Dictionary:
	for v: Dictionary in list:
		if str(v.get("id", "")) == id:
			return v
	return {}


func total() -> int:
	return list.size()


func visits(id: String) -> int:
	return int((_st().get("met", {}) as Dictionary).get(id, 0))


func is_met(id: String) -> bool:
	return visits(id) > 0


func met_count() -> int:
	var n := 0
	for v: Dictionary in list:
		if is_met(str(v.get("id", ""))):
			n += 1
	return n


## Mèo nào thích món đồ này (để màn Trang trí gợi ý).
func liking(decor_id: String) -> Array:
	return list.filter(func(v: Dictionary) -> bool: return (v.get("likes", []) as Array).has(decor_id))


## Câu gợi ý cho mèo chưa gặp: tên các món đồ cần bày.
func hint(v: Dictionary) -> String:
	if v.has("hint"):
		return str(v["hint"])
	var names: Array = (v.get("likes", []) as Array).map(func(d: Variant) -> String: return str(Data.decor_item(str(d)).get("name", d)))
	return " và ".join(names)


## Mèo đang đủ điều kiện ghé với các món đồ đang bày (decor: danh sách id, có cả đồ Tết, Biển Vàng).
func eligible(decor: Array) -> Array:
	return list.filter(func(v: Dictionary) -> bool:
		for d: Variant in v.get("likes", []):
			if not decor.has(str(d)):
				return false
		return true)


## Tung xúc xắc cho hôm nay (một lần mỗi ngày). Trả về id mèo ghé, "" nếu không ai.
func roll_today(decor: Array, rng: RandomNumberGenerator = null) -> String:
	var st := _st()
	if not enabled or int(st.get("rolled_day", 0)) >= GameState.day:
		return ""
	if not GameState.tutorial_done or GameState.day < int(cfg.get("first_day", 2)):
		return ""
	st["rolled_day"] = GameState.day
	GameState.save()
	var ok := eligible(decor)
	if ok.is_empty():
		return ""
	if force_next != "":
		var forced := force_next
		force_next = ""
		return forced if ok.any(func(v: Dictionary) -> bool: return str(v.get("id", "")) == forced) else ""
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var fresh: Array = ok.filter(func(v: Dictionary) -> bool: return not is_met(str(v.get("id", ""))))
	var chance := float(cfg.get("chance_new", 0.6)) if not fresh.is_empty() else float(cfg.get("chance_repeat", 0.3))
	if rng.randf() >= chance:
		return ""
	var pool: Array = fresh if not fresh.is_empty() else ok
	return str((pool[rng.randi_range(0, pool.size() - 1)] as Dictionary).get("id", ""))


## Mèo ghé: cộng xu, ghi vào sổ. Trả về {first, coins, memento}.
func welcome(id: String) -> Dictionary:
	var v := info(id)
	if v.is_empty():
		return {}
	var st := _st()
	var met: Dictionary = st.get("met", {})
	var first := int(met.get(id, 0)) == 0
	met[id] = int(met.get(id, 0)) + 1
	st["met"] = met
	if first:
		var days: Dictionary = st.get("first_day", {})
		days[id] = GameState.day
		st["first_day"] = days
	var coins := int(v.get("gift", 100)) if first else int(cfg.get("repeat_coins", 30))
	GameState.add_reward_coins(coins)
	visited.emit(id, first)
	return {"first": first, "coins": coins, "memento": str(v.get("memento", ""))}
