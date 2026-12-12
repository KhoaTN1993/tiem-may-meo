extends Node
## Bản lưu của trò Kệ chỉ (màn đang chơi, tủ đồ mèo, hướng dẫn, áo dài Tết) và cờ "bỏ quảng cáo".
## Lưu riêng ở user://ke_chi.json để không đụng bản lưu của tiệm (user://save.json).
## Xu dùng chung ví của tiệm: SaveGame.coins đọc và ghi thẳng vào GameState.coins.

signal coins_changed(value: int)

const DEFAULTS := {
	"level": 1,
	"no_ads": false,
	"levels_played": 0,
	"symbols": false,
	"tutorial_done": false,
	"iap_tokens": [],
	"tet_year": 0,
	"tet_levels": 0,
	"tet_outfit": false,
}

var path := "user://ke_chi.json"
var data: Dictionary = DEFAULTS.duplicate(true)


func _ready() -> void:
	load_data()
	GameState.changed.connect(func() -> void: coins_changed.emit(GameState.coins))


func load_data() -> void:
	data = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	apply_text(f.get_as_text())


## Thay dữ liệu bằng một bản lưu dạng JSON. Trả false nếu bản lưu hỏng (giữ nguyên dữ liệu cũ).
func apply_text(text: String) -> bool:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	data = DEFAULTS.duplicate(true)
	for k in parsed:
		if DEFAULTS.has(k) and _same_kind(parsed[k], DEFAULTS[k]):
			data[k] = parsed[k]
	# JSON đọc số thành float
	for k in ["level", "levels_played", "tet_year", "tet_levels"]:
		data[k] = int(data[k])
	data["level"] = maxi(int(data["level"]), 1)
	return true


static func _same_kind(v: Variant, default: Variant) -> bool:
	var num := [TYPE_INT, TYPE_FLOAT]
	if typeof(default) in num:
		return typeof(v) in num
	return typeof(v) == typeof(default)


func save_data() -> void:
	var text := JSON.stringify(data)
	save_local(text)
	Portal.save_cloud(text)


func save_local(text: String = "") -> void:
	if text == "":
		text = JSON.stringify(data)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(text)


var level: int:
	get: return int(data["level"])
	set(v):
		data["level"] = v
		save_data()

## Xu chung với tiệm. Gán giá trị mới thì tiệm tự lưu và báo đổi.
var coins: int:
	get: return GameState.coins
	set(v):
		GameState.change_coins(maxi(v, 0) - GameState.coins)


## Ghi một màn thắng trong dịp Tết. Trả true nếu vừa đủ màn để nhận áo dài Tết.
func record_tet_win(day: int) -> bool:
	var y := Progress.tet_year(day)
	if y == 0:
		return false
	if int(data["tet_year"]) != y:
		data["tet_year"] = y
		data["tet_levels"] = 0
	data["tet_levels"] = int(data["tet_levels"]) + 1
	var got := false
	if not bool(data["tet_outfit"]) and int(data["tet_levels"]) >= Progress.TET_LEVELS:
		data["tet_outfit"] = true
		got = true
	save_data()
	return got


## Số màn đã thắng trong dịp Tết đang diễn ra.
func tet_levels(day: int) -> int:
	var y := Progress.tet_year(day)
	return int(data["tet_levels"]) if y != 0 and int(data["tet_year"]) == y else 0


func spend(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	return true


## Xoá tiến trình Kệ chỉ (khi người chơi chọn "Chơi lại từ đầu"). Giữ cờ bỏ quảng cáo đã mua.
func reset_progress() -> void:
	var keep_no_ads := bool(data["no_ads"])
	var keep_tokens: Array = data["iap_tokens"]
	data = DEFAULTS.duplicate(true)
	data["no_ads"] = keep_no_ads
	data["iap_tokens"] = keep_tokens
	save_data()
