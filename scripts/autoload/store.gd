extends Node
## Mua trong ứng dụng cho bản Android, qua plugin chính thức GodotGooglePlayBilling.
## Bán một món: "full_game" (gói Trọn bộ), mua một lần: chơi các trò nhỏ không giới hạn lượt mỗi ngày và
## bỏ quảng cáo chen giữa (quảng cáo có thưởng vẫn là tuỳ chọn). Đã mua thì lưu ở khoá "no_ads" của SaveGame.
## Gói xu đã bỏ theo kế hoạch 12/12/2026 (COIN_PACKS để trống); phần code cộng xu giữ lại phòng khi bán lại.
## Lớp của plugin được tìm lúc chạy (Plugins.find), nên khi chưa cài plugin hoặc không phải
## Android thì cửa hàng ẩn đi, game vẫn chạy bình thường.
##
## Gói xu: cộng xu rồi mới báo Google "đã dùng" (consume). Mã giao dịch đã cộng được ghi lại
## trong bản lưu, nên nếu báo "đã dùng" lỗi và Google trả lại giao dịch ở lần mở sau thì
## không cộng xu hai lần.
##
## CHƯA CHẠY TRÊN MÁY ANDROID THẬT: cần tạo sản phẩm full_game trong Google Play Console và thử
## bằng tài khoản thử nghiệm (license tester), xem HUONG-DAN-LEN-PLAY.md.

signal changed                  ## giá đã tải, mua xong, hoặc khôi phục xong: menu nên vẽ lại
signal message(text: String)    ## câu báo cho người chơi (đang chờ thanh toán, lỗi...)

const FULL_GAME := "full_game"
const COIN_PACKS := {}  ## không bán gói xu (theo kế hoạch 12/12/2026); chỉ bán gói bỏ quảng cáo
const MAX_TOKENS := 50          ## giữ bao nhiêu mã giao dịch gần nhất để chống cộng trùng

var prices := {}                ## mã sản phẩm -> giá hiển thị do Google Play trả về, ví dụ "25.000 ₫"
var _client: Variant = null
var _bc: Script = null


func _ready() -> void:
	if not OS.has_feature("android"):
		return
	_bc = Plugins.find("BillingClient")
	if _bc == null:
		return
	_client = _bc.new()
	_client.connected.connect(_on_connected)
	_client.connect_error.connect(func(code, msg): push_warning("Billing không kết nối được: %s %s" % [code, msg]))
	_client.query_product_details_response.connect(_on_product_details)
	_client.query_purchases_response.connect(_on_purchases)
	_client.on_purchase_updated.connect(_on_purchases)
	_client.acknowledge_purchase_response.connect(func(_r): pass)
	_client.consume_purchase_response.connect(func(_r): pass)
	_client.start_connection()


## true khi cửa hàng dùng được (Android có cài plugin).
func available() -> bool:
	return _client != null


func can_buy_full() -> bool:
	return available() and not Ads.no_ads()


func price(id: String) -> String:
	return str(prices.get(id, ""))


func buy(id: String) -> void:
	if _client == null or price(id) == "":
		return
	var r: Dictionary = _client.purchase(id)
	if int(r.get("response_code", -1)) != _bc.BillingResponseCode.OK:
		message.emit(Lang.t("store_error"))


func _on_connected() -> void:
	var ids: Array = [FULL_GAME]
	ids.append_array(COIN_PACKS.keys())
	_client.query_product_details(ids, _bc.ProductType.INAPP)
	_client.query_purchases(_bc.ProductType.INAPP)  # khôi phục món đã mua, nhận gói xu còn treo


func _on_product_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != _bc.BillingResponseCode.OK:
		return
	for p in r.get("product_details", []):
		var id := str(p.get("product_id", ""))
		var fp := find_price(p)
		if id != "" and fp != "":
			prices[id] = fp
	changed.emit()


func _on_purchases(r: Dictionary) -> void:
	var code := int(r.get("response_code", -1))
	if code == _bc.BillingResponseCode.USER_CANCELED:
		return
	if code != _bc.BillingResponseCode.OK:
		message.emit(Lang.t("store_error"))
		return
	for p in r.get("purchases", []):
		var state := int(p.get("purchase_state", -1))
		if state == _bc.PurchaseState.PENDING:
			message.emit(Lang.t("store_pending"))
			continue
		if state != _bc.PurchaseState.PURCHASED:
			continue
		var token := str(p.get("purchase_token", ""))
		for id in p.get("product_ids", []):
			if str(id) == FULL_GAME:
				grant_full()
				if not bool(p.get("is_acknowledged", false)):
					_client.acknowledge_purchase(token)
			elif COIN_PACKS.has(str(id)):
				grant_coins(str(id), token)
				_client.consume_purchase(token)


func grant_full() -> void:
	if Ads.no_ads():
		return
	SaveGame.data["no_ads"] = true
	SaveGame.save_data()
	message.emit(Lang.t("store_thanks"))
	changed.emit()


## Cộng xu cho một giao dịch gói xu. Trả false nếu giao dịch này đã cộng rồi.
func grant_coins(id: String, token: String) -> bool:
	var tokens: Array = SaveGame.data.get("iap_tokens", [])
	if token != "" and tokens.has(token):
		return false
	tokens.append(token)
	while tokens.size() > MAX_TOKENS:
		tokens.pop_front()
	SaveGame.data["iap_tokens"] = tokens
	SaveGame.coins += int(COIN_PACKS.get(id, 0))  # setter tự lưu
	message.emit(Lang.t("store_coins", [int(COIN_PACKS.get(id, 0))]))
	changed.emit()
	return true


## Tìm giá hiển thị trong thông tin sản phẩm (khoá formatted_price ở bất kỳ tầng nào).
static func find_price(d: Variant) -> String:
	if d is Dictionary:
		if d.has("formatted_price"):
			return str(d["formatted_price"])
		for k in d:
			var r := find_price(d[k])
			if r != "":
				return r
	elif d is Array:
		for x in d:
			var r := find_price(x)
			if r != "":
				return r
	return ""
