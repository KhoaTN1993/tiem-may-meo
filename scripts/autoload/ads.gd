extends Node
## Lớp quảng cáo dùng chung. Game chỉ gọi Ads.rewarded(), Ads.after_level() (Kệ chỉ) và Ads.after_run() (trò nhỏ ở Góc trò chơi);
## lớp này chọn nơi phát quảng cáo theo nền tảng:
## - "crazygames": bản web trên CrazyGames (SDK v3, Portal lo init)
## - "admob": bản Android có cài plugin AdMob (scripts/platform/admob.gd); chưa cài thì dùng stub
## - "stub": giả lập để chơi thử và chạy kiểm tra, luôn cho thưởng sau nửa giây
##
## Luật quảng cáo của CrazyGames được làm theo ở đây:
## - không chen quảng cáo khi đang chơi; chặn bấm từ lúc xin quảng cáo đến khi xong hoặc lỗi
## - chỉ tắt tiếng khi quảng cáo thật sự bắt đầu (adStarted), không tắt lúc mới xin
## - quảng cáo có thưởng lỗi (adError) thì không thưởng
## - giữa hai màn chỉ dùng một loại: vừa xem quảng cáo nhận x3 thì bỏ quảng cáo chuyển màn
## - có trình chặn quảng cáo thì nút xem quảng cáo hiện chữ giải thích, không bấm được

signal ad_requested
signal ad_started
signal ad_finished
signal _js_done(ok: bool)

const INTER_MIN_LEVEL := 6       ## không hiện quảng cáo chuyển màn trước màn này
const INTER_EVERY_LEVELS := 3    ## ít nhất 3 màn giữa hai lần
const INTER_MIN_SECONDS := 90.0  ## và ít nhất 90 giây
const WIN_PLACEMENTS := ["win_x3"]  ## quảng cáo có thưởng ở bảng thắng

var backend := "stub"
var showing := false             ## đang xin hoặc đang chiếu quảng cáo: chặn bấm
var muted_for_ad := false
var stub_grants := true          ## kiểm tra có thể đặt false để giả lập không có quảng cáo
var stub_delay := 0.5
var stub_adblock := false        ## kiểm tra có thể đặt true để giả lập trình chặn quảng cáo
var levels_since_inter := 0
var runs_since_inter := 0         ## số lượt trò nhỏ đã xong từ lần quảng cáo chuyển lượt trước
var last_run_ad_time := -1000.0   ## lúc hiện quảng cáo chuyển lượt gần nhất (giây)
var last_inter_time := -1000.0
var rewarded_this_level := false
var calls: Array[String] = []      ## ghi lại các lần gọi, để kiểm tra
var _js_callbacks: Array = []
var _admob: Node = null

const AdMob := preload("res://scripts/platform/admob.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pick_backend()
	Portal.ready_changed.connect(_pick_backend)


func _pick_backend() -> void:
	if Portal.on_crazygames():
		backend = "crazygames"
	elif AdMob.available():
		backend = "admob"
		if _admob == null:
			_admob = AdMob.new()
			_admob.started.connect(_on_ad_started)
			add_child(_admob)
	else:
		backend = "stub"


## true khi đã mua gói Trọn bộ (lưu ở khoá "no_ads" cũ trong bản lưu): không quảng cáo chen giữa, chơi không giới hạn lượt.
func no_ads() -> bool:
	return bool(SaveGame.data.get("no_ads", false))


## false khi có trình chặn quảng cáo hoặc đang chiếu quảng cáo:
## nút xem quảng cáo phải hiện là không dùng được.
func can_offer() -> bool:
	if showing:
		return false
	if backend == "crazygames":
		return not Portal.adblock
	return not stub_adblock


## Gọi khi bắt đầu một màn mới.
func level_started() -> void:
	rewarded_this_level = false


## Xem quảng cáo có thưởng. Trả true nếu người chơi xem hết và được thưởng.
func rewarded(placement: String) -> bool:
	if not can_offer():
		return false
	calls.append("rewarded:" + placement)
	_begin()
	var ok := false
	match backend:
		"crazygames":
			ok = await _crazygames_request("rewarded")
		"admob":
			ok = await _admob.show_rewarded()
		_:
			_on_ad_started()
			await get_tree().create_timer(stub_delay, true, false, true).timeout
			ok = stub_grants
	_end()
	if ok and placement in WIN_PLACEMENTS:
		rewarded_this_level = true
	return ok


## Gọi sau mỗi màn thắng, trước khi sang màn mới. Tự quyết có hiện quảng cáo chuyển màn không.
func after_level(level: int) -> bool:
	levels_since_inter += 1
	if not should_show_interstitial(level):
		return false
	levels_since_inter = 0
	last_inter_time = _now()
	calls.append("interstitial:%d" % level)
	_begin()
	match backend:
		"crazygames":
			await _crazygames_request("midgame")
		"admob":
			await _admob.show_interstitial()
		_:
			_on_ad_started()
			await get_tree().create_timer(stub_delay, true, false, true).timeout
	_end()
	return true


## Gọi khi người chơi rời màn kết quả của một trò nhỏ (bấm Chơi lại hay Về Góc trò chơi), không bao giờ
## lúc đang chơi. watched_rewarded = lượt này đã xem quảng cáo chơi tiếp thì không chen thêm.
## Tần suất theo data/corner.json mục "luot_choi". Trả true nếu đã hiện quảng cáo.
func after_run(watched_rewarded: bool = false) -> bool:
	runs_since_inter += 1
	if not should_show_run_ad(watched_rewarded):
		return false
	runs_since_inter = 0
	last_run_ad_time = _now()
	last_inter_time = _now()
	calls.append("interstitial:run")
	_begin()
	match backend:
		"crazygames":
			await _crazygames_request("midgame")
		"admob":
			await _admob.show_interstitial()
		_:
			_on_ad_started()
			await get_tree().create_timer(stub_delay, true, false, true).timeout
	_end()
	return true


func should_show_run_ad(watched_rewarded: bool = false) -> bool:
	if no_ads() or showing or watched_rewarded:
		return false
	var cfg: Dictionary = Data.corner.get("luot_choi", {})
	if runs_since_inter < int(cfg.get("inter_every_runs", 2)):
		return false
	return _now() - maxf(last_run_ad_time, last_inter_time) >= float(cfg.get("inter_min_seconds", 90))


func should_show_interstitial(level: int) -> bool:
	if no_ads() or showing or rewarded_this_level:
		return false
	if level < INTER_MIN_LEVEL or levels_since_inter < INTER_EVERY_LEVELS:
		return false
	return _now() - last_inter_time >= INTER_MIN_SECONDS


## Báo cho cổng game biết người chơi đang chơi hay nghỉ.
func gameplay(active: bool) -> void:
	Portal.gameplay(active)


func _begin() -> void:
	showing = true
	ad_requested.emit()


func _on_ad_started() -> void:
	if muted_for_ad:
		return
	muted_for_ad = true
	AudioServer.set_bus_mute(0, true)
	ad_started.emit()


func _end() -> void:
	showing = false
	if muted_for_ad:
		muted_for_ad = false
		AudioServer.set_bus_mute(0, false)
	ad_finished.emit()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## CHƯA KIỂM TRA TRÊN CRAZYGAMES THẬT: cần thử bằng QA tool của CrazyGames trước khi gửi.
## adError (kể cả "unfilled" và "adCooldown") trả false: không thưởng, chơi tiếp bình thường.
func _crazygames_request(kind: String) -> bool:
	if not Portal.is_ready:
		await Portal.ready_changed
	if not Portal.on_crazygames():
		return false
	var cbs = JavaScriptBridge.create_object("Object")
	var on_finish := JavaScriptBridge.create_callback(func(_a): _js_done.emit(true))
	var on_error := JavaScriptBridge.create_callback(func(_a): _js_done.emit(false))
	var on_start := JavaScriptBridge.create_callback(func(_a): _on_ad_started())
	_js_callbacks = [on_finish, on_error, on_start]  # giữ tham chiếu để JS gọi lại được
	cbs.adStarted = on_start
	cbs.adFinished = on_finish
	cbs.adError = on_error
	var cg = JavaScriptBridge.get_interface("CrazyGames")
	cg.SDK.ad.requestAd(kind, cbs)
	var ok: bool = await _js_done
	_js_callbacks.clear()
	return ok
