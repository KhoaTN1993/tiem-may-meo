extends Node
## Chữ trong game, tiếng Việt và tiếng Anh. Mặc định theo ngôn ngữ máy; cổng game web
## phần lớn là người chơi nói tiếng Anh nên máy không phải tiếng Việt thì dùng tiếng Anh.

signal changed

const TEXT := {
	"title": ["Kệ Chỉ", "Spool Shelf"],
	"subtitle": ["Xếp cuộn chỉ cùng màu cho tiệm may mèo", "Sort the thread spools for the cat tailor"],
	"play": ["Chơi màn %d", "Play level %d"],
	"level": ["Màn %d", "Level %d"],
	"undo": ["Hoàn tác", "Undo"],
	"hint": ["Gợi ý", "Hint"],
	"add_tube": ["Thêm trục", "+ Spindle"],
	"restart": ["Chơi lại", "Restart"],
	"sound_on": ["Âm thanh: bật", "Sound: on"],
	"sound_off": ["Âm thanh: tắt", "Sound: off"],
	"language": ["Language: English", "Ngôn ngữ: Tiếng Việt"],
	"win": ["Xong rồi!", "Well done!"],
	"reward": ["+%d xu", "+%d coins"],
	"claim_x3": ["Nhận x3 (xem quảng cáo)", "Get x3 (watch ad)"],
	"next": ["Màn tiếp", "Next level"],
	"watch_ad": ["Xem quảng cáo", "Watch ad"],
	"use_coins": ["Dùng %d xu", "Use %d coins"],
	"cancel": ["Thôi", "Cancel"],
	"hint_title": ["Cần gợi ý?", "Need a hint?"],
	"tube_title": ["Thêm một trục trống?", "Add an empty spindle?"],
	"undo_title": ["Hết lượt hoàn tác. Nhận thêm 5 lượt?", "Out of undos. Get 5 more?"],
	"tube_used": ["Màn này đã thêm trục rồi", "Already added a spindle this level"],
	"no_hint": ["Khó tìm gợi ý quá, thử hoàn tác vài nước nhé", "No hint found, try undoing a few moves"],
	"stuck": ["Hết nước đi! Hoàn tác hoặc thêm trục nhé", "No moves left! Undo or add a spindle"],
	"tet_banner": ["Chúc mừng năm mới! Dịp Tết thắng màn được thêm 50% xu", "Happy Lunar New Year! +50% coins for every level"],
	"lixi": ["Nhận lì xì", "Open red envelope"],
	"lixi_title": ["Lì xì đầu năm", "Lucky red envelope"],
	"lixi_body": ["Mèo lì xì cho bạn %d xu. Mai mở tiếp nhé!", "The cats give you %d coins. Come back tomorrow for another!"],
	"tet_progress": ["Áo dài Tết: thắng %d/%d màn", "Tết ao dai: %d/%d levels won"],
	"tet_got": ["Mèo nhận được áo dài Tết!", "Your cat got the Tết ao dai!"],
	"tet_bonus": ["Thưởng Tết: +%d xu", "Tết bonus: +%d coins"],
	"tet_owned": ["Đã nhận dịp Tết", "Earned at Tết"],
	"shop": ["Cửa hàng", "Shop"],
	"shop_body": ["Ủng hộ tiệm may mèo nhé!", "Support the cat tailor shop!"],
	"no_ads_buy": ["Trọn bộ · %s", "Full game · %s"],
	"coins_buy": ["%d xu · %s", "%d coins · %s"],
	"store_error": ["Chưa mua được, thử lại sau nhé", "Purchase failed, please try again later"],
	"store_pending": ["Đang chờ thanh toán xong", "Waiting for payment to complete"],
	"store_thanks": ["Cảm ơn bạn! Đã mở Trọn bộ: chơi không giới hạn, không quảng cáo chen giữa", "Thank you! Full game unlocked: unlimited play, no ads between games"],
	"store_coins": ["Cảm ơn bạn! Đã cộng %d xu", "Thank you! %d coins added"],
	"store_loading": ["Đang tải giá...", "Loading prices..."],
	"ad_blocked": ["Quảng cáo đang bị chặn", "Ads are blocked"],
	"ad_failed": ["Chưa có quảng cáo, thử lại sau nhé", "No ad available, try again later"],
	"no_coins": ["Chưa đủ xu", "Not enough coins"],
	"outfit": ["May xong %d/5 phần %s", "Sewed %d/5 parts of the %s"],
	"outfit_done": ["Xong %s cho %s!", "Finished the %s for %s!"],
	"music_on": ["Nhạc: bật", "Music: on"],
	"music_off": ["Nhạc: tắt", "Music: off"],
	"symbols_on": ["Ký hiệu màu: bật", "Color symbols: on"],
	"symbols_off": ["Ký hiệu màu: tắt", "Color symbols: off"],
	"wardrobe": ["Tủ đồ", "Wardrobe"],
	"wardrobe_title": ["Tủ đồ của tiệm may", "The tailor's wardrobe"],
	"wardrobe_count": ["Đã may %d bộ. Còn %d màn nữa xong %s.", "%d outfits sewn. %d more levels to finish the %s."],
	"sewn_times": ["May %d lần", "Sewn %d times"],
	"not_yet": ["Chưa may", "Not yet"],
	"close": ["Đóng", "Close"],
	"daily_title": ["Quà ngày %d", "Day %d gift"],
	"daily_body": ["Ghé tiệm mỗi ngày để nhận quà lớn hơn. Ngày 7: 150 xu!", "Visit every day for bigger gifts. Day 7: 150 coins!"],
	"claim": ["Nhận %d xu", "Get %d coins"],
	"claim_x2": ["Nhận %d xu (xem quảng cáo)", "Get %d coins (watch ad)"],
	"tut_pick": ["Chạm trục đang sáng để nhấc cuộn chỉ", "Tap the glowing spindle to pick up spools"],
	"tut_drop": ["Giờ chạm trục sáng kia để đặt xuống", "Now tap the other glowing spindle to drop them"],
	"tut_more": ["Xếp hết mỗi trục một màu là xong!", "Fill each spindle with one color to win!"],
	"rare_spool": ["+1 cuộn chỉ %s (%d/%d)", "+1 %s thread spool (%d/%d)"],
	"rare_open": ["Mở màu %s ở tiệm may! Khách sẽ bắt đầu đặt đồ màu này.", "%s unlocked in the tailor shop! Customers will start ordering it."],
	"daily_done": ["Xong việc hôm nay: %s (nhận quà ở tiệm)", "Daily task done: %s (claim it in the shop)"],
	"corner": ["‹ Góc trò chơi", "‹ Game corner"],
	"shared_coins": ["Xu dùng chung với tiệm may", "Coins are shared with the tailor shop"],
	"how_to": ["Chạm một trục để nhấc cuộn chỉ, chạm trục khác để đặt. Chỉ đặt lên cùng màu hoặc trục trống.", "Tap a spindle to pick up spools, tap another to drop. Only on the same color or an empty spindle."],
}

const OUTFITS := [
	["áo dài hồng", "pink ao dai"], ["áo sơ mi kẻ", "plaid shirt"], ["váy hoa", "flower dress"],
	["áo len xanh", "blue sweater"], ["khăn quàng đỏ", "red scarf"], ["áo khoác vàng", "yellow jacket"],
	["đầm dạ hội", "party gown"], ["áo bà ba", "ba ba blouse"],
]
const TET_OUTFIT_NAME := ["áo dài Tết", "Tết ao dai"]
const CATS := [["Mèo Mun", "Mun"], ["Mèo Mướp", "Tabby"], ["Mèo Bông", "Fluffy"], ["Mèo Vàng", "Goldie"]]

var lang := 0  # 0 = vi, 1 = en


func _ready() -> void:
	# Trong game gộp mọi chữ đều là tiếng Việt như phần tiệm. Bảng tiếng Anh giữ lại cho bản web riêng sau này.
	lang = 0


func t(key: String, args: Array = []) -> String:
	var s: String = TEXT.get(key, [key, key])[lang]
	return s % args if not args.is_empty() else s


func pick(pair: Array) -> String:
	return pair[lang]


func toggle() -> void:
	lang = 1 - lang
	changed.emit()
