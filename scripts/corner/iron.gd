extends CornerGame
## Trò ỦI ĐỒ: giữ ngón tay kéo bàn ủi qua các nếp nhăn cho phẳng hết trước khi bàn ủi nguội.
## Giữ bàn ủi đứng yên quá lâu thì cháy vải (trừ điểm). Mỗi bộ sau nhiều nếp hơn, nguội nhanh hơn.
## Số liệu ở data/corner.json, mục "ui_do".

const PASTELS: Array[String] = ["#f6b6c8", "#b9d7f2", "#c9e7c0", "#f7dca0", "#d9c8f0", "#fbd0b0"]

var cfg: Dictionary = {}
var level := 0              ## bộ đang ủi (từ 1)
var rounds_done := 0        ## số bộ đã ủi xong trong lượt
var coins_won := 0
var round_scores: Array[int] = []
var heat := 0.0
var heat_max := 1.0
var wrinkles: Array[Dictionary] = []   ## pos, angle, len, hp, max_hp
var scorches: Array[Vector2] = []
var ironing := false
var iron_pos := Vector2.ZERO
var _still := 0.0
var _last_pos := Vector2.ZERO
var _shape: PackedVector2Array = PackedVector2Array()
var _cloth := Color.WHITE
var _between := false       ## đang nghỉ giữa hai bộ
var _heat_bar: Control
var _steam: Array[Dictionary] = []


func _init() -> void:
	game_id = "ui_do"
	title = "Ủi đồ"
	cfg = Data.corner.get("ui_do", {})


func _build() -> void:
	_heat_bar = Control.new()
	_heat_bar.custom_minimum_size = Vector2(0, 54)
	_heat_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heat_bar.draw.connect(_draw_heat)
	_header.add_child(_heat_bar)


func tutorial_targets() -> Dictionary:
	return {"heat": _heat_bar}


func play_rect() -> Rect2:
	return Rect2(40, 560, size.x - 80, size.y - 660)


func start_run() -> void:
	super.start_run()
	level = 0
	rounds_done = 0
	coins_won = 0
	round_scores.clear()
	next_round()


func next_round() -> void:
	level += 1
	_between = false
	scorches.clear()
	ironing = false
	heat_max = maxf(float(cfg.get("heat_min", 8.0)), float(cfg.get("heat_seconds", 14.0)) - (level - 1) * float(cfg.get("heat_drop_per_level", 0.6)))
	heat = heat_max
	_cloth = Color(PASTELS[randi() % PASTELS.size()])
	_make_shape()
	_make_wrinkles()
	info.text = "Bộ thứ %d · ủi xong %d bộ" % [level, rounds_done]
	running = true
	queue_redraw()


func _make_shape() -> void:
	var shapes: Array = Data.cut_shapes.keys()
	var pts: Array = Data.cut_shapes.get(shapes[randi() % shapes.size()], []) if not shapes.is_empty() else []
	var r := play_rect().grow(-30)
	_shape = PackedVector2Array()
	for p: Variant in pts:
		var a: Array = p
		_shape.append(r.position + Vector2(float(a[0]) * r.size.x, float(a[1]) * r.size.y))
	if _shape.size() < 3:
		_shape = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _make_wrinkles() -> void:
	wrinkles.clear()
	var count := mini(int(cfg.get("base_wrinkles", 3)) + (level - 1) * int(cfg.get("wrinkles_per_level", 1)), int(cfg.get("max_wrinkles", 10)))
	var bounds := _shape_bounds()
	var tries := 0
	while wrinkles.size() < count and tries < 400:
		tries += 1
		var p := Vector2(randf_range(bounds.position.x, bounds.end.x), randf_range(bounds.position.y, bounds.end.y))
		if not Geometry2D.is_point_in_polygon(p, _shape):
			continue
		var gap := 150.0 if tries < 250 else 80.0
		var close := false
		for w: Dictionary in wrinkles:
			if (w["pos"] as Vector2).distance_to(p) < gap:
				close = true
				break
		if close:
			continue
		var hard := level >= int(cfg.get("stubborn_from_level", 3)) and randf() < float(cfg.get("stubborn_chance", 0.35))
		var hp := 2.0 if hard else 1.0
		wrinkles.append({"pos": p, "angle": randf_range(-0.6, 0.6), "len": randf_range(90.0, 150.0), "hp": hp, "max_hp": hp})


func _shape_bounds() -> Rect2:
	var r := Rect2(_shape[0], Vector2.ZERO)
	for p in _shape:
		r = r.expand(p)
	return r


func left_count() -> int:
	var n := 0
	for w: Dictionary in wrinkles:
		if float(w["hp"]) > 0.0:
			n += 1
	return n


func _gui_input(event: InputEvent) -> void:
	if not running or paused:
		return
	if Minigame.pointer_pressed(event):
		accept_event()
		ironing = true
		iron_pos = (event as InputEventMouseButton).position
		_last_pos = iron_pos
		_still = 0.0
	elif Minigame.pointer_released(event):
		ironing = false
	elif event is InputEventMouseMotion and ironing:
		iron_pos = (event as InputEventMouseMotion).position


## Một bước ủi tại pos trong dt giây (dùng cho cả chạm thật lẫn kiểm tra).
func apply_iron(pos: Vector2, dt: float) -> void:
	ironing = true
	iron_pos = pos
	step(dt)


func step(delta: float) -> void:
	if not running or paused or _between:
		return
	heat -= delta
	if ironing:
		var radius := float(cfg.get("iron_radius", 120))
		var rate := float(cfg.get("press_rate", 1.7))
		for w: Dictionary in wrinkles:
			if float(w["hp"]) <= 0.0:
				continue
			if (w["pos"] as Vector2).distance_to(iron_pos) <= radius:
				w["hp"] = float(w["hp"]) - rate * delta
				if randf() < 0.3:
					_steam.append({"pos": iron_pos + Vector2(randf_range(-60, 60), -40), "life": 0.8})
				if float(w["hp"]) <= 0.0:
					_flattened(w)
		# Đứng yên một chỗ quá lâu trên vải: cháy.
		if iron_pos.distance_to(_last_pos) < 6.0 and Geometry2D.is_point_in_polygon(iron_pos, _shape):
			_still += delta
			if _still >= float(cfg.get("scorch_seconds", 1.4)):
				_still = 0.0
				scorches.append(iron_pos)
				say("Cháy vải rồi!", UI.ROSE)
				Audio.play("oops")
				UI.buzz(false)
		else:
			_still = 0.0
		_last_pos = iron_pos
	if left_count() == 0:
		_round_won()
	elif heat <= 0.0:
		heat = 0.0
		ironing = false
		offer_continue("Bàn ủi nguội rồi", "Xem quảng cáo: hâm nóng (+%d giây)" % int(cfg.get("continue_seconds", 6.0)), "ui_do_heat", _reheat)
	queue_redraw()
	_heat_bar.queue_redraw()


func _reheat() -> void:
	heat = float(cfg.get("continue_seconds", 6.0))
	say("Nóng lại rồi!", UI.GOLD)


func _flattened(w: Dictionary) -> void:
	Audio.play("ting")
	UI.buzz(true)
	UI.sparkle(self, w["pos"], Color.WHITE, 14)


func _round_won() -> void:
	_between = true
	ironing = false
	var score := clampi(roundi(60.0 + 40.0 * heat / heat_max) - scorches.size() * int(cfg.get("scorch_penalty", 15)), 0, 100)
	round_scores.append(score)
	rounds_done += 1
	coins_won += int(cfg.get("coins_per_round", 6)) + level * int(cfg.get("coins_per_level", 2))
	say(UI.score_word(score) if score >= 60 else "Phẳng rồi!", UI.GREEN if score >= 90 else UI.GOLD)
	Audio.play("star")
	UI.sparkle(self, play_rect().get_center(), Color("#ffd54a"), 40)
	Daily.note_corner("ui_do", 1)
	info.text = "Bộ thứ %d · ủi xong %d bộ" % [level, rounds_done]
	var t := create_tween()
	t.tween_interval(0.9)
	t.tween_callback(func() -> void:
		if running:
			next_round())


func collect_rewards() -> Dictionary:
	var lines: Array = ["Ủi xong %d bộ" % rounds_done]
	var got := GameState.add_flat(rounds_done)
	if coins_won > 0:
		lines.append("+%d xu" % coins_won)
	if got > 0:
		lines.append("+%d đồ phẳng phiu (đang có %d): đơn may sau khách trả thêm" % [got, GameState.flat_items()])
	elif rounds_done > 0:
		lines.append("Đồ phẳng phiu đã đầy (%d)" % GameState.flat_items())
	return {"score": rounds_done, "lines": lines, "coins": coins_won}


func _process(delta: float) -> void:
	for s: Dictionary in _steam:
		s["life"] = float(s["life"]) - delta
		s["pos"] = (s["pos"] as Vector2) + Vector2(0, -90.0 * delta)
	_steam = _steam.filter(func(s: Dictionary) -> bool: return float(s["life"]) > 0.0)
	step(delta)
	if not _steam.is_empty():
		queue_redraw()


func _draw_heat() -> void:
	var r := Rect2(Vector2(0, 8), Vector2(_heat_bar.size.x, 38))
	_heat_bar.draw_rect(r, Color(1, 1, 1, 0.7))
	var ratio := clampf(heat / heat_max, 0.0, 1.0)
	var col := UI.ROSE.lerp(Color("#ff7a3d"), 1.0 - ratio)
	_heat_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * ratio, r.size.y)), col)
	_heat_bar.draw_rect(r, UI.TEXT, false, 3.0)
	var font := _heat_bar.get_theme_default_font()
	_heat_bar.draw_string(font, Vector2(14, 38), "Độ nóng bàn ủi", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UI.TEXT)


func _draw() -> void:
	var pr := play_rect()
	# Bàn ủi đồ: mặt bàn dài bo tròn.
	var board := pr.grow_individual(-10, 20, -10, -20)
	var sb := UI.style(Color("#cfd8e3"), 120, 8, Color("#8a9bb0"))
	sb.shadow_color = Color(0.35, 0.12, 0.2, 0.16)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 10)
	sb.draw(get_canvas_item(), board)
	if _shape.size() >= 3:
		var shadow := PackedVector2Array()
		for p in _shape:
			shadow.append(p + Vector2(8, 12))
		draw_colored_polygon(shadow, Color(0.3, 0.2, 0.25, 0.18))
		draw_colored_polygon(_shape, _cloth)
		draw_polyline(_shape, _cloth.darkened(0.3), 4.0, true)
	for s: Vector2 in scorches:
		draw_circle(s, 46, Color(0.45, 0.25, 0.1, 0.55))
		draw_circle(s, 28, Color(0.3, 0.15, 0.05, 0.6))
	for w: Dictionary in wrinkles:
		var hp := float(w["hp"])
		if hp <= 0.0:
			continue
		var a := clampf(hp / float(w["max_hp"]), 0.0, 1.0)
		var dir := Vector2.from_angle(float(w["angle"]))
		var half := float(w["len"]) / 2.0
		var c: Vector2 = w["pos"]
		var pts := PackedVector2Array()
		for i in 13:
			var t := -1.0 + 2.0 * i / 12.0
			pts.append(c + dir * half * t + dir.orthogonal() * sin(t * PI * 3.0) * 12.0)
		var hard := float(w["max_hp"]) > 1.0
		draw_polyline(pts, Color(_cloth.darkened(0.45), 0.35 + 0.55 * a), 10.0 if hard else 7.0, true)
		var hi := PackedVector2Array()
		for p in pts:
			hi.append(p + Vector2(0, -6))
		draw_polyline(hi, Color(1, 1, 1, 0.35 * a), 4.0, true)
	for s: Dictionary in _steam:
		draw_circle(s["pos"], 22.0 * (1.2 - float(s["life"])), Color(1, 1, 1, 0.5 * float(s["life"])))
	_draw_iron(iron_pos if ironing else Vector2(pr.end.x - 140, pr.end.y - 90))


func _draw_iron(at: Vector2) -> void:
	var ratio := clampf(heat / heat_max, 0.0, 1.0)
	var sole := PackedVector2Array([at + Vector2(-110, 50), at + Vector2(110, 50), at + Vector2(60, -40), at + Vector2(-110, -40)])
	var sh := PackedVector2Array()
	for p in sole:
		sh.append(p + Vector2(10, 16))
	draw_colored_polygon(sh, Color(0.2, 0.1, 0.15, 0.25))
	if ironing:
		draw_circle(at, float(cfg.get("iron_radius", 120)), Color(1.0, 0.55, 0.3, 0.12 + 0.12 * ratio))
	draw_colored_polygon(sole, Color("#9aa7b8"))
	var top := PackedVector2Array([at + Vector2(-100, 36), at + Vector2(96, 36), at + Vector2(52, -32), at + Vector2(-100, -32)])
	draw_colored_polygon(top, UI.ROSE.lerp(UI.GREY, 1.0 - ratio))
	draw_rect(Rect2(at + Vector2(-70, -110), Vector2(110, 26)), UI.TEXT)
	draw_line(at + Vector2(-60, -86), at + Vector2(-60, -32), UI.TEXT, 14.0)
	draw_line(at + Vector2(30, -86), at + Vector2(30, -32), UI.TEXT, 14.0)
	draw_circle(at + Vector2(-40, 4), 10, Color(1.0, 0.85, 0.3, ratio))
