extends CornerGame
## Trò XÂU KIM: cây kim lắc qua lại, chạm màn hình đúng lúc lỗ kim nằm ngay trên đầu sợi chỉ.
## Xâu được càng nhiều kim, kim lắc càng nhanh và lỗ càng nhỏ; trượt hết mạng là hết lượt.
## Số liệu ở data/corner.json, mục "xau_kim".

const NEEDLE_COLORS: Array[String] = ["#c9ced6", "#e0a93b", "#d94f7c", "#5b84d6", "#4caf6a"]

var cfg: Dictionary = {}
var threaded := 0           ## số kim xâu được trong lượt
var perfects := 0
var lives := 3
var speed := 1.0
var eye_w := 0.12           ## bề rộng lỗ kim (phần của vùng chơi)
var eye_x := 0.5            ## vị trí lỗ kim (0..1 theo chiều ngang vùng chơi)
var _phase := 0.0
var _time := 0.0
var _shot := 0.0            ## >0: sợi chỉ đang bay lên
var _shot_hit := false
var _wait := 0.0            ## nghỉ ngắn sau mỗi lần chạm
var _needle_color := Color("#c9ced6")
var _needle_box: Control


func _init() -> void:
	game_id = "xau_kim"
	title = "Xâu kim"
	cfg = Data.corner.get("xau_kim", {})


func _build() -> void:
	_needle_box = Control.new()
	_needle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_needle_box)
	resized.connect(_place_box)
	_place_box()


func _place_box() -> void:
	var pr := play_rect()
	_needle_box.position = Vector2(pr.position.x, pr.position.y + 100)
	_needle_box.size = Vector2(pr.size.x, pr.size.y * 0.45)


func tutorial_targets() -> Dictionary:
	return {"needle": _needle_box}


func start_run() -> void:
	super.start_run()
	threaded = 0
	perfects = 0
	lives = int(cfg.get("lives", 3))
	speed = float(cfg.get("start_speed", 0.85))
	eye_w = float(cfg.get("eye_width", 0.12))
	_phase = randf() * TAU
	_wait = 0.4
	_shot = 0.0
	_update_info()


func _update_info() -> void:
	info.text = "Kim: %d · Mạng: %s" % [threaded, "♥".repeat(maxi(lives, 0))]


func _gui_input(event: InputEvent) -> void:
	if running and not paused and Minigame.pointer_pressed(event):
		accept_event()
		tap()


## Chạm: xâu nếu lỗ kim đang nằm trên sợi chỉ (giữa vùng chơi). Trả true nếu xâu được.
func tap() -> bool:
	if not running or paused or _wait > 0.0:
		return false
	var d := absf(eye_x - 0.5)
	var half := eye_w / 2.0
	_shot = 0.25
	_wait = 0.45
	if d <= half:
		_shot_hit = true
		threaded += 1
		var perfect := d <= half * float(cfg.get("perfect", 0.35))
		if perfect:
			perfects += 1
			say("Chuẩn!", UI.GREEN)
			UI.sparkle(self, _eye_point(), Color("#ffd54a"), 30)
			Audio.play("ting")
		else:
			say("Qua rồi!", UI.GOLD)
			Audio.play("star")
		UI.buzz(true)
		speed = minf(speed + float(cfg.get("speed_step", 0.05)), float(cfg.get("max_speed", 3.0)))
		eye_w = maxf(eye_w - float(cfg.get("eye_shrink", 0.003)), float(cfg.get("eye_min", 0.055)))
		_needle_color = Color(NEEDLE_COLORS[threaded % NEEDLE_COLORS.size()])
		_update_info()
		return true
	_shot_hit = false
	lives -= 1
	say("Trượt!", UI.ROSE)
	Audio.play("oops")
	UI.buzz(false)
	_update_info()
	if lives <= 0:
		_wait = 0.0
		offer_continue("Hết mạng rồi", "Xem quảng cáo: thêm 1 mạng", "xau_kim_life", _extra_life)
	return false


func _extra_life() -> void:
	lives = 1
	_wait = 0.6
	_update_info()
	say("Thêm 1 mạng!", UI.GOLD)


func collect_rewards() -> Dictionary:
	var per := maxi(1, int(cfg.get("needles_per_spool", 5)))
	var got := GameState.add_spools(threaded / per)
	var coins := threaded * int(cfg.get("coins_per_needle", 2))
	Daily.note_corner("xau_kim", threaded)
	var lines: Array = ["Xâu được %d kim (%d lần chuẩn)" % [threaded, perfects]]
	if coins > 0:
		lines.append("+%d xu" % coins)
	if got > 0:
		lines.append("+%d cuộn chỉ mới (đang có %d): bước May ở tiệm êm tay hơn" % [got, GameState.spools()])
	elif threaded >= per:
		lines.append("Cuộn chỉ đã đầy (%d)" % GameState.spools())
	else:
		lines.append("Xâu đủ %d kim để được một cuộn chỉ" % per)
	return {"score": threaded, "lines": lines, "coins": coins}


func _process(delta: float) -> void:
	_time += delta
	if _shot > 0.0:
		_shot = maxf(_shot - delta, 0.0)
	if running and not paused:
		if _wait > 0.0:
			_wait = maxf(_wait - delta, 0.0)
		var wobble := 1.0
		if threaded >= int(cfg.get("wobble_from", 10)):
			wobble += 0.35 * sin(_time * 1.7)
		_phase += speed * wobble * delta * PI
		eye_x = 0.5 + 0.4 * sin(_phase)
	queue_redraw()


func _eye_point() -> Vector2:
	var b := Rect2(_needle_box.position, _needle_box.size)
	return Vector2(b.position.x + b.size.x * eye_x, b.position.y + b.size.y * 0.78)


func _draw() -> void:
	var pr := play_rect()
	var panel := UI.style(Color(1, 1, 1, 0.55), 40)
	panel.draw(get_canvas_item(), pr)
	var eye := _eye_point()
	var w := pr.size.x * eye_w
	# Cây kim: thân dài từ trên xuống, lỗ kim gần đầu dưới.
	var top := Vector2(eye.x, pr.position.y + 60)
	var tip := Vector2(eye.x, eye.y + 170)
	var body_w := maxf(w * 0.75 + 16.0, 30.0)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-body_w / 2.0 + 10, 0), top + Vector2(body_w / 2.0 - 10, 0),
		eye + Vector2(body_w / 2.0, 30), tip, eye + Vector2(-body_w / 2.0, 30)]), _needle_color.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([top + Vector2(-body_w / 2.0 + 16, 0), top + Vector2(-2, 0),
		tip + Vector2(-2, -20), eye + Vector2(-body_w / 2.0 + 6, 30)]), _needle_color.lightened(0.35))
	draw_circle(top, body_w / 2.0, _needle_color.darkened(0.1))
	# Lỗ kim
	var hole := Rect2(eye - Vector2(w / 2.0, 46), Vector2(w, 92))
	var sb := UI.style(UI.BG, int(minf(w, 92) / 2.0), 4, _needle_color.darkened(0.45))
	sb.draw(get_canvas_item(), hole)
	# Sợi chỉ từ dưới lên, ngay giữa.
	var cx := pr.position.x + pr.size.x / 2.0
	var base := Vector2(cx, pr.end.y - 80)
	var reach := eye.y + 60.0
	if _shot > 0.0:
		var t := 1.0 - _shot / 0.25
		reach = lerpf(eye.y + 60.0, eye.y - (80.0 if _shot_hit else -20.0), t)
	draw_line(Vector2(cx, pr.position.y + 40), Vector2(cx, eye.y - 120), Color(UI.ROSE, 0.18), 4.0)
	draw_line(base, Vector2(cx, reach), UI.ROSE.darkened(0.1), 10.0)
	draw_circle(Vector2(cx, reach), 7, UI.ROSE)
	# Cuộn chỉ ở dưới
	draw_rect(Rect2(base + Vector2(-70, -10), Vector2(140, 90)), UI.ROSE)
	draw_rect(Rect2(base + Vector2(-90, -24), Vector2(180, 22)), UI.BROWN)
	draw_rect(Rect2(base + Vector2(-90, 78), Vector2(180, 22)), UI.BROWN)
