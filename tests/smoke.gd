extends Node
## Chạy cả game không màn hình qua các autoload, như người chơi thật:
## godot --headless --path . res://tests/smoke.tscn
## Dùng file lưu riêng (smoke_*.json) để không đụng tiến trình thật.

var failures := 0
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)
		print("FAIL: ", msg)


func _ready() -> void:
	GameState.save_path = "user://smoke_shop.json"
	SaveGame.path = "user://smoke_ke_chi.json"
	for p in [GameState.save_path, SaveGame.path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.reset_all()
	SaveGame.load_data()
	Ads.stub_delay = 0.05
	Ads.last_run_ad_time = 1.0e9  # tắt quảng cáo chuyển lượt cho các kiểm tra khác; _test_plays bật lại
	Visitors.enabled = false  # mèo hiếm chỉ bật trong _test_visitors
	# Không cho đổi màn thật: SceneRouter.go() sẽ thay luôn màn kiểm tra này và làm nó dừng giữa chừng.
	SceneRouter.set("_busy", true)
	await _run()
	print("--- smoke: %d checks, %d failures ---" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _frames(n: int = 2) -> void:
	for _i in n:
		await get_tree().process_frame


func _open(path: String) -> Control:
	var node: Control = load(path).instantiate()
	add_child(node)
	await _frames(3)
	return node


func _tuts(node: Node) -> Array:
	return node.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Tutorial)


func _dialogs(node: Node) -> Array:
	return node.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Dialog)


func _close(node: Node) -> void:
	node.queue_free()
	await _frames()


func _run() -> void:
	GameState.all_games_open = true
	Welcome.enabled = false
	await _test_all_scenes()
	await _test_corner()
	await _test_shared_coins()
	await _test_ke_chi_menu()
	await _test_ke_chi_game()
	await _test_rare_colors()
	_test_difficulty()
	await _test_retry_dialog()
	await _test_left_customer()
	await _test_iron()
	await _test_needle()
	await _test_memory()
	await _test_challenge()
	await _test_patchwork()
	await _test_buttons()
	await _test_lost_items()
	await _test_beads()
	await _test_gift()
	await _test_help()
	_test_corner_perks()
	await _test_plays()
	await _test_visitors()
	await _test_helper()
	await _test_stamps()
	await _test_album()
	_test_reset()


## Mọi màn đều dựng được (lỗi script sẽ hiện trong log và làm hỏng kiểm tra).
func _test_all_scenes() -> void:
	GameState.ensure_demo_order()
	var scenes := [
		"res://scenes/main_menu.tscn", "res://scenes/game_corner.tscn", "res://scenes/shop.tscn",
		"res://scenes/corner/ui_do.tscn", "res://scenes/corner/xau_kim.tscn", "res://scenes/corner/nho_so_do.tscn", "res://scenes/corner/thu_thach.tscn", "res://scenes/corner/ghep_vai.tscn", "res://scenes/corner/ghep_cuc.tscn", "res://scenes/corner/tim_do.tscn", "res://scenes/corner/hat_cuom.tscn", "res://scenes/corner/goi_qua.tscn",
		"res://scenes/order_select.tscn", "res://scenes/minigame_runner.tscn", "res://scenes/fitting_room.tscn",
		"res://scenes/upgrades.tscn", "res://scenes/decor.tscn", "res://scenes/regulars.tscn", "res://scenes/collection.tscn", "res://scenes/album.tscn",
		"res://scenes/story_book.tscn", "res://scenes/free_tryon.tscn", "res://scenes/visit_shop.tscn",
		"res://scenes/about.tscn", "res://scenes/help.tscn", "res://scenes/minigames/measure.tscn", "res://scenes/minigames/cut.tscn",
		"res://scenes/minigames/sew.tscn", "res://ke_chi/menu.tscn", "res://ke_chi/game.tscn",
	]
	for path: String in scenes:
		var node := await _open(path)
		check(node.get_child_count() > 0, "dựng được " + path)
		await _close(node)
	Music.stop()
	Audio.suspend_music(false)


func _test_corner() -> void:
	var keep_served := GameState.total_served
	var keep_done := GameState.tutorial_done
	GameState.total_served = 0
	GameState.tutorial_done = false
	var menu := await _open("res://scenes/main_menu.tscn")
	check(menu.tiles.keys() == ["corner", "settings"], "lần đầu mở: màn đầu có nút Chơi, Trò chơi và Cài đặt")
	check(menu._play.text == "Bắt đầu", "lần đầu mở: nút lớn là Bắt đầu")
	check(_tuts(menu).is_empty(), "lần đầu mở: chưa chỉ dẫn biểu tượng")
	await _close(menu)
	GameState.total_served = 3
	GameState.tutorial_done = true
	GameState.guide_seen = []
	menu = await _open("res://scenes/main_menu.tscn")
	check(menu.tiles.has("corner") and menu.tiles.has("daily") and menu.tiles.has("book"), "chơi được 3 đơn: mở Việc hôm nay, Trò chơi, Sổ tay")
	await get_tree().process_frame
	check(_tuts(menu).size() == 1, "biểu tượng mới mở: ông chủ chỉ vào")
	check(not GameState.guide_wants("menu_daily"), "chỉ dẫn Việc hôm nay đã đánh dấu xem")
	for t: Node in _tuts(menu):
		(t as Tutorial)._close()
	await get_tree().process_frame
	await get_tree().process_frame
	check(not GameState.guide_wants("menu_book"), "xong cái này thì chỉ tiếp cái sau")
	await _close(menu)
	for id: String in ["menu_daily", "menu_book", "menu_corner"]:
		GameState.guide_mark_seen(id)
	menu = await _open("res://scenes/main_menu.tscn")
	await get_tree().process_frame
	check(_tuts(menu).is_empty(), "đã xem hết thì không chỉ lại")
	menu.open_book()
	check(_dialogs(menu).size() == 1, "Sổ tay mở hộp chọn")
	await _close(menu)
	GameState.total_served = keep_served
	GameState.tutorial_done = keep_done
	await _test_unlocks()
	var corner := await _open("res://scenes/game_corner.tscn")
	check(corner.buttons.size() == corner.GAMES.size(), "Góc trò chơi có đủ thẻ trò")
	check(not corner.buttons["shop"].disabled and not corner.buttons["ke_chi"].disabled, "Tiệm may và Kệ chỉ bấm được")
	check(not corner.buttons["ui_do"].disabled and not corner.buttons["xau_kim"].disabled, "Ủi đồ và Xâu kim bấm được")
	check(not corner.buttons["nho_so_do"].disabled and corner.buttons["sap_co"].disabled, "Nhớ số đo bấm được, ô sắp có thì chưa")
	await _close(corner)


## Giới thiệu lần đầu và trò nhỏ mở dần theo số khách.
func _test_unlocks() -> void:
	var keep_served := GameState.total_served
	var keep_done := GameState.tutorial_done
	var keep_seen: Array = GameState.guide_seen.duplicate()
	GameState.all_games_open = false
	Welcome.enabled = true
	GameState.total_served = 0
	GameState.tutorial_done = false
	GameState.guide_seen = []
	var menu := await _open("res://scenes/main_menu.tscn")
	await _frames(2)
	var ws := menu.find_children("*", "Welcome", true, false)
	check(ws.size() == 1, "lần đầu mở game: hiện giới thiệu")
	if ws.size() == 1:
		var w: Welcome = ws[0]
		check(w.page_text(2).contains("10 trò") and w.page_text(2).contains("3 khách"), "trang 3 nói có bao nhiêu trò và cách mở")
		w.next()
		w.next()
		check(w.page == 2 and w.next_button.text == "Bắt đầu thôi!" and not w.skip_button.visible, "trang cuối có nút Bắt đầu")
		w.close()
		check(not GameState.guide_wants("welcome"), "xem xong giới thiệu thì không tự mở lại")
	await _close(menu)
	check(not GameState.game_unlocked("ke_chi") and GameState.next_game().get("id") == "ke_chi" and int(GameState.next_game().get("left", 0)) == 3, "chưa may khách nào: trò đầu cần 3 khách")
	GameState.total_served = 4
	check(GameState.game_unlocked("ke_chi") and GameState.game_unlocked("ui_do") and not GameState.game_unlocked("xau_kim"), "4 khách: mở Kệ chỉ và Ủi đồ")
	var c: Control = await _open("res://scenes/game_corner.tscn")
	check(not c.buttons["ui_do"].disabled and c.buttons["xau_kim"].disabled and str(c.buttons["xau_kim"].text).contains("5 khách"), "trò chưa mở có khóa và ghi số khách cần")
	check(c.next_label.text.contains("Xâu kim") and c.next_label.text.contains("1 khách"), "ghi trò tiếp theo và còn bao nhiêu khách")
	check(GameState.games_unseen() == 0, "vào Góc trò chơi thì hết chấm đỏ")
	await _close(c)
	GameState.order = {}
	GameState.ensure_demo_order()
	GameState.new_games.clear()
	var res := GameState.finish_order()
	if not bool(res.get("left", false)):
		check(GameState.new_games == ["Xâu kim"] and GameState.games_unseen() == 1, "may xong khách thứ 5: báo mở Xâu kim")
	GameState.new_games.clear()
	GameState.clear_order()
	GameState.total_served = keep_served
	GameState.tutorial_done = keep_done
	GameState.guide_seen = keep_seen
	GameState.all_games_open = true
	Welcome.enabled = false


func _test_shared_coins() -> void:
	GameState.change_coins(500 - GameState.coins)
	check(SaveGame.coins == 500, "Kệ chỉ đọc đúng xu của tiệm")
	SaveGame.coins += 25
	check(GameState.coins == 525, "Kệ chỉ cộng xu vào ví tiệm")
	check(SaveGame.spend(100) and GameState.coins == 425, "Kệ chỉ tiêu xu từ ví tiệm")
	check(not SaveGame.spend(10000) and GameState.coins == 425, "không đủ xu thì không trừ")
	GameState.change_coins(-99999)
	check(GameState.coins == 0, "xu không xuống dưới 0")
	GameState.change_coins(300)
	var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path))
	check(on_disk is Dictionary and int(on_disk["coins"]) == 300, "xu chung được lưu vào file của tiệm")


func _test_ke_chi_menu() -> void:
	var m := await _open("res://ke_chi/menu.tscn")
	check(Audio._suspended, "vào Kệ chỉ thì tạm tắt nhạc tiệm")
	m.open_wardrobe()
	await _frames()
	check(m.dialog != null, "mở được tủ đồ")
	m.go_back()
	await _frames()
	check(m.dialog == null, "nút Quay lại đóng tủ đồ")
	check(not m._shop.visible, "không có plugin thì ẩn gói bỏ quảng cáo")
	await _close(m)
	Music.stop()
	Audio.suspend_music(false)
	check(not Audio._suspended, "bật lại được nhạc tiệm")


func _test_ke_chi_game() -> void:
	# Ép một việc hôm nay loại Kệ chỉ để kiểm tra tiến độ
	Daily.refresh()
	var tasks: Array = Daily.tasks()
	tasks[0] = {"type": "ke_chi", "n": 2, "param": "", "min_score": 90, "reward": 30,
		"text": "Thắng 2 màn Kệ chỉ", "progress": 0, "claimed": false}
	# Việc khác trong ngày (đổi theo ngày) có thể đã xong ở kiểm tra trước; chỉ xét việc xong trong Kệ chỉ.
	Daily.just_completed.clear()
	var game := await _open("res://ke_chi/game.tscn")
	var board: Board = game.board
	board.animate = false
	check(game.level == 1, "Kệ chỉ bắt đầu từ màn 1")
	check(game.tutorial and board.guide.size() == 2, "màn 1 lần đầu có tay chỉ nước đi")

	# Gợi ý trả bằng xu của tiệm
	var coins0 := GameState.coins
	game._on_hint()
	await _frames()
	check(game.popup_buttons.has("coins"), "hộp thoại gợi ý hiện")
	game.popup_buttons["coins"].pressed.emit()
	await _frames()
	check(GameState.coins == coins0 - game.HINT_COST, "gợi ý trừ xu của tiệm")

	# Thêm trục bằng quảng cáo giả
	var tubes0: int = game.puzzle.tube_count()
	game._on_add_tube()
	await _frames()
	game.popup_buttons["ad"].pressed.emit()
	await get_tree().create_timer(0.2).timeout
	check(game.puzzle.tube_count() == tubes0 + 1, "thêm trục sau khi xem quảng cáo")
	game._on_restart()

	# Giải màn 1..7 bằng bộ giải, qua đường chạm như người chơi
	for lv in range(1, 8):
		check(game.level == lv, "đang ở màn %d" % lv)
		var before := GameState.coins
		var s: Array = Solver.solve(game.puzzle)
		for mv in s:
			board.handle_tap(mv[0])
			board.handle_tap(mv[1])
		check(game.won, "thắng màn %d" % lv)
		check(GameState.coins > before, "thắng màn %d được cộng xu vào tiệm" % lv)
		await _frames()
		check(game.popup_buttons.has("next"), "bảng thắng màn %d hiện" % lv)
		game.popup_buttons["x3" if lv == 2 else "next"].pressed.emit()
		await get_tree().create_timer(0.2).timeout
		await _frames()
	check(SaveGame.level == 8, "đã lưu màn 8 của Kệ chỉ")
	check(GameState.color_unlocked("bac_ha") and GameState.rare_spools("tim") == 3, "thắng 7 màn Kệ chỉ: mở màu bạc hà, tím được 3/4 cuộn")
	check(Ads.calls.has("rewarded:win_x3"), "nhận x3 gọi quảng cáo có thưởng")
	check(Ads.calls.has("interstitial:6"), "quảng cáo chuyển màn đầu tiên ở màn 6")
	check(Daily.is_done(Daily.tasks()[0]), "thắng Kệ chỉ tính vào việc hôm nay")
	check(Daily.just_completed.is_empty(), "việc xong ở Kệ chỉ không dồn vào thông báo phòng thử đồ")
	game.go_back()
	await _frames()

	# File lưu Kệ chỉ riêng, không đụng file tiệm
	var kc: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveGame.path))
	check(kc is Dictionary and int(kc["level"]) == 8 and not (kc as Dictionary).has("coins"), "Kệ chỉ lưu màn ở file riêng, không giữ xu riêng")
	var shop: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path))
	check(shop is Dictionary and not (shop as Dictionary).has("level"), "file tiệm không bị Kệ chỉ ghi đè")
	await _close(game)
	Music.stop()
	Audio.suspend_music(false)


func _test_reset() -> void:
	SaveGame.data["no_ads"] = true
	GameState.reset_all()
	check(SaveGame.level == 1 and GameState.coins == 0, "chơi lại từ đầu xoá cả tiến trình Kệ chỉ")
	check(bool(SaveGame.data["no_ads"]), "chơi lại từ đầu vẫn giữ gói Trọn bộ đã mua")


func _plain_order(right: bool, score: int, rush: bool = false) -> void:
	var cid := str((Data.customers[0] as Dictionary).get("id", "bin"))
	GameState.order = {
		"customer": cid,
		"request": {"garment": "vest", "fabric": "cotton", "color": "navy", "text": "thử"},
		"choice": {}, "scores": {}, "rush": rush,
	}
	if right:
		GameState.set_choice("vest", "cotton", "navy")
	else:
		GameState.set_choice("quan_tay", "kaki", "do")
	for id: String in GameState.MINIGAMES:
		GameState.set_minigame_score(id, score)


## Độ khó đợt 1: trượt bước, lượt làm lại, khách bỏ về, đơn gấp, chuỗi 3 sao, gấp đôi xu, Thư thả.
func _test_difficulty() -> void:
	GameState.reset_all()
	check(not Data.difficulty.is_empty(), "đọc được data/difficulty.json")
	check(GameState.fail_score() < 0, "ngày 1 chưa có trượt bước")
	GameState.day = 3
	check(GameState.fail_score() == 50, "từ ngày 2 có trượt bước dưới 50 điểm")
	GameState.set_relaxed(true)
	check(GameState.fail_score() < 0, "Thư thả: không trượt bước")
	GameState.set_relaxed(false)
	check(GameState.free_retries_left() == 2, "2 lượt làm lại miễn phí mỗi ngày")
	check(GameState.use_free_retry() and GameState.use_free_retry(), "dùng được 2 lượt")
	check(not GameState.use_free_retry() and GameState.free_retries_left() == 0, "hết lượt thì không dùng được")
	GameState.start_new_day()
	check(GameState.free_retries_left() == 2, "sang ngày mới có lại lượt làm lại")

	# Tham số mini-game: khó dần theo ngày, theo kiểu đồ và loại vải.
	_plain_order(true, 90)
	GameState.day = 1
	var p1 := GameState.minigame_params()
	GameState.day = 15
	var p15 := GameState.minigame_params()
	check(float(p15["speed"]) > float(p1["speed"]), "thước chạy nhanh hơn ở ngày 15")
	check(float(p15["zone_width"]) < float(p1["zone_width"]), "vùng xanh hẹp hơn ở ngày 15")
	check(float(p15["sew_speed"]) > float(p1["sew_speed"]), "máy may nhanh hơn ở ngày 15")
	check((p15["measure_parts"] as Array).has("ngực"), "vest đo ngực")
	check((p15["cut_shape"] as Array).size() >= 4, "vest có đường phấn riêng")
	GameState.set_choice("ao_dai", "lua", "do")
	var pl := GameState.minigame_params()
	check(float(pl["sew_tolerance"]) < float(p15["sew_tolerance"]), "lụa khó may hơn cotton")
	check((pl["measure_parts"] as Array).has("tà áo"), "áo dài đo tà áo")
	GameState.order["rush"] = true
	check(float(GameState.minigame_params()["time_factor"]) < 1.0, "đơn gấp ít thời gian hơn")
	GameState.set_relaxed(true)
	var pr := GameState.minigame_params()
	check(float(pr["zone_width"]) > float(pl["zone_width"]), "Thư thả: vùng xanh rộng hơn")
	GameState.set_relaxed(false)
	for n in 12:
		GameState.total_served = n
		if GameState._roll_rush():
			check((n + 1) % 4 == 0, "đơn gấp cứ 4 khách một lần")
	GameState.day = 2
	GameState.total_served = 3
	check(not GameState._roll_rush(), "chưa có đơn gấp trước ngày 4")

	# Khách bỏ về và xin may lại.
	GameState.day = 5
	GameState.served_today = 0
	var coins_before := GameState.coins
	var total_before := GameState.total_served
	_plain_order(false, 10)
	var r := GameState.finish_order()
	check(bool(r.get("left", false)) and int(r["stars"]) == 0 and int(r["coins"]) == 0, "may quá ẩu thì khách bỏ về, 0 sao 0 xu")
	check(GameState.coins == coins_before and GameState.total_served == total_before, "khách bỏ về không cộng xu và không tính khách đã may")
	check(GameState.served_today == 1, "khách bỏ về vẫn tính là một lượt trong ngày")
	check(GameState.can_redo_order(), "được xin may lại")
	check(GameState.redo_order() and GameState.has_open_order() and GameState.served_today == 0, "may lại: mở lại đơn, trả lại lượt")
	for id: String in GameState.MINIGAMES:
		GameState.set_minigame_score(id, 100)
	r = GameState.finish_order()
	check(not bool(r.get("left", false)), "may lại tốt thì khách nhận đồ")
	check(not GameState.can_redo_order(), "mỗi đơn chỉ xin may lại một lần")
	GameState.set_relaxed(true)
	_plain_order(false, 10)
	check(not bool(GameState.finish_order().get("left", false)), "Thư thả: khách không bỏ về")
	GameState.set_relaxed(false)

	# Chuỗi 3 sao và đơn gấp.
	GameState.combo = 0
	_plain_order(true, 100)
	var a := GameState.finish_order()
	_plain_order(true, 100, true)
	var b := GameState.finish_order()
	check(int(a.get("combo_bonus", 0)) == 0 and int(b.get("combo_bonus", 0)) == 10, "đơn 3 sao thứ 2 liên tiếp có thưởng chuỗi")
	check(int(b.get("rush_bonus", 0)) > 0, "đơn gấp được 2 sao trở lên có thưởng thêm")
	_plain_order(true, 30)
	GameState.finish_order()
	check(GameState.combo == 0, "đơn dưới 3 sao làm mất chuỗi")

	# Gấp đôi xu cuối ngày.
	check(GameState.can_double_day(), "có xu trong ngày thì được nhận gấp đôi")
	var before := GameState.coins
	var add := GameState.double_day_coins()
	check(add == GameState.day_coins and GameState.coins == before + add, "nhận gấp đôi cộng đúng số xu trong ngày")
	check(not GameState.can_double_day() and GameState.double_day_coins() == 0, "mỗi ngày nhận gấp đôi một lần")


## Màn may: bước chưa đạt thì hiện hộp làm lại; bấm làm lại miễn phí thì chơi lại bước đó.
func _test_retry_dialog() -> void:
	GameState.reset_all()
	GameState.day = 3
	_plain_order(true, 90)
	var runner := await _open("res://scenes/minigame_runner.tscn")
	runner.call("_on_finished", 10)
	await _frames()
	var retry: Button = null
	var keep: Button = null
	for btn in runner.find_children("*", "Button", true, false):
		if (btn as Button).text == "Làm lại (miễn phí)":
			retry = btn
		elif (btn as Button).text.begins_with("Giữ điểm"):
			keep = btn
	check(retry != null and keep != null, "bước dưới 50 điểm hiện nút làm lại và giữ điểm")
	if retry:
		retry.pressed.emit()
		await _frames()
		check(GameState.free_retries_left() == 1 and int(runner.get("_step")) == 0, "làm lại miễn phí: còn 1 lượt, vẫn ở bước Đo")
	GameState.retries_used = 2
	GameState.retry_day = GameState.day
	runner.call("_on_finished", 10)
	await _frames()
	var ad_btn: Button = null
	for btn in runner.find_children("*", "Button", true, false):
		if (btn as Button).text == "Xem quảng cáo để làm lại":
			ad_btn = btn
	check(ad_btn != null, "hết lượt miễn phí thì mời xem quảng cáo để làm lại")
	if ad_btn:
		Ads.calls.clear()
		ad_btn.pressed.emit()
		await get_tree().create_timer(0.3).timeout
		check(Ads.calls.has("rewarded:retry_step") and int(runner.get("_step")) == 0, "xem quảng cáo xong thì làm lại bước đó")
	# Có phiếu làm lại (từ Tìm đồ thất lạc): dùng phiếu thay cho quảng cáo.
	GameState.corner_state["retry_tickets"] = 1
	runner.call("_on_finished", 10)
	await _frames()
	var ticket_btn: Button = null
	for btn in runner.find_children("*", "Button", true, false):
		if (btn as Button).text == "Làm lại (dùng 1 phiếu)":
			ticket_btn = btn
	check(ticket_btn != null, "hết lượt miễn phí mà có phiếu làm lại thì mời dùng phiếu")
	if ticket_btn:
		ticket_btn.pressed.emit()
		await _frames()
		check(GameState.retry_tickets() == 0 and int(runner.get("_step")) == 0, "dùng phiếu: mất 1 phiếu, làm lại bước đó")
	runner.call("_on_finished", 80)
	await _frames()
	var plain_next := false
	for btn in runner.find_children("*", "Button", true, false):
		if (btn as Button).text == "Tiếp":
			plain_next = true
	check(plain_next, "bước đạt điểm thì chỉ có nút Tiếp")
	await _close(runner)
	# Đường phấn theo kiểu đồ ở bước Cắt.
	var cut: Minigame = load("res://scenes/minigames/cut.tscn").instantiate()
	cut.setup({"cut_shape": Data.cut_shapes["pants"], "time_factor": 0.75})
	add_child(cut)
	await _frames()
	check((cut.get("_shape") as Array).size() == (Data.cut_shapes["pants"] as Array).size(), "bước Cắt dùng đường phấn của quần")
	check(is_equal_approx(float(cut.get("_duration")), 7.5), "đơn gấp: bước Cắt còn 7,5 giây")
	await _close(cut)


## Phòng thử đồ: khách bỏ về thì có hộp mời xem quảng cáo để may lại.
func _test_left_customer() -> void:
	GameState.reset_all()
	GameState.day = 5
	_plain_order(false, 5)
	var room := await _open("res://scenes/fitting_room.tscn")
	await get_tree().create_timer(2.0).timeout
	var redo: Button = null
	for btn in room.find_children("*", "Button", true, false):
		if (btn as Button).text == "Xem quảng cáo, may lại":
			redo = btn
	check(redo != null, "khách bỏ về: có nút xem quảng cáo để may lại")
	if redo:
		redo.pressed.emit()
		await get_tree().create_timer(0.3).timeout
		check(Ads.calls.has("rewarded:redo_order") and GameState.has_open_order(), "xem quảng cáo xong thì đơn được may lại")
	await _close(room)
	GameState.clear_order()


## Bấm nút trong node có chữ bắt đầu bằng prefix. Trả true nếu có nút đó.
func _press(node: Node, prefix: String) -> bool:
	for btn in node.find_children("*", "Button", true, false):
		if (btn as Button).text.begins_with(prefix) and (btn as Button).is_visible_in_tree():
			(btn as Button).pressed.emit()
			return true
	return false


## Trò Ủi đồ: hướng dẫn lần đầu, ủi phẳng, cháy vải, nguội thì xem quảng cáo hâm nóng, hết lượt có thưởng.
func _test_iron() -> void:
	GameState.reset_all()
	var g: Control = await _open("res://scenes/corner/ui_do.tscn")
	await _frames(3)
	check(_tuts(g).size() == 1 and not g.running, "Ủi đồ lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	check(g.running and g.level == 1, "xem hướng dẫn xong thì bắt đầu bộ 1")
	check(g.wrinkles.size() == 3, "bộ 1 có 3 nếp nhăn")
	check(absf(g.heat - g.heat_max) < 0.5, "bàn ủi nóng đầy lúc đầu")
	for w: Dictionary in g.wrinkles:
		var k := 0
		while float(w["hp"]) > 0.0 and k < 40:
			g.apply_iron((w["pos"] as Vector2) + Vector2(8.0 * (k % 2), 0), 0.1)
			k += 1
	check(g.rounds_done == 1, "ủi phẳng hết nếp thì xong bộ")
	await get_tree().create_timer(1.2).timeout
	check(g.level == 2 and g.wrinkles.size() == 4, "bộ 2 nhiều nếp hơn")
	check(g.heat_max < float(Data.corner["ui_do"]["heat_seconds"]), "bộ 2 bàn ủi nguội nhanh hơn")
	var spot: Vector2 = g.wrinkles[0]["pos"]
	for k in 6:
		g.apply_iron(spot, 0.3)
	check(g.scorches.size() >= 1, "giữ bàn ủi đứng yên thì cháy vải")
	g.ironing = false
	Ads.stub_delay = 0.05
	g.heat = 0.01
	g.step(0.05)
	check(not g.running, "bàn ủi nguội thì dừng")
	check(_press(g, "Xem quảng cáo: hâm nóng"), "nguội lần đầu: mời xem quảng cáo để hâm nóng")
	await get_tree().create_timer(0.3).timeout
	check(Ads.calls.has("rewarded:ui_do_heat") and g.running and g.heat > 5.0, "xem quảng cáo xong: bàn ủi nóng lại, chơi tiếp")
	g.heat = 0.01
	g.step(0.05)
	await _frames(2)
	check(not _press(g, "Xem quảng cáo: hâm nóng"), "mỗi lượt chỉ hâm nóng bằng quảng cáo một lần")
	check(GameState.corner_best("ui_do") == 1 and GameState.flat_items() == 1, "hết lượt: ghi kỷ lục và được đồ phẳng phiu")
	check(GameState.coins > 0, "hết lượt: được xu")
	check(_press(g, "Chơi lại"), "có nút Chơi lại")
	await _frames(2)
	check(g.running and g.level == 1 and g.rounds_done == 0, "chơi lại từ bộ 1")
	await _close(g)
	g = await _open("res://scenes/corner/ui_do.tscn")
	await _frames(4)
	check(_tuts(g).is_empty() and g.running, "lần sau vào không hướng dẫn lại")
	g.show_help()
	await _frames(2)
	check(_tuts(g).size() == 1 and g.paused, "nút ? mở lại cách chơi và tạm dừng")
	await _close(g)


## Trò Xâu kim: xâu trúng, trượt, hết mạng thì xem quảng cáo thêm mạng, thưởng cuộn chỉ.
func _test_needle() -> void:
	GameState.reset_all()
	GameState.guide_mark_seen("xau_kim")
	var g: Control = await _open("res://scenes/corner/xau_kim.tscn")
	await _frames(4)
	check(g.running and g.lives == 3, "Xâu kim: bắt đầu với 3 mạng")
	g.speed = 0.0
	var w0: float = g.eye_w
	for k in 5:
		g._phase = 0.0
		g.eye_x = 0.5
		g._wait = 0.0
		g.tap()
	check(g.threaded == 5, "chạm đúng lúc lỗ kim trên sợi chỉ thì xâu được")
	check(g.eye_w < w0 and g.speed > 0.0, "xâu càng nhiều thì lỗ nhỏ lại, kim nhanh hơn")
	g.speed = 0.0
	for k in 3:
		g._phase = PI / 2.0
		g.eye_x = 0.9
		g._wait = 0.0
		g.tap()
	check(g.lives == 0 and not g.running, "trượt 3 lần thì hết mạng")
	Ads.stub_delay = 0.05
	check(_press(g, "Xem quảng cáo: thêm 1 mạng"), "hết mạng: mời xem quảng cáo thêm mạng")
	await get_tree().create_timer(0.3).timeout
	check(g.running and g.lives == 1, "xem xong được thêm 1 mạng")
	g.speed = 0.0
	g._phase = PI / 2.0
	g.eye_x = 0.9
	g._wait = 0.0
	g.tap()
	await _frames(2)
	check(not _press(g, "Xem quảng cáo: thêm 1 mạng"), "mỗi lượt chỉ thêm mạng một lần")
	check(GameState.spools() == 1 and GameState.corner_best("xau_kim") == 5, "5 kim: được 1 cuộn chỉ, ghi kỷ lục")
	await _close(g)


## Phần thưởng của Góc trò chơi dùng được trong tiệm; việc hôm nay đếm đúng.
func _test_memory() -> void:
	GameState.guide_seen = []
	var keep_coins := GameState.coins
	var g: Control = await _open("res://scenes/corner/nho_so_do.tscn")
	check(_tuts(g).size() == 1 and not g.running, "Nhớ số đo lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	check(g.running and g.phase == "show" and g.items.size() == 2, "khách đầu đọc 2 số đo")
	check(g.customer_id != "", "có khách đọc số")
	g.timer = 0.0
	await _frames(2)
	check(g.phase == "ask" and g.choices.has(int(g.items[0]["value"])), "hết giờ đọc thì hỏi, có số đúng trong các lựa chọn")
	check(g.choices.size() == 3, "khách đầu có 3 lựa chọn")
	var cid: String = g.customer_id
	var pts := Friends.points(cid)
	check(g.answer(int(g.items[0]["value"])) and g.current == 1, "chọn đúng thì hỏi chỗ tiếp")
	g.answer(int(g.items[1]["value"]))
	check(g.served == 1 and g.phase == "wait", "nhớ đúng hết: xong một khách")
	g.timer = 0.0
	await _frames(2)
	check(g.phase == "show", "rồi khách sau vào")
	g.served = 4
	check(g.item_count() == 4 and g.spread() < 6, "khách sau đọc nhiều số hơn, số gần nhau hơn")
	g.served = 1
	g.timer = 0.0
	await _frames(2)
	var wrong := int(g.items[0]["value"]) + 1
	check(not g.answer(wrong) and g.lives == 2, "chọn sai mất một tim")
	g.timer = 0.0
	await _frames(2)
	g.timer = 0.0
	await _frames(2)
	g.timer = 0.0
	await _frames(2)
	check(g.lives == 1, "hết giờ trả lời cũng mất tim")
	g.lives = 1
	var calls := Ads.calls.size()
	g.phase = "ask"
	g.answer(-5)
	await _frames()
	check(_dialogs(g).size() == 1, "hết tim: hỏi xem quảng cáo chơi tiếp")
	_press(g, "Thôi")
	await _frames(3)
	check(Ads.calls.size() == calls, "không ép xem quảng cáo")
	check(GameState.corner_best("nho_so_do") == 1, "ghi kỷ lục số khách")
	check(Friends.points(cid) == pts + 1, "khách nhớ đúng được thêm điểm thân thiết")
	check(GameState.coins > keep_coins, "được xu")
	await _close(g)
	g = await _open("res://scenes/corner/nho_so_do.tscn")
	check(_tuts(g).is_empty() and g.running, "lần sau vào không hướng dẫn lại")
	await _close(g)


func _test_challenge() -> void:
	GameState.guide_seen = []
	var g: Control = await _open("res://scenes/corner/thu_thach.tscn")
	check(_tuts(g).size() == 1 and not g.running, "Thử thách lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	check(g.running and g.kind() == "cut" and is_instance_valid(g.game), "mảnh đầu là Cắt")
	g.on_piece(95)
	check(g.piece == 1 and int(g.gained["scissors"]) == 1, "cắt từ 90 điểm: qua mảnh, được kéo vàng")
	await get_tree().create_timer(1.1).timeout
	await _frames()
	check(g.kind() == "sew" and g.game.get_script().resource_path.ends_with("sew.gd"), "mảnh sau là May")
	check(GameState.challenge_pass(5) > GameState.challenge_pass(0), "mảnh sau cần điểm cao hơn")
	g.on_piece(10)
	check(g.lives == 2 and g.piece == 1, "dưới điểm cần đạt: mất một tim")
	g.lives = 1
	await get_tree().create_timer(1.3).timeout
	g.on_piece(5)
	await _frames()
	check(_dialogs(g).size() == 1, "hết tim: hỏi xem quảng cáo chơi tiếp")
	_press(g, "Thôi")
	await _frames(3)
	check(GameState.golds("scissors") == 1 and GameState.corner_best("thu_thach") == 1, "hết lượt: giữ kéo vàng, ghi kỷ lục")
	await _close(g)
	GameState.add_gold("needle", 1)
	GameState.order = {}
	GameState.ensure_demo_order()
	var p := GameState.minigame_params()
	check(float(p.get("cut_slack", 0.0)) > 0.0 and bool(p.get("gold_needle", false)), "đơn ở tiệm dùng kéo vàng và kim vàng")
	check(GameState.golds("scissors") == 0 and GameState.golds("needle") == 0, "mỗi đơn dùng một món")
	var p2 := GameState.minigame_params()
	check(float(p2.get("cut_slack", 0.0)) > 0.0, "cả đơn đó vẫn được kéo vàng")
	GameState.order = {}


## Ghép mảnh vải: ghép kín tấm chăn, được mảnh vải hiếm, đủ mảnh mở họa tiết cho đơn ở tiệm.
func _test_patchwork() -> void:
	GameState.guide_seen = []
	var g: Control = await _open("res://scenes/corner/ghep_vai.tscn")
	check(_tuts(g).size() == 1 and not g.running, "Ghép mảnh vải lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	var q: Quilt = g.quilt
	check(g.running and q.w * q.h == 9 and not q.is_done(), "tấm đầu là khung 3x3 còn trống")
	var v = g.view
	# Kéo mảnh đầu ở khay vào đúng chỗ của nó trên khung bằng thao tác chạm.
	v._layout_tray()
	var first: Array = v._slots[0]
	var i: int = first[0]
	var want := Quilt.normalize(q.pieces[i]["answer"])
	while q.pieces[i]["shape"] != want:
		q.rotate_piece(i)
	v.press_at((first[1] as Rect2).get_center())
	check(v._drag == i, "chạm mảnh ở khay thì cầm được mảnh")
	var lo := Vector2i(99, 99)
	for c: Vector2i in q.pieces[i]["answer"]:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
	var target: Vector2 = v.board_rect().position + (Vector2(lo) + v._grab) * v.cell() + Vector2(0, v.LIFT)
	v._moved = true
	v.release_at(target)
	check(q.is_placed(i) and q.pieces[i]["at"] == lo, "kéo thả mảnh vào khung thì mảnh nằm đúng chỗ")
	v.press_at(v.board_rect().position + (Vector2(lo) + Vector2(q.pieces[i]["shape"][0]) + Vector2(0.5, 0.5)) * v.cell())
	v.release_at(v._press_pos)
	check(not q.is_placed(i), "chạm mảnh trên khung thì nhấc về khay")
	var keep_scraps := GameState.scraps("cham_bi")
	q.solve()
	g.on_quilt_done()
	check(g.done == 1 and GameState.scraps("cham_bi") == keep_scraps + 1, "ghép kín tấm chăn: được 1 mảnh vải hiếm cho Chấm bi")
	await get_tree().create_timer(1.1).timeout
	await _frames()
	check(g.quilt != q and g.quilt.w * g.quilt.h == 12, "tấm sau to hơn")
	check(GameState.quilt_params(4)["seconds"] / (5 * 5) < GameState.quilt_params(0)["seconds"] / 9.0 and bool(GameState.quilt_params(3)["rotate"]), "tấm sau ít giờ hơn mỗi ô và mảnh đổi hướng")
	g.time_left = 0.01
	await _frames(3)
	check(_dialogs(g).size() == 1, "hết giờ: hỏi xem quảng cáo thêm giờ")
	_press(g, "Thôi")
	await _frames(3)
	check(GameState.corner_best("ghep_vai") == 1, "hết lượt: ghi kỷ lục 1 tấm")
	await _close(g)
	# Đủ mảnh thì mở Chấm bi: đơn có họa tiết được trả thêm.
	check(not GameState.pattern_unlocked("cham_bi") and GameState.pattern_unlocked("tron"), "chưa đủ mảnh thì Chấm bi còn khoá")
	while not GameState.pattern_unlocked("cham_bi"):
		GameState.add_scrap()
	check(GameState.pattern_in_progress().get("id", "") == "ke_soc", "mở Chấm bi xong thì tới Kẻ sọc")
	GameState.order = {}
	GameState.ensure_demo_order()
	var sel := await _open("res://scenes/order_select.tscn")
	var dots_open := false
	var stripes_locked := false
	for b: Node in sel.find_children("*", "Button", true, false):
		var t := (b as Button).text
		if t.begins_with("Chấm bi"):
			dots_open = not (b as Button).disabled
		if t.begins_with("Kẻ sọc"):
			stripes_locked = (b as Button).disabled and t.contains("0/3")
	check(dots_open and stripes_locked, "chọn họa tiết: Chấm bi chọn được, Kẻ sọc khoá (Ghép vải 0/3)")
	await _close(sel)
	var req: Dictionary = GameState.order.get("request", {})
	var gid := str(req.get("garment", "ao_so_mi"))
	if gid == "*" or gid.begins_with("["):
		gid = str(Data.garments[0]["id"])
	GameState.set_choice(gid, "cotton", "do", "cham_bi")
	for id: String in GameState.MINIGAMES:
		GameState.set_minigame_score(id, 95)
	var r := GameState.finish_order()
	check(int(r.get("stars", 0)) < 2 or int(r.get("pattern_bonus", 0)) > 0, "đơn có họa tiết (từ 2 sao) được trả thêm")
	var fig := CatFigure.new()
	fig.size = Vector2(300, 500)
	add_child(fig)
	fig.wear(gid, Color.RED, "hoa_nhi")
	await _frames(2)
	check(fig._capture.size() > 0, "vẽ được đồ có họa tiết")
	fig.queue_free()
	GameState.order = {}



## Ghép cúc áo: hướng dẫn, đổi cúc bằng chạm, đủ cúc được cúc đẹp, hết nước hỏi quảng cáo, đơn ở tiệm được trả thêm, Lọ cúc.
func _test_buttons() -> void:
	GameState.guide_seen = []
	var g: Control = await _open("res://scenes/corner/ghep_cuc.tscn")
	check(_tuts(g).size() == 1 and not g.running, "Ghép cúc áo lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	check(g.running and g.targets.size() == 1 and g.moves_left == 12, "khách đầu cần 1 loại cúc, có 12 nước")
	var v = g.view
	# Đổi bằng hai lần chạm vào hai cúc cạnh nhau.
	var mv: Array = g.board.find_move()
	var c: float = v.cell()
	var at := func(cl: Vector2i) -> Vector2: return v.board_rect().position + (Vector2(cl) + Vector2(0.5, 0.5)) * c
	v.press_at(at.call(mv[0]))
	v._pressing = false
	v.press_at(at.call(mv[1]))
	check(g.moves_left == 11 and v.busy(), "chạm hai cúc cạnh nhau tạo được hàng: đổi chỗ, mất 1 nước")
	await get_tree().create_timer(1.5).timeout
	await _frames()
	check(not v.busy() and v._shown == g.board.cells, "diễn xong thì bàn vẽ khớp bàn thật")
	# Kéo một cúc sang ô không tạo hàng: không mất nước.
	var bad := Vector2i(-1, -1)
	for y in g.board.h:
		for x in g.board.w - 1:
			if bad.x < 0 and not g.board.can_swap(Vector2i(x, y), Vector2i(x + 1, y)):
				bad = Vector2i(x, y)
	v.press_at(at.call(bad))
	v.drag_to(at.call(bad) + Vector2(c * 0.8, 0))
	check(g.moves_left == 11, "đổi không tạo hàng: cúc bật về, không mất nước")
	await get_tree().create_timer(0.5).timeout
	# Đủ cúc cho khách: được cúc đẹp.
	var keep := GameState.fancy_buttons()
	var keep_total := GameState.buttons_total()
	for k: int in g.targets:
		g.targets[k] = 0
	g.after_move(false)
	check(g.served == 1 and GameState.fancy_buttons() == keep + 1 and GameState.buttons_total() == keep_total + 1, "đủ cúc cho khách: được 1 cúc đẹp")
	await get_tree().create_timer(1.2).timeout
	await _frames()
	check(g.targets.size() == 2 and g.moves_left == 12, "khách sau cần 2 loại cúc")
	g.moves_left = 0
	g.after_move(false)
	await _frames(3)
	check(_dialogs(g).size() == 1, "hết nước: hỏi xem quảng cáo thêm nước")
	_press(g, "Thôi")
	await _frames(3)
	check(GameState.corner_best("ghep_cuc") == 1, "hết lượt: ghi kỷ lục 1 khách")
	await _close(g)
	# Đơn ở tiệm dùng 1 cúc đẹp: khách trả thêm.
	GameState.order = {}
	GameState.ensure_demo_order()
	var req: Dictionary = GameState.order.get("request", {})
	var gid := str(req.get("garment", "ao_so_mi"))
	if gid == "*" or gid.begins_with("["):
		gid = str(Data.garments[0]["id"])
	GameState.set_choice(gid, "cotton", "do")
	for id: String in GameState.MINIGAMES:
		GameState.set_minigame_score(id, 95)
	var have := GameState.fancy_buttons()
	var r := GameState.finish_order()
	check(int(r.get("button_bonus", 0)) > 0 and GameState.fancy_buttons() == have - 1, "đơn ở tiệm dùng 1 cúc đẹp, khách trả thêm")
	var fig := CatFigure.new()
	fig.size = Vector2(300, 500)
	add_child(fig)
	fig.wear("dong_phuc", Color.RED)
	fig.fancy_buttons = true
	await _frames(2)
	fig.queue_free()
	GameState.order = {}
	# Khách sau cần nhiều cúc hơn.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var o0 := GameState.button_order(0, rng)
	var o5 := GameState.button_order(5, rng)
	var o12 := GameState.button_order(12, rng)
	check((o0["targets"] as Dictionary).size() == 1 and (o5["targets"] as Dictionary).size() == 3, "khách đầu cần 1 loại cúc, khách thứ 6 cần 3 loại")
	var n12 := 0
	for k: int in o12["targets"]:
		n12 = maxi(n12, int(o12["targets"][k]))
	check(n12 > 14 and n12 <= 20, "khách xa hơn cần nhiều cúc hơn nhưng không quá mức tối đa")
	# Lọ cúc đẹp: chưa đủ cúc thì chưa nhận được.
	check(not GameState.decor_ready("lo_cuc") and not GameState.buy_decor("lo_cuc"), "chưa gom đủ cúc đẹp thì chưa nhận Lọ cúc")
	GameState.add_fancy_buttons(25)
	check(GameState.fancy_buttons() <= 10, "cúc đẹp giữ tối đa 10 chiếc")
	check(GameState.buy_decor("lo_cuc") and GameState.decor_shown("lo_cuc"), "gom đủ cúc đẹp: nhận Lọ cúc, bày lên quầy")


## Cuộn chỉ màu hiếm từ Kệ chỉ mở màu mới ở tiệm.
func _test_rare_colors() -> void:
	check(not GameState.color_unlocked("tim") and GameState.color_unlocked("do"), "màu hiếm chưa đủ cuộn thì khoá, màu thường luôn mở")
	GameState.ensure_demo_order()
	var sel := await _open("res://scenes/order_select.tscn")
	var tim_locked := false
	var bac_ha_open := false
	for b: Node in sel.find_children("*", "Button", true, false):
		var t := (b as Button).text
		if t.begins_with("Tím"):
			tim_locked = (b as Button).disabled and t.contains("3/4")
		if t.begins_with("Xanh bạc hà"):
			bac_ha_open = not (b as Button).disabled
	check(tim_locked and bac_ha_open, "chọn màu: tím khoá (Kệ chỉ 3/4), bạc hà chọn được")
	await _close(sel)
	var keep := float(Data.rare_colors.get("chance", 0.25))
	Data.rare_colors["chance"] = 1.0
	var req: Dictionary = {}
	for _i in 30:
		GameState.new_order()
		req = GameState.order.get("request", {})
		if bool(req.get("rare", false)):
			break
	Data.rare_colors["chance"] = keep
	check(bool(req.get("rare", false)) and str(req.get("color", "")) == "bac_ha", "đã mở bạc hà: khách đặt đơn màu bạc hà")
	var fab := str(req.get("fabric", "*"))
	GameState.set_choice(str(req["garment"]), "cotton" if fab == "*" else fab, "bac_ha")
	for id: String in GameState.MINIGAMES:
		GameState.set_minigame_score(id, 95)
	var r := GameState.finish_order()
	check(bool(r.get("rare", false)) and int(r.get("special_bonus", 0)) == int(Data.rare_colors["bonus"]), "may đúng đơn màu hiếm được thưởng thêm xu")
	var info := GameState.rare_in_progress()
	check(str(info.get("id", "")) == "tim" and int(info.get("count", 0)) == 3, "Góc trò chơi biết đang gom cuộn tím")


## Màn Cách chơi, nút ? khi may, và các lời nhắc một lần.
func _test_help() -> void:
	var help := await _open("res://scenes/help.tscn")
	check(help.sections.size() >= 5, "Cách chơi có đủ các mục")
	check(help.find_children("*", "Label", true, false).size() > 20, "Cách chơi có nội dung")
	await _close(help)
	var menu := await _open("res://scenes/main_menu.tscn")
	UI.open_settings(menu)
	await _frames()
	var has_how := false
	for b: Node in menu.find_children("*", "Button", true, false):
		if (b as Button).text == "Cách chơi":
			has_how = true
	check(has_how, "Cài đặt có nút Cách chơi")
	await _close(menu)

	GameState.guide_seen = []
	var corner := await _open("res://scenes/game_corner.tscn")
	await _frames()
	check(_tuts(corner).size() == 1, "lần đầu vào Góc trò chơi: ông chủ giới thiệu")
	await _close(corner)
	corner = await _open("res://scenes/game_corner.tscn")
	await _frames()
	check(_tuts(corner).is_empty(), "lần sau vào Góc trò chơi không giới thiệu lại")
	await _close(corner)

	var keep_done := GameState.tutorial_done
	GameState.tutorial_done = true
	GameState.ensure_demo_order()
	var runner := await _open("res://scenes/minigame_runner.tscn")
	await _frames(3)
	check(_tuts(runner).is_empty(), "đã xong hướng dẫn: vào may không bị chỉ lại")
	runner.help_button.pressed.emit()
	await _frames()
	var game: Node = runner.get("_game")
	check(_tuts(runner).size() == 1 and game.process_mode == Node.PROCESS_MODE_DISABLED, "nút ? khi may: dừng bước và nhắc cách chơi")
	for t: Node in _tuts(runner):
		(t as Tutorial)._close()
	await _frames(3)
	check(game.process_mode != Node.PROCESS_MODE_DISABLED, "đóng lời nhắc thì chơi tiếp")
	await _close(runner)

	var keep_day := GameState.day
	var keep_relaxed := GameState.relaxed
	GameState.day = maxi(GameState.day, int(GameState.diff("from_day", 2)))
	GameState.relaxed = false
	GameState.guide_seen = []
	var shop := await _open("res://scenes/shop.tscn")
	await get_tree().create_timer(2.5).timeout
	var seen := not GameState.guide_wants("hard_start") or not GameState.guide_wants("rush")
	check(seen and _tuts(shop).size() == 1, "ngày khó đầu tiên: ông chủ nhắc luật mới một lần")
	await _close(shop)
	GameState.day = keep_day
	GameState.relaxed = keep_relaxed
	GameState.tutorial_done = keep_done


func _test_corner_perks() -> void:
	GameState.reset_all()
	GameState.day = 3
	GameState.add_spools(2)
	_plain_order(true, 95)
	var p := GameState.minigame_params()
	check(bool(p["fresh_thread"]) and GameState.spools() == 1, "có cuộn chỉ: bước May dùng một cuộn")
	var p2 := GameState.minigame_params()
	check(bool(p2["fresh_thread"]) and GameState.spools() == 1, "cả đơn chỉ dùng một cuộn")
	GameState.add_flat(1)
	var r := GameState.finish_order()
	check(int(r.get("flat_bonus", 0)) > 0 and GameState.flat_items() == 0, "đồ phẳng phiu: khách trả thêm, dùng hết một món")
	GameState.clear_order()
	check(GameState.add_flat(50) == int(Data.corner["ui_do"]["flat_cap"]), "đồ phẳng phiu giữ tối đa theo data")
	var list := Daily.tasks()
	list.append({"type": "xau_kim", "n": 6, "progress": 0, "claimed": false, "text": "thử xâu", "reward": 1})
	list.append({"type": "ui_do", "n": 2, "progress": 0, "claimed": false, "text": "thử ủi", "reward": 1})
	Daily.note_corner("xau_kim", 4)
	Daily.note_corner("xau_kim", 3)
	check(int(list[-2]["progress"]) == 4, "Xâu kim: việc hôm nay lấy số kim cao nhất một lượt")
	var done := Daily.note_corner("xau_kim", 7)
	check(done.has("thử xâu"), "đủ kim thì xong việc")
	Daily.note_corner("ui_do", 1)
	Daily.note_corner("ui_do", 1)
	check(Daily.is_done(list[-1]), "Ủi đồ: việc hôm nay cộng dồn số bộ")
	list.pop_back()
	list.pop_back()
	GameState.reset_all()


## Tìm đồ thất lạc: hướng dẫn, chạm đúng món, chạm trượt mất giây, dọn xong bàn được phiếu, hết giờ hỏi quảng cáo.
func _test_lost_items() -> void:
	GameState.guide_seen = []
	GameState.corner_state["retry_tickets"] = 0
	var g: Control = await _open("res://scenes/corner/tim_do.tscn")
	check(_tuts(g).size() == 1 and not g.running, "Tìm đồ thất lạc lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	var c: Clutter = g.clutter
	check(g.running and c.targets().size() == 5, "bàn đầu có 5 món cần tìm")
	var tr: Rect2 = g.view.table_rect()
	check(c.size.is_equal_approx(tr.size), "bàn bày vừa mặt bàn trên màn hình")
	# Chạm qua TableView như ngón tay thật.
	var tap := func(p: Vector2) -> void:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = tr.position + p
		g.view._gui_input(ev)
	var first: int = c.targets()[0]
	tap.call(Vector2(c.pieces[first]["pos"]) + Vector2(5, -5))
	check(bool(c.pieces[first]["found"]) and g.found == 1, "chạm đúng món: tìm được")
	# Chạm trượt: chỗ xa mọi món cần tìm.
	var miss := Vector2.ZERO
	for y in range(20, int(tr.size.y), 40):
		for x in range(20, int(tr.size.x), 40):
			if miss == Vector2.ZERO and c.target_at(Vector2(x, y)) < 0:
				var far := true
				for i: int in c.targets():
					if Vector2(c.pieces[i]["pos"]).distance_to(Vector2(x, y)) < float(c.pieces[i]["size"]):
						far = false
				if far:
					miss = Vector2(x, y)
	var before: float = g.time_left
	tap.call(miss)
	check(g.time_left <= before - 2.9, "chạm trượt: mất 3 giây")
	check(g.hint_index() == -1, "mới chơi chưa gợi ý")
	g.idle = 20.0
	check(g.hint_index() >= 0 and not bool(c.pieces[g.hint_index()]["found"]), "lâu không tìm được: gợi ý một món chưa tìm")
	for i: int in c.targets():
		if not bool(c.pieces[i]["found"]):
			tap.call(Vector2(c.pieces[i]["pos"]))
	check(g.done == 1 and GameState.retry_tickets() == 1, "dọn xong bàn: được 1 phiếu làm lại")
	await get_tree().create_timer(1.3).timeout
	await _frames()
	check(g.clutter != c and g.clutter.targets().size() == 6, "bàn sau có 6 món cần tìm")
	g.time_left = 0.01
	await _frames(3)
	check(_dialogs(g).size() == 1, "hết giờ: hỏi xem quảng cáo thêm giờ")
	_press(g, "Thôi")
	await _frames(3)
	check(GameState.corner_best("tim_do") == 1, "hết lượt: ghi kỷ lục 1 bàn")
	await _close(g)
	GameState.corner_state["retry_tickets"] = 4
	check(GameState.add_retry_tickets(3) == 1 and GameState.retry_tickets() == 5, "phiếu làm lại giữ tối đa 5")
	GameState.corner_state["retry_tickets"] = 0


## Đính hạt cườm: hướng dẫn, kéo chỉ bằng chuột, gợi ý, xong miếng tặng vòng cườm, hết giờ hỏi quảng cáo, Rèm hạt cườm.
func _test_beads() -> void:
	GameState.guide_seen = []
	var keep_friends: Dictionary = GameState.friends_state.duplicate(true)
	var g: Control = await _open("res://scenes/corner/hat_cuom.tscn")
	check(_tuts(g).size() == 1 and not g.running, "Đính hạt cườm lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	var b: BeadBoard = g.board
	check(g.running and b.w == 5 and b.colors() == 4, "miếng đầu 5x5, 4 màu")
	var v = g.view
	# Kéo sợi màu 0 theo lời giải bằng sự kiện chuột như ngón tay thật.
	var sol: Array = b.solution[0]
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = v.center(sol[0])
	v._gui_input(press)
	var last: Vector2i = sol[sol.size() - 1]
	for i in range(1, sol.size()):
		var mv := InputEventMouseMotion.new()
		mv.position = v.center(sol[i])
		v._gui_input(mv)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = v.center(last)
	v._gui_input(up)
	check(b.is_joined(0) and b.connected_count() == 1, "kéo chỉ theo các ô: nối được hai hạt màu đầu")
	check(g.hints_left == 1, "mỗi miếng có 1 lần gợi ý")
	g.use_hint()
	check(g.hints_left == 0 and b.connected_count() == 2 and g.hint_button.disabled, "gợi ý đặt sẵn một sợi, hết lượt gợi ý")
	var before := GameState.bracelets_total()
	for k in b.colors():
		b.reveal(k)
	g.on_changed(true)
	check(g.done == 1 and GameState.bracelets_total() == before + 1 and g._gift_count() == 1, "xong miếng: thành một vòng cườm tặng khách quen")
	await get_tree().create_timer(1.5).timeout
	await _frames()
	check(g.board != b and g.board.colors() == 5, "miếng sau có 5 màu")
	var cid: String = g.gifts.keys()[0]
	var pts := Friends.points(cid)
	g.time_left = 0.01
	await _frames(3)
	check(_dialogs(g).size() == 1, "hết giờ: hỏi xem quảng cáo thêm giờ")
	_press(g, "Thôi")
	await _frames(3)
	check(GameState.corner_best("hat_cuom") == 1 and Friends.points(cid) == pts + 1, "hết lượt: kỷ lục 1 miếng, khách quen thêm 1 điểm thân thiết")
	await _close(g)
	# Trả lại điểm thân thiết như cũ để chuyện lên tim không chen vào các kiểm tra sau.
	GameState.friends_state = keep_friends
	check(not GameState.decor_ready("rem_cuom"), "chưa đủ vòng cườm thì chưa nhận Rèm hạt cườm")
	GameState.add_bracelets(12)
	check(GameState.decor_ready("rem_cuom") and GameState.buy_decor("rem_cuom"), "đủ 12 vòng cườm thì nhận Rèm hạt cườm")


## Gói quà: hướng dẫn, chạm xoay ô bằng chuột, gợi ý, xong hộp tính vào Chồng hộp quà, hết giờ hỏi quảng cáo.
func _test_gift() -> void:
	GameState.guide_seen = []
	var g: Control = await _open("res://scenes/corner/goi_qua.tscn")
	check(_tuts(g).size() == 1 and not g.running, "Gói quà lần đầu: ông chủ hướng dẫn trước khi chơi")
	for t: Node in _tuts(g):
		(t as Tutorial)._close()
	await _frames(4)
	var b: RibbonBoard = g.board
	check(g.running and b.w == 4 and b.h == 4 and not b.is_done(), "hộp đầu 4x4, ruy băng còn rối")
	var v = g.view
	# Chạm một ô sai bằng sự kiện chuột như ngón tay thật: ô đó xoay 90 độ.
	var c := b.hint_cell()
	var m0 := b.mask(c)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = v.center(c)
	v._gui_input(press)
	check(b.mask(c) == RibbonBoard.rotate_mask(m0, 1), "chạm ô: khúc ruy băng xoay 90 độ")
	check(g.hints_left == 1, "mỗi hộp có 1 lần gợi ý")
	var wrong := b.wrong_count()
	g.use_hint()
	check(g.hints_left == 0 and b.wrong_count() == wrong - 1 and g.hint_button.disabled, "gợi ý xoay đúng một ô, hết lượt gợi ý")
	var before := GameState.gifts_total()
	for y in b.h:
		for x in b.w:
			var cc := Vector2i(x, y)
			for i in b.taps_needed(cc):
				var tap := InputEventMouseButton.new()
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.pressed = true
				tap.position = v.center(cc)
				v._gui_input(tap)
	check(g.done == 1 and GameState.gifts_total() == before + 1, "ruy băng liền về nơ: gói xong một hộp")
	await get_tree().create_timer(1.5).timeout
	await _frames()
	check(g.board != b and g.board.w == 5 and not g.board.is_done(), "hộp sau to hơn (5x5)")
	g.time_left = 0.01
	await _frames(3)
	check(_dialogs(g).size() == 1, "hết giờ: hỏi xem quảng cáo thêm giờ")
	_press(g, "Thôi")
	await _frames(3)
	check(GameState.corner_best("goi_qua") == 1, "hết lượt: kỷ lục 1 hộp")
	await _close(g)
	check(not GameState.decor_ready("chong_qua"), "chưa đủ hộp quà thì chưa nhận Chồng hộp quà")
	GameState.add_gifts(10)
	check(GameState.decor_ready("chong_qua") and GameState.buy_decor("chong_qua"), "gói đủ 10 hộp thì nhận Chồng hộp quà")


## Lượt chơi mỗi ngày, xem quảng cáo thêm lượt, quảng cáo chuyển lượt và gói Trọn bộ.
func _test_plays() -> void:
	GameState.force_play_limit = true
	SaveGame.data["no_ads"] = false
	GameState.corner_state.erase("plays")
	GameState.guide_mark_seen("goi_qua")
	check(GameState.plays_left("goi_qua") == 3 and GameState.ad_plays_left("goi_qua") == 5, "mỗi trò 3 lượt miễn phí, xem quảng cáo thêm tối đa 5 lần mỗi ngày")
	var gc: Control = await _open("res://scenes/game_corner.tscn")
	check((gc.descs["goi_qua"] as Label).text.contains("Hôm nay còn 3 lượt") and not (gc.descs["shop"] as Label).text.contains("lượt miễn phí"), "Góc trò chơi ghi số lượt còn lại, tiệm may không tính lượt")
	check(not gc.full_button.visible, "máy không có cửa hàng thì ẩn nút Trọn bộ")
	await _close(gc)
	var g: Control = await _open("res://scenes/corner/goi_qua.tscn")
	await _frames(4)
	check(g.running and GameState.plays_left("goi_qua") == 2, "vào chơi dùng một lượt")
	for i in 2:
		g.end_run()
		await _frames(2)
		check(_dialogs(g).size() == 1 and _press(g, "Chơi lại"), "hết lượt: bấm Chơi lại (lượt %d)" % (i + 2))
		await _frames(3)
	check(g.running and GameState.plays_left("goi_qua") == 0, "chơi đủ 3 lượt thì hết lượt miễn phí")
	g.end_run()
	await _frames(2)
	var text := ""
	for l in _dialogs(g)[0].find_children("*", "Label", true, false):
		text += (l as Label).text + "\n"
	check(text.contains("Lượt miễn phí hôm nay còn: 0"), "màn kết quả ghi số lượt còn lại")
	_press(g, "Chơi lại")
	await _frames(3)
	check(not g.running and _press(g, "Xem quảng cáo, thêm 1 lượt"), "hết lượt: hỏi xem quảng cáo thêm lượt")
	await get_tree().create_timer(0.3).timeout
	await _frames(3)
	check(g.running and GameState.ad_plays_left("goi_qua") == 4 and GameState.plays_left("goi_qua") == 0, "xem xong quảng cáo: được chơi thêm một lượt")
	# Quảng cáo chuyển lượt: cứ sau 2 lượt, khi rời màn kết quả, không lúc đang chơi.
	Ads.last_run_ad_time = -1000.0
	Ads.last_inter_time = -1000.0
	Ads.runs_since_inter = 1
	Ads.calls.clear()
	g.end_run()
	await _frames(2)
	check(Ads.calls.is_empty(), "màn kết quả chưa chen quảng cáo")
	_press(g, "Về Góc trò chơi")
	await get_tree().create_timer(0.3).timeout
	check(Ads.calls.has("interstitial:run"), "rời màn kết quả sau 2 lượt: hiện quảng cáo chuyển lượt")
	Ads.calls.clear()
	check(not Ads.should_show_run_ad(), "vừa hiện xong thì chưa hiện lại")
	await _close(g)
	# Ngày mới: lượt đầy lại. Chơi lại từ đầu không làm đầy lượt.
	GameState.corner_state["plays"]["date"] = "2000-01-01"
	check(GameState.plays_left("goi_qua") == 3 and GameState.ad_plays_left("goi_qua") == 5, "sang ngày mới: có lại đủ lượt")
	GameState.use_play("goi_qua")
	GameState.reset_all()
	check(GameState.plays_left("goi_qua") == 2, "chơi lại từ đầu không làm đầy lại lượt hôm nay")
	# Mua Trọn bộ: không giới hạn, không quảng cáo chuyển lượt.
	Store.grant_full()
	check(not GameState.plays_limited() and GameState.plays_left("goi_qua") == GameState.UNLIMITED and GameState.use_play("goi_qua"), "mua Trọn bộ: chơi không giới hạn lượt")
	Ads.runs_since_inter = 5
	Ads.last_run_ad_time = -1000.0
	check(not Ads.should_show_run_ad(), "mua Trọn bộ: không còn quảng cáo chuyển lượt")
	SaveGame.data["no_ads"] = false
	GameState.force_play_limit = false
	Ads.last_run_ad_time = 1.0e9
	GameState.corner_state.erase("plays")


## Mèo hiếm: ghé khi tiệm bày đúng đồ, để lại quà, ghi vào Sổ sưu tập.
func _test_visitors() -> void:
	GameState.reset_all()
	GameState.tutorial_done = true
	GameState.day = 1
	Visitors.enabled = true
	check(Visitors.roll_today(["plant"]) == "", "ngày 1 chưa có mèo hiếm")
	GameState.day = 2
	check(Visitors.roll_today([]) == "" and Visitors.roll_today(["plant"]) == "", "tiệm chưa bày gì thì không mèo nào ghé, mỗi ngày chỉ tung một lần")
	check(Visitors.eligible(["lantern"]).is_empty() and Visitors.eligible(["lantern", "kumquat"]).size() == 1, "Thần Tài cần bày đủ đèn lồng và chậu quất")
	GameState.day = 3
	GameState.coins = 1000
	GameState.buy_decor("plant")
	Visitors.force_next = "co_ba"
	for kind: String in ["intro", "outro"]:
		while Story.has_pending(kind):
			Story.pop_pending(kind)
	var shop: Control = await _open("res://scenes/shop.tscn")
	await _frames(3)
	check(shop.visitor_id == "co_ba" and not GameState.has_open_order(), "bày chậu cây: Cô Ba Nón Lá ghé chơi, chưa có đơn")
	var coins := GameState.coins
	await get_tree().create_timer(2.8).timeout
	await _frames(2)
	check(Visitors.is_met("co_ba") and GameState.coins == coins + 120, "lần đầu gặp: được 120 xu, ghi vào sổ")
	check(_dialogs(shop).size() == 1 and _press(shop, "Cảm ơn"), "báo quà và kỷ vật")
	await get_tree().create_timer(1.0).timeout
	await _frames(3)
	check(shop.visitor_id == "" and GameState.has_open_order(), "mèo hiếm đi rồi khách thường vào đặt đơn")
	await _close(shop)
	check(Visitors.roll_today(["plant"]) == "", "hôm nay đã tung rồi thì không ghé nữa")
	GameState.day = 4
	Visitors.force_next = "co_ba"
	var again := Visitors.roll_today(["plant"])
	coins = GameState.coins
	var got := Visitors.welcome(again)
	check(again == "co_ba" and not bool(got.get("first", true)) and GameState.coins == coins + 30 and Visitors.visits("co_ba") == 2, "lần sau ghé: 30 xu, đếm số lần")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := 0
	for d in 40:
		GameState.day = 10 + d
		var id := Visitors.roll_today(["plant", "lights"], rng)
		check(id in ["", "co_ba", "teo"], "chỉ mèo thích đồ đang bày mới ghé")
		if id != "":
			seen += 1
	check(seen > 5 and seen < 35, "không phải ngày nào cũng có mèo hiếm (%d/40)" % seen)
	GameState.save()
	GameState.visitors_state = {}
	GameState.load_game()
	check(Visitors.visits("co_ba") == 2, "lưu và đọc lại sổ mèo hiếm")
	var col: Control = await _open("res://scenes/collection.tscn")
	check(col.cards.size() == Visitors.total() and Visitors.total() >= 9, "Sổ sưu tập có đủ mèo hiếm")
	col.show_details("co_ba")
	await _frames(2)
	check(_dialogs(col).size() == 1, "chạm mèo đã gặp: xem kỷ vật")
	await _close(col)
	var dec: Control = await _open("res://scenes/decor.tscn")
	var txt := ""
	for l in dec.find_children("*", "Label", true, false):
		txt += (l as Label).text + "\n"
	check(txt.contains("Mèo hiếm thích món này: Cô Ba Nón Lá") and txt.contains("một mèo hiếm chưa gặp"), "màn Trang trí ghi món nào mèo hiếm thích")
	await _close(dec)
	Visitors.enabled = false


## Mèo phụ việc Mun: để dành xu lúc người chơi vắng, tối đa 8 giờ.
func _test_helper() -> void:
	GameState.reset_all()
	GameState.tutorial_done = true
	GameState.total_served = 15
	for id: String in ["daily", "book", "corner"]:
		GameState.guide_mark_seen("menu_" + id)
	Helper.fake_now = 1000000.0
	GameState.day = 2
	check(not Helper.unlocked(), "ngày 2 chưa có Mun")
	var menu: Control = await _open("res://scenes/main_menu.tscn")
	check(_dialogs(menu).is_empty(), "chưa có Mun thì màn đầu không báo gì")
	await _close(menu)
	GameState.day = 3
	menu = await _open("res://scenes/main_menu.tscn")
	await _frames(3)
	check(Helper.introduced() and _dialogs(menu).size() == 1 and _press(menu, "Chào Mun"), "ngày 3: ông chủ giới thiệu Mun")
	await _close(menu)
	check(Helper.rate() == 12 and Helper.pending() == 0, "mới nhận Mun: 12 xu mỗi giờ, chưa có xu")
	Helper.fake_now += 20 * 60
	check(not Helper.ready_to_collect(), "vắng 20 phút thì chưa báo")
	Helper.fake_now += 100 * 60
	check(Helper.ready_to_collect() and Helper.pending() == 24, "vắng 2 giờ: Mun để dành 24 xu")
	GameState.upgrades = {"may_moi": 2}
	Visitors.welcome("teo")
	check(Helper.rate() == 12 + 6 + 2, "nâng cấp tiệm và gặp mèo hiếm thì Mun may nhanh hơn")
	Helper.fake_now += 20 * 3600
	check(Helper.is_full() and Helper.pending() == 8 * Helper.rate(), "để dành tối đa 8 giờ")
	var coins := GameState.coins
	var want := Helper.pending()
	menu = await _open("res://scenes/main_menu.tscn")
	await _frames(3)
	check(_dialogs(menu).size() == 1 and _press(menu, "Xem quảng cáo"), "vào màn đầu: báo xu của Mun, xem quảng cáo nhận gấp đôi")
	await get_tree().create_timer(0.3).timeout
	await _frames(2)
	check(GameState.coins == coins + want * 2 and Helper.pending() == 0, "nhận gấp đôi xu của Mun")
	await _close(menu)
	Helper.fake_now -= 5000.0
	check(Helper.pending() == 0 and Helper.hours_away() == 0.0, "đồng hồ máy bị lùi: không tính xu")
	Helper.fake_now += 3 * 3600
	coins = GameState.coins
	want = Helper.pending()
	check(want > 0 and Helper.collect() == want and GameState.coins == coins + want, "nhận xu thường")
	Helper.fake_now = -1.0


## Thẻ tích dấu hàng tuần: đóng dấu, tối đa 4 dấu mỗi ngày, quà ở các mốc, thứ Hai làm mới.
func _test_stamps() -> void:
	GameState.reset_all()
	GameState.tutorial_done = true
	Stamps.fake_today = "2026-12-14"
	check(Stamps.week_of("2026-12-20") == "2026-12-14" and Stamps.week_of("2026-12-14") == "2026-12-14" and Stamps.days_left() == 7, "tuần tính từ thứ Hai tới Chủ nhật")
	check(Stamps.count() == 0 and Stamps.ready_count() == 0, "thẻ mới chưa có dấu")
	GameState.order_finished.emit({"stars": 3})
	GameState.order_finished.emit({"stars": 2})
	check(Stamps.count() == 1, "đơn 3 sao được một dấu, đơn 2 sao thì không")
	check(Stamps.add("daily_bonus") == 2 and Stamps.add("corner") == 1 and Stamps.add("corner") == 0 and Stamps.count() == 4, "xong cả 3 việc được 2 dấu; mỗi ngày tối đa 4 dấu")
	check(Stamps.ready_count() == 1, "đủ 4 dấu: có quà chờ nhận")
	var host := Control.new()
	add_child(host)
	var dlg := DailyPanel.open(host)
	await _frames(3)
	var txt := ""
	for l in dlg.find_children("*", "Label", true, false):
		txt += (l as Label).text + "\n"
	check(txt.contains("Thẻ tích dấu tuần này") and txt.contains("Thẻ tích dấu tuần này") and dlg.find_children("*", "Button", true, false).any(func(b: Node) -> bool: return (b as Button).text.begins_with("4 dấu\n150 xu")), "Việc hôm nay có thẻ tích dấu")
	await _close(host)
	var coins := GameState.coins
	check(not Stamps.claim(4).is_empty() and GameState.coins == coins + 150, "nhận quà mốc 4: 150 xu")
	check(Stamps.claimed(4) and Stamps.claim(4).is_empty(), "mỗi mốc chỉ nhận một lần")
	check(Stamps.claim(8).is_empty(), "chưa đủ 8 dấu thì chưa nhận mốc 8")
	Stamps.fake_today = "2026-12-15"
	Visitors.welcome("teo")
	check(Stamps.count() == 5, "mèo hiếm ghé tiệm được một dấu")
	for d in 5:
		Stamps.fake_today = "2026-12-%d" % (16 + d)
		for k in 4:
			Stamps.add("corner")
	check(Stamps.count() == 12 and int(GameState.stamps_state.get("cards", 0)) == 1, "đủ 12 dấu: thẻ đầy")
	var tickets := GameState.retry_tickets()
	coins = GameState.coins
	var got := Stamps.claim(12)
	check(int(got.get("coins", 0)) == 500 and GameState.coins == coins + 500 and GameState.retry_tickets() > tickets, "mốc 12: 500 xu và phiếu làm lại")
	check(Stamps.add("corner") == 0, "thẻ đầy thì không đóng thêm")
	Stamps.fake_today = "2026-12-21"
	check(Stamps.count() == 0 and not Stamps.claimed(4) and Stamps.ready_count() == 0 and int(GameState.stamps_state.get("cards", 0)) == 1, "thứ Hai tuần sau: thẻ làm mới, giữ số thẻ đã đầy")
	# Góc trò chơi: chơi xong một lượt thì báo đóng dấu.
	GameState.guide_mark_seen("goi_qua")
	var g: Control = await _open("res://scenes/corner/goi_qua.tscn")
	await _frames(4)
	g.end_run()
	await _frames(2)
	var text := ""
	for l in _dialogs(g)[0].find_children("*", "Label", true, false):
		text += (l as Label).text + "\n"
	check(text.contains("Thẻ tích dấu: +1 dấu (1/12)"), "màn kết quả trò nhỏ báo đóng dấu")
	await _close(g)
	GameState.save()
	GameState.stamps_state = {}
	GameState.load_game()
	check(Stamps.count() == 1, "lưu và đọc lại thẻ tích dấu")
	Stamps.fake_today = ""


func _test_album() -> void:
	GameState.reset_all()
	GameState.tutorial_done = true
	check(Album.total() >= 15 and Album.count() == 0, "album mới chưa có ảnh")
	check(Album.slots("ba_ngoai") == ["ao_dai"] and Album.slots("bin").size() == 3, "mỗi khách có các ô theo món hay đặt")
	var coins := GameState.coins
	# Đơn xong (không bỏ về) thì dán ảnh.
	GameState.order = {"customer": "ba_ngoai", "choice": {"garment": "ao_dai", "color": "do", "pattern": ""}, "result": {"button_bonus": 5}}
	GameState.order_finished.emit({"customer": "ba_ngoai", "garment": "ao_dai", "stars": 2})
	check(Album.has_photo("ba_ngoai", "ao_dai") and Album.count() == 1, "khách nhận đồ: dán ảnh vào album")
	check(bool(Album.photo("ba_ngoai", "ao_dai").get("fancy", false)), "ảnh nhớ cúc đẹp")
	check(Album.page_done("ba_ngoai") and GameState.coins == coins + Album.page_reward(), "đủ trang Bà Ngoại: thưởng xu")
	check(Album.added_text().contains("Album") and Album.added_text().contains("+%d xu" % Album.page_reward()), "báo dán ảnh và thưởng đủ trang")
	coins = GameState.coins
	GameState.order = {"customer": "ba_ngoai", "choice": {"garment": "ao_dai", "color": "xanh", "pattern": ""}, "result": {}}
	GameState.order_finished.emit({"customer": "ba_ngoai", "garment": "ao_dai", "stars": 1})
	check(str(Album.photo("ba_ngoai", "ao_dai").get("color", "")) == "do" and Album.just_added.is_empty(), "ảnh ít sao hơn không thay ảnh cũ")
	GameState.order["choice"] = {"garment": "ao_dai", "color": "xanh", "pattern": ""}
	GameState.order_finished.emit({"customer": "ba_ngoai", "garment": "ao_dai", "stars": 3})
	check(int(Album.photo("ba_ngoai", "ao_dai").get("stars", 0)) == 3 and str(Album.just_added.get("kind", "")) == "better", "ảnh nhiều sao hơn thì thay")
	check(GameState.coins == coins, "đủ trang chỉ thưởng một lần")
	# Khách bỏ về thì không có ảnh (finish_order không báo order_finished).
	GameState.order = {}
	GameState.ensure_demo_order()
	GameState.order["choice"] = {"garment": "vest", "color": "navy"}
	var n := Album.count()
	var res := GameState.finish_order()
	if bool(res.get("left", false)):
		check(Album.count() == n, "khách bỏ về: không dán ảnh")
	else:
		check(Album.count() >= n, "đơn xong qua finish_order: dán ảnh")
	Album.just_added = {}
	# Màn Album: ô có ảnh và ô trống, chạm ảnh để xem to, lưu ảnh.
	var a: Control = await _open("res://scenes/album.tscn")
	await _frames(3)
	check(a.cards.has("ba_ngoai|ao_dai") and a.cards.has("bin|vest"), "Album có đủ ô của các khách")
	a.show_photo("ba_ngoai", "ao_dai")
	await _frames(2)
	check(_dialogs(a).size() == 1, "chạm ảnh: xem ảnh to")
	await _close(a)
	GameState.save()
	GameState.album_state = {}
	GameState.load_game()
	check(Album.has_photo("ba_ngoai", "ao_dai"), "lưu và đọc lại album")
