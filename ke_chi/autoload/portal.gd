extends Node
## Cầu nối tới cổng game đang chạy bản web. Hiện chỉ có CrazyGames (SDK v3, nạp trong
## trang bởi export preset "Web CrazyGames"). Ngoài CrazyGames, mọi hàm ở đây không làm gì.
##
## Việc của lớp này:
## - init SDK và chờ xong trước khi gọi hàm khác (SDK bắt buộc)
## - báo gameplayStart / gameplayStop, không gọi trùng
## - lưu tiến trình qua Data module (CrazyGames yêu cầu khi game có tiến trình)
## - happytime khi người chơi may xong một bộ đồ cho mèo
## - kiểm tra trình chặn quảng cáo
##
## CHƯA KIỂM TRA TRÊN CRAZYGAMES THẬT: cần thử bằng QA tool trước khi gửi (xem docs CRAZYGAMES.md của repo meo-xep-chi).

signal ready_changed            ## init xong (hoặc thất bại), kể cả khi không ở CrazyGames
signal save_synced              ## đã lấy tiến trình từ CrazyGames về, menu nên vẽ lại

const SAVE_KEY := "mxc_save"

var name_id := "none"            ## "crazygames" khi chạy trên CrazyGames (hoặc localhost của SDK)
var is_ready := false
var cloud_save := false          ## Data module dùng được
var adblock := false
var device := ""                 ## "desktop", "tablet", "mobile" theo SDK; trống nếu không biết
var calls: Array[String] = []    ## ghi lại các lần báo cổng game, để kiểm tra
var _playing := false
var _want_playing := false
var _js_refs: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"):
		_set_ready()
		return
	if not _js_bool("typeof window.CrazyGames !== 'undefined' && !!window.CrazyGames.SDK"):
		_set_ready()
		return
	# Trên tên miền khác (itch.io, trang riêng) SDK ở chế độ "disabled": mọi hàm đều báo lỗi.
	var env := str(JavaScriptBridge.eval("window.CrazyGames.SDK.environment", true))
	if env == "disabled":
		_set_ready()
		return
	name_id = "crazygames"
	var on_ok := JavaScriptBridge.create_callback(func(_a): _after_init(true))
	var on_err := JavaScriptBridge.create_callback(func(_a): _after_init(false))
	_js_refs = [on_ok, on_err]
	var cg = JavaScriptBridge.get_interface("CrazyGames")
	var p = cg.SDK.init()
	p.then(on_ok, on_err)


func on_crazygames() -> bool:
	return name_id == "crazygames"


func _after_init(ok: bool) -> void:
	if not ok:
		push_warning("CrazyGames SDK init lỗi, chơi tiếp không có cổng game")
		name_id = "none"
		_set_ready()
		return
	device = _js_str("(function(){try{return window.CrazyGames.SDK.user.systemInfo.device.type}catch(e){return ''}})()")
	_load_cloud()
	_check_adblock()
	_set_ready()
	if _want_playing:
		gameplay(true)


func _set_ready() -> void:
	is_ready = true
	ready_changed.emit()


# ------------------------------------------------------------------ gameplay

## Báo người chơi bắt đầu / dừng chơi. Gọi trùng thì bỏ qua; gọi trước khi init xong thì
## nhớ lại và báo khi xong.
func gameplay(active: bool) -> void:
	_want_playing = active
	if not on_crazygames() or not is_ready or active == _playing:
		return
	_playing = active
	calls.append("gameplay:%s" % ("start" if active else "stop"))
	JavaScriptBridge.eval("try{window.CrazyGames.SDK.game.gameplay%s()}catch(e){console.warn(e)}" % ("Start" if active else "Stop"), true)


## Ăn mừng trên trang (pháo hoa). Chỉ dùng khi may xong một bộ đồ (5 màn một lần).
func happytime() -> void:
	calls.append("happytime")
	if on_crazygames() and is_ready:
		JavaScriptBridge.eval("try{window.CrazyGames.SDK.game.happytime()}catch(e){console.warn(e)}", true)


func is_mobile() -> bool:
	if device != "":
		return device == "mobile" or device == "tablet"
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


# ------------------------------------------------------------------ lưu tiến trình

## Ghi bản lưu lên CrazyGames. SaveGame gọi mỗi lần lưu.
func save_cloud(text: String) -> void:
	if not cloud_save:
		return
	var r := _js_str("(function(){try{window.CrazyGames.SDK.data.setItem(%s, %s);return 'ok'}catch(e){return String(e && (e.code||e.message)||e)}})()" % [JSON.stringify(SAVE_KEY), JSON.stringify(text)])
	if r != "ok":
		push_warning("Lưu lên CrazyGames lỗi: " + r)


## Lấy bản lưu từ CrazyGames. Có thì dùng nó (đồng bộ giữa các máy);
## chưa có mà máy này đã chơi thì đẩy bản trên máy lên, để người chơi cũ không mất tiến trình.
func _load_cloud() -> void:
	var r := _js_str("(function(){try{var v=window.CrazyGames.SDK.data.getItem(%s);return v===null?'__NONE__':String(v)}catch(e){return '__ERR__'+String(e && (e.code||e.message)||e)}})()" % JSON.stringify(SAVE_KEY))
	if r.begins_with("__ERR__"):
		# thường là dataModuleDisabled: chưa chọn "Progress Save" khi gửi game
		push_warning("CrazyGames Data module không dùng được: " + r.substr(7))
		return
	cloud_save = true
	if r == "__NONE__":
		if int(SaveGame.data.get("levels_played", 0)) > 0:
			save_cloud(JSON.stringify(SaveGame.data))
		return
	if SaveGame.apply_text(r):
		SaveGame.save_local()
		save_synced.emit()


func _check_adblock() -> void:
	var on_res := JavaScriptBridge.create_callback(func(a): adblock = a.size() > 0 and bool(a[0]))
	var on_err := JavaScriptBridge.create_callback(func(_a): adblock = false)
	_js_refs.append_array([on_res, on_err])
	var cg = JavaScriptBridge.get_interface("CrazyGames")
	var p = cg.SDK.ad.hasAdblock()
	p.then(on_res, on_err)


func _js_bool(expr: String) -> bool:
	return bool(JavaScriptBridge.eval(expr, true))


func _js_str(expr: String) -> String:
	var v: Variant = JavaScriptBridge.eval(expr, true)
	return "" if v == null else str(v)
