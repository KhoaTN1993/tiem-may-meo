extends Node
## Quảng cáo AdMob cho bản Android, qua plugin "AdMob" của Poing Studios (Godot Asset Store).
## Mọi lớp của plugin được tìm lúc chạy bằng Plugins.find(), nên khi chưa cài plugin thì
## Ads không tạo node này và game dùng quảng cáo giả lập.
##
## Lấy từ Đêm Trừ Yêu, giống hệt.
## Trình tự: hỏi đồng ý quảng cáo (UMP, bắt buộc ở châu Âu) -> MobileAds.initialize() -> tải sẵn
## một quảng cáo có thưởng và một quảng cáo xen giữa. Xem xong thì tải sẵn cái tiếp theo.
##
## CHƯA CHẠY TRÊN MÁY ANDROID THẬT: cần cài plugin, bật gradle build và thử bằng mã thử của Google.

signal finished(ok: bool)       ## một lần xem quảng cáo kết thúc (ok = được thưởng / đã chiếu)
signal started                  ## quảng cáo bắt đầu chiếu

const CLASSES := ["MobileAds", "AdRequest", "RewardedAdLoader", "RewardedAdLoadCallback",
		"InterstitialAdLoader", "InterstitialAdLoadCallback", "FullScreenContentCallback",
		"OnUserEarnedRewardListener"]

var _rewarded: Variant = null
var _inter: Variant = null
var _earned := false
var _ready_to_load := false
var _refs: Array = []           ## giữ các callback để không bị giải phóng


static func available() -> bool:
	return OS.has_feature("android") and Plugins.has_all(CLASSES)


func _ready() -> void:
	_ask_consent()


# ------------------------------------------------------------------ đồng ý quảng cáo (UMP)

func _ask_consent() -> void:
	var ump: Script = Plugins.find("UserMessagingPlatform")
	var params_s: Script = Plugins.find("ConsentRequestParameters")
	if ump == null or params_s == null:
		_start_sdk()
		return
	var params: Variant = params_s.new()
	params.tag_for_under_age_of_consent = false
	ump.consent_information.update(params, _on_consent_info, func(_e): _start_sdk())


func _on_consent_info() -> void:
	var ump: Script = Plugins.find("UserMessagingPlatform")
	var info: Variant = ump.consent_information
	if info.get_is_consent_form_available() and info.get_consent_status() == info.ConsentStatus.REQUIRED:
		ump.load_consent_form(func(form):
			_refs.append(form)
			form.show(func(_e): _start_sdk()),
			func(_e): _start_sdk())
	else:
		_start_sdk()


func _start_sdk() -> void:
	if _ready_to_load:
		return
	_ready_to_load = true
	var mobile_ads: Script = Plugins.find("MobileAds")
	mobile_ads.initialize()
	_load_rewarded()
	_load_interstitial()


# ------------------------------------------------------------------ tải sẵn

func _load_rewarded() -> void:
	if _rewarded != null:
		_rewarded.destroy()
		_rewarded = null
	var cb: Variant = Plugins.find("RewardedAdLoadCallback").new()
	cb.on_ad_loaded = func(ad): _rewarded = ad
	cb.on_ad_failed_to_load = func(_err): get_tree().create_timer(30.0).timeout.connect(_load_rewarded)
	_refs.append(cb)
	Plugins.find("RewardedAdLoader").new().load(AdIds.rewarded(), Plugins.find("AdRequest").new(), cb)


func _load_interstitial() -> void:
	if _inter != null:
		_inter.destroy()
		_inter = null
	var cb: Variant = Plugins.find("InterstitialAdLoadCallback").new()
	cb.on_ad_loaded = func(ad): _inter = ad
	cb.on_ad_failed_to_load = func(_err): get_tree().create_timer(30.0).timeout.connect(_load_interstitial)
	_refs.append(cb)
	Plugins.find("InterstitialAdLoader").new().load(AdIds.interstitial(), Plugins.find("AdRequest").new(), cb)


# ------------------------------------------------------------------ chiếu

## Chiếu quảng cáo có thưởng. Trả false ngay nếu chưa tải xong.
func show_rewarded() -> bool:
	if _rewarded == null:
		return false
	_earned = false
	var ad: Variant = _rewarded
	_rewarded = null
	ad.full_screen_content_callback = _content_callback(func(): return _earned, _load_rewarded)
	var listener: Variant = Plugins.find("OnUserEarnedRewardListener").new()
	listener.on_user_earned_reward = func(_item): _earned = true
	_refs.append(listener)
	ad.show(listener)
	var ok: bool = await finished
	ad.destroy()
	return ok


## Chiếu quảng cáo xen giữa. Trả false nếu chưa tải xong.
func show_interstitial() -> bool:
	if _inter == null:
		return false
	var ad: Variant = _inter
	_inter = null
	ad.full_screen_content_callback = _content_callback(func(): return true, _load_interstitial)
	ad.show()
	var ok: bool = await finished
	ad.destroy()
	return ok


func _content_callback(result: Callable, reload: Callable) -> Variant:
	var cb: Variant = Plugins.find("FullScreenContentCallback").new()
	cb.on_ad_showed_full_screen_content = func(): started.emit()
	cb.on_ad_dismissed_full_screen_content = func():
		reload.call()
		finished.emit(bool(result.call()))
	cb.on_ad_failed_to_show_full_screen_content = func(_err):
		reload.call()
		finished.emit(false)
	_refs.append(cb)
	return cb
