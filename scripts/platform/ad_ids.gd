class_name AdIds
## Mã quảng cáo AdMob. Đang dùng mã THỬ của Google (luôn có quảng cáo mẫu, không ra tiền).
## Trước khi phát hành: tạo ứng dụng và 2 đơn vị quảng cáo trên AdMob, rồi thay 2 dòng REAL_ bên dưới.
## Mã ứng dụng (App ID, dạng ca-app-pub-...~...) điền ở cài đặt plugin AdMob, xem HUONG-DAN-LEN-PLAY.md.

const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"
const TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"

const REAL_REWARDED := ""        ## TODO Khoa: mã đơn vị quảng cáo có thưởng
const REAL_INTERSTITIAL := ""    ## TODO Khoa: mã đơn vị quảng cáo xen giữa


static func rewarded() -> String:
	return REAL_REWARDED if REAL_REWARDED != "" and not OS.is_debug_build() else TEST_REWARDED


static func interstitial() -> String:
	return REAL_INTERSTITIAL if REAL_INTERSTITIAL != "" and not OS.is_debug_build() else TEST_INTERSTITIAL


static func using_test() -> bool:
	return rewarded() == TEST_REWARDED
