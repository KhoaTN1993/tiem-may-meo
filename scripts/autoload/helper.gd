extends Node
## Mèo phụ việc Mun (data/helper.json): lúc người chơi vắng, Mun vẫn may và để dành xu.
## Trạng thái ở GameState.helper_state: {"since": giây unix lúc nhận xu lần trước, "met": đã giới thiệu Mun chưa}.

var cfg: Dictionary = {}
## Giờ hệ thống thay thế khi kiểm tra (giây unix). < 0 = dùng giờ thật.
var fake_now: float = -1.0


func _ready() -> void:
	cfg = Data._load("res://data/helper.json")


func now() -> float:
	return fake_now if fake_now >= 0.0 else Time.get_unix_time_from_system()


func cat_info() -> Dictionary:
	return cfg.get("cat", {})


func cat_id() -> String:
	return str(cat_info().get("id", "mun"))


func unlocked() -> bool:
	return GameState.tutorial_done and GameState.day >= int(cfg.get("unlock_day", 3))


## Đã giới thiệu Mun chưa (lần đầu mở thì ông chủ giới thiệu, bắt đầu tính giờ từ đó).
func introduced() -> bool:
	return GameState.helper_state.has("since")


func introduce() -> void:
	GameState.helper_state["since"] = now()
	GameState.save()


## Xu Mun may được mỗi giờ.
func rate() -> int:
	var levels := 0
	for id: String in GameState.upgrades:
		levels += int(GameState.upgrades[id])
	return int(cfg.get("base_per_hour", 12)) + int(cfg.get("per_upgrade_level", 3)) * levels \
			+ int(cfg.get("per_rare_cat", 2)) * Visitors.met_count()


func max_hours() -> float:
	return float(cfg.get("max_hours", 8))


## Số giờ đã may (tối đa max_hours). Đồng hồ máy bị lùi thì tính lại từ bây giờ.
func hours_away() -> float:
	if not introduced():
		return 0.0
	var since := float(GameState.helper_state.get("since", now()))
	if now() < since:
		GameState.helper_state["since"] = now()
		return 0.0
	return minf((now() - since) / 3600.0, max_hours())


func pending() -> int:
	return int(floor(hours_away() * rate()))


## Có xu chờ nhận đủ lâu để báo không.
func ready_to_collect() -> bool:
	return unlocked() and introduced() and hours_away() * 60.0 >= float(cfg.get("min_minutes", 30)) and pending() > 0


func is_full() -> bool:
	return hours_away() >= max_hours()


## Nhận xu (double = đã xem quảng cáo). Trả về số xu nhận.
func collect(double: bool = false) -> int:
	var got := pending() * (2 if double else 1)
	GameState.helper_state["since"] = now()
	if got > 0:
		GameState.add_reward_coins(got)
	else:
		GameState.save()
	return got
