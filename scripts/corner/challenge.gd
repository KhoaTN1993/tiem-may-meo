extends CornerGame
## Trò THỬ THÁCH MAY VÀ CẮT: cắt một mảnh, may một mảnh, nối nhau không nghỉ.
## Mỗi mảnh dùng lại mini-game Cắt/May của tiệm, đồ và màu ngẫu nhiên, nhanh dần và ít giờ dần.
## Mảnh dưới điểm cần đạt thì mất một tim; hết tim là hết lượt (xem quảng cáo được thêm 1 tim, một lần).
## Mảnh cắt từ 90 điểm được kéo vàng, mảnh may được kim vàng: dùng cho đơn ở tiệm.
## Số liệu ở data/corner.json, mục "thu_thach".

const SCENES := {"cut": "res://scenes/minigames/cut.tscn", "sew": "res://scenes/minigames/sew.tscn"}

var cfg: Dictionary = {}
var piece := 0              ## số mảnh đã qua
var tries := 0              ## số mảnh đã chơi (cả mảnh trượt), để luân phiên Cắt/May
var lives := 3
var total := 0              ## tổng điểm các mảnh đã qua
var gained := {"scissors": 0, "needle": 0}
var game: Minigame
var _host: Control


func _init() -> void:
	game_id = "thu_thach"
	title = "Thử thách"
	cfg = Data.corner.get("thu_thach", {})


func _build() -> void:
	_host = Control.new()
	add_child(_host)
	resized.connect(_place_host)
	_place_host()


func _place_host() -> void:
	var pr := play_rect()
	_host.position = pr.position + Vector2(0, 80)
	_host.size = Vector2(pr.size.x, pr.size.y - 80)


func tutorial_targets() -> Dictionary:
	return {"play": _host}


## Mảnh đang chơi là cắt hay may.
func kind() -> String:
	return "cut" if tries % 2 == 0 else "sew"


func start_run() -> void:
	super.start_run()
	piece = 0
	tries = 0
	total = 0
	gained = {"scissors": 0, "needle": 0}
	lives = int(cfg.get("lives", 3))
	_update_info()
	next_piece()


func _update_info() -> void:
	info.text = "Mảnh: %d · Cần %d điểm · Tim: %s" % [piece, GameState.challenge_pass(piece), "♥".repeat(maxi(lives, 0))]


func next_piece() -> void:
	if is_instance_valid(game):
		game.queue_free()
	var scene := load(str(SCENES[kind()])) as PackedScene
	game = scene.instantiate() as Minigame
	game.setup(GameState.challenge_params(piece))
	game.finished.connect(on_piece)
	_host.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_update_info()


## Một mảnh xong với score điểm.
func on_piece(score: int) -> void:
	if not running:
		return
	var k := kind()
	tries += 1
	var need := GameState.challenge_pass(piece)
	if score >= need:
		piece += 1
		total += score
		if score >= int(cfg.get("gold_score", 90)):
			var gk := "scissors" if k == "cut" else "needle"
			gained[gk] = int(gained[gk]) + 1
			say("%d điểm! +1 %s" % [score, "kéo vàng" if gk == "scissors" else "kim vàng"], UI.GOLD)
			Audio.play("ting")
		else:
			say("%d điểm, qua!" % score, UI.GREEN)
			Audio.play("star")
		_update_info()
		_next_later(0.9)
		return
	lives -= 1
	say("%d điểm, chưa đạt %d" % [score, need], UI.ROSE)
	Audio.play("oops")
	UI.buzz(false)
	_update_info()
	if lives <= 0:
		offer_continue("Hết tim rồi", "Xem quảng cáo: thêm 1 tim", "thu_thach_life", _extra_life)
	else:
		_next_later(1.2)


func _next_later(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
	if is_inside_tree() and running:
		while paused and is_inside_tree():
			await get_tree().process_frame
		if running:
			next_piece()


func _extra_life() -> void:
	lives = 1
	_update_info()
	say("Thêm 1 tim!", UI.GOLD)
	_next_later(0.6)


func show_help() -> void:
	if paused:
		return
	paused = true
	if is_instance_valid(game):
		game.process_mode = Node.PROCESS_MODE_DISABLED
	Tutorial.replay(self, game_id, tutorial_targets(), func() -> void:
		paused = false
		if is_instance_valid(game):
			game.process_mode = Node.PROCESS_MODE_INHERIT)


func end_run() -> void:
	if is_instance_valid(game):
		game.queue_free()
		game = null
	super.end_run()


func collect_rewards() -> Dictionary:
	var coins := piece * int(cfg.get("coins_per_piece", 3))
	var lines: Array = ["Qua %d mảnh, tổng %d điểm" % [piece, total]]
	if coins > 0:
		lines.append("+%d xu" % coins)
	var gs := GameState.add_gold("scissors", int(gained["scissors"]))
	var gn := GameState.add_gold("needle", int(gained["needle"]))
	if gs > 0:
		lines.append("+%d kéo vàng: bước Cắt ở tiệm dễ hơn" % gs)
	if gn > 0:
		lines.append("+%d kim vàng: bước May ở tiệm dễ hơn" % gn)
	if gs + gn == 0:
		lines.append("Mảnh nào từ %d điểm thì được kéo vàng hoặc kim vàng" % int(cfg.get("gold_score", 90)))
	if piece > 0:
		Daily.note_corner("thu_thach", piece)
	return {"score": piece, "lines": lines, "coins": coins}
