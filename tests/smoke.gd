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


func _close(node: Node) -> void:
	node.queue_free()
	await _frames()


func _run() -> void:
	await _test_all_scenes()
	await _test_corner()
	await _test_shared_coins()
	await _test_ke_chi_menu()
	await _test_ke_chi_game()
	_test_reset()


## Mọi màn đều dựng được (lỗi script sẽ hiện trong log và làm hỏng kiểm tra).
func _test_all_scenes() -> void:
	GameState.ensure_demo_order()
	var scenes := [
		"res://scenes/main_menu.tscn", "res://scenes/game_corner.tscn", "res://scenes/shop.tscn",
		"res://scenes/order_select.tscn", "res://scenes/minigame_runner.tscn", "res://scenes/fitting_room.tscn",
		"res://scenes/upgrades.tscn", "res://scenes/decor.tscn", "res://scenes/regulars.tscn",
		"res://scenes/story_book.tscn", "res://scenes/free_tryon.tscn", "res://scenes/visit_shop.tscn",
		"res://scenes/about.tscn", "res://scenes/minigames/measure.tscn", "res://scenes/minigames/cut.tscn",
		"res://scenes/minigames/sew.tscn", "res://ke_chi/menu.tscn", "res://ke_chi/game.tscn",
	]
	for path: String in scenes:
		var node := await _open(path)
		check(node.get_child_count() > 0, "dựng được " + path)
		await _close(node)
	Music.stop()
	Audio.suspend_music(false)


func _test_corner() -> void:
	var menu := await _open("res://scenes/main_menu.tscn")
	var found := false
	for b in menu.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Góc trò chơi"):
			found = true
	check(found, "menu chính có nút Góc trò chơi")
	await _close(menu)
	var corner := await _open("res://scenes/game_corner.tscn")
	check(corner.buttons.size() == corner.GAMES.size(), "Góc trò chơi có đủ thẻ trò")
	check(not corner.buttons["shop"].disabled and not corner.buttons["ke_chi"].disabled, "Tiệm may và Kệ chỉ bấm được")
	check(corner.buttons["ui_do"].disabled, "trò sắp có thì chưa bấm được")
	await _close(corner)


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
	check(bool(SaveGame.data["no_ads"]), "chơi lại từ đầu vẫn giữ gói bỏ quảng cáo đã mua")
