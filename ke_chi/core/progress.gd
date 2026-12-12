class_name Progress
extends RefCounted
## Tiến trình ngoài màn chơi: tủ đồ đã may, quà đăng nhập mỗi ngày và sự kiện Tết.
## Viết dạng hàm tĩnh, không đụng giao diện, để kiểm tra tự động được.

const LEVELS_PER_OUTFIT := 5
## Quà 7 ngày liền, ngày 7 nhiều nhất rồi quay lại ngày 1.
const DAILY := [20, 30, 40, 50, 60, 80, 150]


## Số bộ đồ đã may xong khi người chơi đang ở màn `level` (đã thắng level - 1 màn).
static func outfits_done(level: int) -> int:
	return maxi(level - 1, 0) / LEVELS_PER_OUTFIT


## Bộ đồ thứ k (đếm từ 0) là kiểu nào và mèo nào mặc, cùng cách game.gd đặt tên.
static func outfit_of(k: int, styles: int) -> int:
	return k % styles


static func cat_of(k: int, cats: int) -> int:
	return k % cats


## Mỗi kiểu đồ đã may bao nhiêu lần.
static func outfit_counts(level: int, styles: int) -> Array:
	var counts := []
	counts.resize(styles)
	counts.fill(0)
	for k in outfits_done(level):
		counts[k % styles] += 1
	return counts


## Số màn còn phải thắng để may xong bộ đang may.
static func levels_to_next_outfit(level: int) -> int:
	return LEVELS_PER_OUTFIT - (maxi(level - 1, 0) % LEVELS_PER_OUTFIT)


## Kiểm tra và chụp ảnh đặt ngày giả ở đây (-1 là dùng lịch máy).
static var override_day := -1


## Số ngày tính từ mốc, theo lịch máy người chơi.
static func today() -> int:
	if override_day >= 0:
		return override_day
	var d := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": d["year"], "month": d["month"], "day": d["day"]}) / 86400)


## Hôm nay đã nhận quà chưa. last_day = -1 nghĩa là chưa nhận lần nào.
static func daily_available(last_day: int, day: int) -> bool:
	return day != last_day


## Ngày thứ mấy trong chuỗi (1..7) nếu nhận hôm nay. Bỏ một ngày thì quay về 1.
static func next_streak(last_day: int, streak: int, day: int) -> int:
	if last_day == day:
		return streak
	if last_day == day - 1 and streak >= 1:
		return streak % DAILY.size() + 1
	return 1


static func daily_reward(streak: int) -> int:
	return DAILY[clampi(streak, 1, DAILY.size()) - 1]


# ------------------------------------------------------------------ sự kiện Tết

## Mùng 1 Tết âm lịch các năm tới. Sự kiện chạy từ 14 ngày trước đến 15 ngày sau
## (Tết 2027: 23/01 đến 21/02, trùng sự kiện Tết của Tiệm May Mèo).
const TET_DATES := {2027: [2, 6], 2028: [1, 26], 2029: [2, 13], 2030: [2, 3], 2031: [1, 23]}
const TET_BEFORE := 14
const TET_AFTER := 15
const TET_LEVELS := 10       ## thắng bao nhiêu màn trong dịp Tết thì được áo dài Tết
const TET_OUTFIT := 8        ## chỉ số áo dài Tết trong CatFace.OUTFIT_STYLE
const TET_BONUS_PERCENT := 50  ## thắng màn dịp Tết được thêm 50% xu
const LIXI := [68, 88, 99, 168, 188, 268]


static func day_of(y: int, m: int, d: int) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": y, "month": m, "day": d}) / 86400)


## Năm của dịp Tết đang diễn ra vào ngày `day`, hoặc 0 nếu không phải dịp Tết.
static func tet_year(day: int) -> int:
	for y in TET_DATES:
		var t := day_of(y, TET_DATES[y][0], TET_DATES[y][1])
		if day >= t - TET_BEFORE and day <= t + TET_AFTER:
			return y
	return 0


static func in_tet(day: int) -> bool:
	return tet_year(day) != 0


## Ngày Mùng 1 của dịp Tết chứa `day` (hoặc -1).
static func tet_first_day(day: int) -> int:
	var y := tet_year(day)
	return -1 if y == 0 else day_of(y, TET_DATES[y][0], TET_DATES[y][1])


## Lì xì mỗi ngày trong dịp Tết: Mùng 1 được 888 xu, ngày khác theo vòng LIXI.
static func lixi_amount(day: int) -> int:
	if day == tet_first_day(day):
		return 888
	return LIXI[posmod(day, LIXI.size())]


static func tet_bonus(reward: int) -> int:
	return reward * TET_BONUS_PERCENT / 100
