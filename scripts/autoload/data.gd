extends Node
## Đọc dữ liệu game từ data/*.json một lần lúc mở game.

var owner_cat: Dictionary = {}
var customers: Array = []
var praise: Dictionary = {}
## Cấp yêu cầu mở theo ngày: [{level, from_day}].
var request_levels: Array = []
var garments: Array = []
var fabrics: Array = []
var colors: Array = []
var upgrades: Array = []
var shop_info: Dictionary = {}
## Lời hướng dẫn lượt đầu: tên bước -> danh sách {text, target}.
var tutorial: Dictionary = {}
## Cốt truyện: danh sách chương (data/story.json).
var chapters: Array = []
## Việc hôm nay (data/daily.json).
var daily: Dictionary = {}
## Sổ khách quen (data/friends.json).
var friends: Dictionary = {}
## Đồ trang trí tiệm (data/decor.json).
var decor: Array = []
## Sự kiện theo ngày, ví dụ Tết (data/events.json).
var events: Array = []
## Độ khó: trượt bước, khách bỏ về, đơn gấp, chuỗi 3 sao, chế độ Thư thả (data/difficulty.json).
var difficulty: Dictionary = {}
## Màn Cách chơi (data/help.json).
var help: Dictionary = {}
## Trò nhỏ ở Góc trò chơi: Ủi đồ, Xâu kim (data/corner.json).
var corner: Dictionary = {}
## Đường phấn ở bước Cắt theo kiểu đồ (cut_shapes trong data/garments.json).
var cut_shapes: Dictionary = {}
## Màu hiếm mở bằng cuộn chỉ Kệ chỉ (rare_colors trong data/garments.json).
var rare_colors: Dictionary = {}
## Họa tiết vải mở bằng mảnh vải hiếm ở Ghép mảnh vải (patterns trong data/garments.json).
var patterns: Array = []
var pattern_bonus: float = 0.15


func _ready() -> void:
	var c: Dictionary = _load("res://data/customers.json")
	owner_cat = c.get("owner", {})
	customers = c.get("customers", [])
	praise = c.get("praise", {})
	request_levels = c.get("request_levels", [])
	var g: Dictionary = _load("res://data/garments.json")
	garments = g.get("garments", [])
	fabrics = g.get("fabrics", [])
	colors = g.get("colors", [])
	cut_shapes = g.get("cut_shapes", {})
	rare_colors = g.get("rare_colors", {})
	patterns = g.get("patterns", [])
	pattern_bonus = float(g.get("pattern_bonus", 0.15))
	var u: Dictionary = _load("res://data/upgrades.json")
	upgrades = u.get("upgrades", [])
	shop_info = _load("res://data/shop_info.json")
	tutorial = _load("res://data/tutorial.json").get("steps", {})
	chapters = _load("res://data/story.json").get("chapters", [])
	daily = _load("res://data/daily.json")
	friends = _load("res://data/friends.json")
	decor = _load("res://data/decor.json").get("items", [])
	events = _load("res://data/events.json").get("events", [])
	difficulty = _load("res://data/difficulty.json")
	corner = _load("res://data/corner.json")
	help = _load("res://data/help.json")


func decor_item(id: String) -> Dictionary:
	return _find(decor, id)


func customer(id: String) -> Dictionary:
	return _find(customers, id)


func garment(id: String) -> Dictionary:
	return _find(garments, id)


func fabric(id: String) -> Dictionary:
	return _find(fabrics, id)


func color(id: String) -> Dictionary:
	return _find(colors, id)


func upgrade(id: String) -> Dictionary:
	return _find(upgrades, id)


## Màu của một id màu (ví dụ "navy"), trắng nếu không tìm thấy.
func color_value(id: String) -> Color:
	var c: Dictionary = color(id)
	return Color(str(c.get("hex", "#ffffff")))


## Thông tin vẽ một con mèo: id, tên, màu lông. Có cả ông chủ.
func cat(id: String) -> Dictionary:
	if id == str(owner_cat.get("id", "")):
		return owner_cat
	var c := customer(id)
	if c.is_empty() and has_node("/root/Visitors"):
		c = get_node("/root/Visitors").info(id)
	if c.is_empty() and has_node("/root/Helper") and id == get_node("/root/Helper").cat_id():
		c = get_node("/root/Helper").cat_info()
	return c


func _find(list: Array, id: String) -> Dictionary:
	for item: Dictionary in list:
		if str(item.get("id", "")) == id:
			return item
	return {}


func _load(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("Không đọc được file dữ liệu %s (sai dấu phẩy/ngoặc?)" % path)
	return {}


func pattern(id: String) -> Dictionary:
	for p: Dictionary in patterns:
		if str(p.get("id", "")) == id:
			return p
	return {}
