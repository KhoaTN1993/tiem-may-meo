extends Node
## Album ảnh khách mặc đồ. Mỗi lần khách nhận đồ (không bỏ về), ảnh khách mặc bộ đó được dán vào album,
## mỗi cặp (khách, món đồ) một ô; may lại cùng món được sao bằng hoặc cao hơn thì thay ảnh mới.
## Trạng thái ở GameState.album_state:
## {"photos": {"khách|món": {customer, garment, color, pattern, fancy, stars, day}}, "pages": [khách đã nhận thưởng đủ trang]}.

signal updated

var cfg: Dictionary = {}
## Ảnh vừa dán ở đơn gần nhất (để phòng thử đồ báo): {"kind": "new"/"better", "customer", "garment", "page_reward"}; rỗng nếu không có.
var just_added: Dictionary = {}


func _ready() -> void:
	cfg = Data._load("res://data/album.json")
	GameState.order_finished.connect(_on_order_finished)


static func key(customer: String, garment: String) -> String:
	return customer + "|" + garment


## Các món một khách hay đặt (theo thứ tự trong data/customers.json): mỗi món là một ô ảnh.
func slots(customer: String) -> Array:
	var out: Array = []
	var c: Dictionary = Data.customer(customer)
	for req: Dictionary in c.get("requests", []):
		var opts := GameState.request_options(req, "garment")
		if opts.is_empty():
			opts = Data.garments.map(func(g: Dictionary) -> String: return str(g.get("id", "")))
		for g: String in opts:
			if not out.has(g):
				out.append(g)
	return out


func photos() -> Dictionary:
	var p: Variant = GameState.album_state.get("photos", {})
	return p if p is Dictionary else {}


func photo(customer: String, garment: String) -> Dictionary:
	var p: Variant = photos().get(key(customer, garment), {})
	return p if p is Dictionary else {}


func has_photo(customer: String, garment: String) -> bool:
	return not photo(customer, garment).is_empty()


## Tổng số ô ảnh của tất cả khách quen.
func total() -> int:
	var n := 0
	for c: Dictionary in Data.customers:
		n += slots(str(c.get("id", ""))).size()
	return n


## Số ô đã có ảnh (chỉ tính các ô trong album).
func count() -> int:
	var n := 0
	for c: Dictionary in Data.customers:
		var cid := str(c.get("id", ""))
		for g: String in slots(cid):
			if has_photo(cid, g):
				n += 1
	return n


func page_count(customer: String) -> int:
	var n := 0
	for g: String in slots(customer):
		if has_photo(customer, g):
			n += 1
	return n


func page_done(customer: String) -> bool:
	var s := slots(customer)
	return not s.is_empty() and page_count(customer) == s.size()


func page_reward() -> int:
	return int(cfg.get("page_reward", 100))


## Dán ảnh cho một đơn vừa xong. Trả về just_added.
func record(customer: String, choice: Dictionary, stars: int, fancy: bool) -> Dictionary:
	just_added = {}
	var garment := str(choice.get("garment", ""))
	if customer == "" or garment == "":
		return just_added
	var old := photo(customer, garment)
	if not old.is_empty() and stars < int(old.get("stars", 0)):
		return just_added
	var all := photos()
	all[key(customer, garment)] = {
		"customer": customer, "garment": garment, "color": str(choice.get("color", "")),
		"pattern": str(choice.get("pattern", "")), "fancy": fancy, "stars": stars, "day": GameState.day,
	}
	GameState.album_state["photos"] = all
	just_added = {"kind": "new" if old.is_empty() else "better", "customer": customer, "garment": garment, "page_reward": 0}
	if old.is_empty() and slots(customer).has(garment) and page_done(customer):
		var pages: Array = GameState.album_state.get("pages", [])
		if not pages.has(customer):
			pages.append(customer)
			GameState.album_state["pages"] = pages
			just_added["page_reward"] = page_reward()
			GameState.add_reward_coins(page_reward())
	updated.emit()
	return just_added


## Dòng chữ báo ở phòng thử đồ ("" nếu không có ảnh mới).
func added_text() -> String:
	if just_added.is_empty():
		return ""
	var cname := str(Data.customer(str(just_added.get("customer", ""))).get("name", ""))
	var gname := str(Data.garment(str(just_added.get("garment", ""))).get("name", "")).get_slice(" (", 0)
	var line := ("Đã dán ảnh %s mặc %s vào Album" if str(just_added.get("kind", "")) == "new" else "Ảnh mới đẹp hơn: đã thay ảnh %s mặc %s trong Album") % [cname, gname.to_lower()]
	if int(just_added.get("page_reward", 0)) > 0:
		line += "\nĐủ trang của %s: +%d xu" % [cname, int(just_added.get("page_reward", 0))]
	return line


func _on_order_finished(info: Dictionary) -> void:
	var cid := str(info.get("customer", ""))
	if Data.customer(cid).is_empty():
		return
	var choice: Dictionary = GameState.order.get("choice", {})
	var result: Dictionary = GameState.order.get("result", {})
	record(cid, choice, int(info.get("stars", 0)), int(result.get("button_bonus", 0)) > 0)
