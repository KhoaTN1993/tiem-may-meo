class_name CornerGame
extends Control
## Khung chung cho trò nhỏ ở Góc trò chơi (Ủi đồ, Xâu kim): thanh xu, tiêu đề, nút Cách chơi (?) và
## Quay lại, vùng chơi ở giữa; lần đầu vào thì ông chủ hướng dẫn (data/tutorial.json, bước = game_id).
## Lớp con đặt game_id, title, vẽ vùng chơi trong play_rect(), gọi end_run() khi hết lượt.
## Quảng cáo chỉ qua Ads.rewarded() (chơi tiếp một lần mỗi lượt, thêm lượt khi hết lượt trong ngày) và
## Ads.after_run() (khi rời màn kết quả), không chen quảng cáo khi đang chơi.
## Lượt chơi mỗi ngày: mỗi lần bắt đầu chơi dùng một lượt (GameState.use_play); hết lượt thì hỏi xem quảng cáo
## thêm lượt hoặc mua gói Trọn bộ. Bản web và bản đã mua Trọn bộ không giới hạn.

const CORNER := "res://scenes/game_corner.tscn"

var game_id := ""
var title := ""
var running := false        ## đang chơi (đồng hồ chạy, nhận chạm)
var paused := false         ## đang mở hướng dẫn/hộp thoại
var continued := false      ## đã dùng lượt chơi tiếp bằng quảng cáo trong lượt này
var status: Label           ## dòng chữ trên vùng chơi (lời khen, "Trượt!")
var info: Label             ## dòng số liệu (bộ thứ mấy, kim thứ mấy)
var help_button: Button
var _header: VBoxContainer


func _ready() -> void:
	# Nền vẽ phía sau _draw() của trò (vùng chơi vẽ trên nền, dưới phần đầu).
	UI.background(self, UI.BG).show_behind_parent = true
	_header = UI.screen_box(self, 40, 14)
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_header.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(Hud.new())
	var row := UI.hbox(16)
	var back := UI.button("‹ Quay lại", UI.GREY, 36, 104)
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.custom_minimum_size = Vector2(240, 104)
	back.pressed.connect(go_back)
	row.add_child(back)
	var head := UI.label(title, 64, UI.ROSE)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(head)
	help_button = UI.button("", UI.BLUE, 40, 104)
	help_button.custom_minimum_size = Vector2(104, 104)
	help_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var q := Icon.new("help", 72)
	q.position = Vector2(16, 14)
	help_button.add_child(q)
	help_button.pressed.connect(show_help)
	row.add_child(help_button)
	_header.add_child(row)
	info = UI.label("", 40, UI.TEXT)
	_header.add_child(info)
	status = UI.label("", 64, UI.GREEN)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status)
	resized.connect(_on_resized)
	_on_resized()
	_build()
	paused = true
	Tutorial.once(self, game_id, tutorial_targets(), _first_start)


## Vùng chơi (giữa màn hình, dưới phần đầu).
func play_rect() -> Rect2:
	return Rect2(40, 470, size.x - 80, size.y - 560)


func _on_resized() -> void:
	status.position = Vector2(0, play_rect().position.y + 10)
	status.size = Vector2(size.x, 90)
	queue_redraw()


func _first_start() -> void:
	_begin.call_deferred()


func _begin() -> void:
	while size.x < 10.0 and is_inside_tree():
		await get_tree().process_frame
	try_start()


## Bắt đầu lượt mới nếu hôm nay còn lượt, không thì hỏi xem quảng cáo thêm lượt hoặc mua Trọn bộ.
func try_start() -> void:
	if GameState.use_play(game_id):
		paused = false
		start_run()
	else:
		out_of_plays()


func out_of_plays() -> void:
	running = false
	paused = true
	var buttons: Array = []
	var ad_left := GameState.ad_plays_left(game_id)
	if ad_left > 0 and Ads.can_offer():
		buttons.append({"text": "Xem quảng cáo, thêm 1 lượt", "color": UI.GOLD, "action": _watch_for_play})
	if Store.can_buy_full():
		var price := Store.price(Store.FULL_GAME)
		buttons.append({"text": "Mua Trọn bộ · %s" % price if price != "" else "Trọn bộ: đang tải giá...", "color": UI.ROSE,
				"action": _buy_full})
	buttons.append({"text": "Về Góc trò chơi", "color": UI.GREY, "action": go_back})
	var body := "Mỗi trò có %d lượt miễn phí mỗi ngày, mai sẽ có lại." % int(GameState.corner_cfg("luot_choi").get("free_per_day", 3))
	if ad_left > 0:
		body += "\nXem quảng cáo được thêm lượt (hôm nay còn %d lần)." % ad_left
	if Store.can_buy_full():
		body += "\nGói Trọn bộ: chơi không giới hạn, không quảng cáo chen giữa."
	Dialog.open(self, "Hết lượt hôm nay", body, buttons)


func _watch_for_play() -> void:
	var ok: bool = await Ads.rewarded(game_id + "_play")
	if not is_inside_tree():
		return
	if ok and GameState.add_ad_play(game_id):
		try_start()
	else:
		UI.toast(self, "Quảng cáo chưa xem xong")
		out_of_plays()


func _buy_full() -> void:
	if not Store.changed.is_connected(_on_store_changed):
		Store.changed.connect(_on_store_changed)
	Store.buy(Store.FULL_GAME)
	out_of_plays()


## Mua Trọn bộ xong khi đang chờ ở hộp thoại hết lượt: đóng hộp thoại và chơi luôn.
func _on_store_changed() -> void:
	if not is_inside_tree() or running or not Ads.no_ads():
		return
	for d: Node in find_children("*", "", true, false):
		if d is Dialog:
			(d as Dialog).close()
	try_start()


## Lớp con: dựng thêm nút/nhãn.
func _build() -> void:
	pass


## Lớp con: chỗ để ông chủ chỉ vào khi hướng dẫn.
func tutorial_targets() -> Dictionary:
	return {}


## Lớp con: bắt đầu lượt mới (gọi lại khi bấm Chơi lại).
func start_run() -> void:
	continued = false
	running = true


func show_help() -> void:
	if paused:
		return
	paused = true
	Tutorial.replay(self, game_id, tutorial_targets(), func() -> void: paused = false)


func say(text: String, color: Color = UI.GREEN) -> void:
	status.text = text
	status.add_theme_color_override("font_color", color)
	status.modulate.a = 1.0
	var t := status.create_tween()
	t.tween_interval(0.7)
	t.tween_property(status, "modulate:a", 0.0, 0.4)


## Hết lượt: cho xem quảng cáo để chơi tiếp một lần (lớp con tự làm gì khi được), không thì kết thúc.
func offer_continue(head: String, ad_text: String, placement: String, on_granted: Callable) -> void:
	running = false
	paused = true
	if continued or not Ads.can_offer():
		paused = false
		end_run()
		return
	var watch := func() -> void:
		continued = true
		var ok: bool = await Ads.rewarded(placement)
		if not is_inside_tree():
			return
		paused = false
		if ok:
			running = true
			on_granted.call()
		else:
			UI.toast(self, "Quảng cáo chưa xem xong")
			end_run()
	var stop := func() -> void:
		paused = false
		end_run()
	Dialog.open(self, head, "Xem một quảng cáo để chơi tiếp (một lần mỗi lượt)?", [
		{"text": ad_text, "color": UI.GOLD, "action": watch},
		{"text": "Thôi, xem kết quả", "color": UI.GREY, "action": stop},
	])


## Lớp con: trả {score (để ghi kỷ lục), lines (các dòng kết quả), coins}. Phần thưởng tự cộng trong đây.
func collect_rewards() -> Dictionary:
	return {"score": 0, "lines": [], "coins": 0}


func end_run() -> void:
	running = false
	paused = true
	var r := collect_rewards()
	var score := int(r.get("score", 0))
	var best := GameState.corner_record(game_id, score)
	var coins := int(r.get("coins", 0))
	if coins > 0:
		GameState.add_reward_coins(coins)
	var lines: Array = r.get("lines", [])
	if Stamps.add("corner") > 0:
		lines.append("Thẻ tích dấu: +1 dấu (%d/%d)" % [Stamps.count(), Stamps.slots()])
	if best and score > 0:
		lines.append("Kỷ lục mới!")
		UI.sparkle(self, Vector2(size.x / 2.0, size.y * 0.4), Color("#ffd54a"), 44)
		Audio.play("star")
	else:
		lines.append("Kỷ lục: %d" % GameState.corner_best(game_id))
	var left := GameState.plays_left(game_id)
	if left < GameState.UNLIMITED:
		lines.append("Lượt miễn phí hôm nay còn: %d" % left)
	var watched := continued
	var again := func() -> void:
		await Ads.after_run(watched)
		if is_inside_tree():
			try_start()
	var leave := func() -> void:
		await Ads.after_run(watched)
		if is_inside_tree():
			go_back()
	Dialog.open(self, "Hết lượt", "\n".join(PackedStringArray(lines)), [
		{"text": "Chơi lại", "color": UI.ROSE, "action": again},
		{"text": "Về Góc trò chơi", "color": UI.GREY, "action": leave},
	])


func go_back() -> void:
	running = false
	SceneRouter.go(CORNER)
