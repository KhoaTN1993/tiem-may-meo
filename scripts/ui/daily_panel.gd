class_name DailyPanel
extends VBoxContainer
## Hộp thoại "Việc hôm nay": 3 việc, tiến độ, nút Nhận xu, thưởng xong cả 3 và chuỗi ngày.
##
## Ví dụ: DailyPanel.open(self)


static func open(parent: Control) -> Dialog:
	var p := DailyPanel.new()
	return Dialog.open(parent, "Việc hôm nay", "", [{"text": "Xong", "color": UI.ROSE}], p)


func _ready() -> void:
	add_theme_constant_override("separation", 18)
	Daily.updated.connect(_rebuild)
	Stamps.updated.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	var list := Daily.tasks()
	for i in list.size():
		add_child(_task_row(i, list[i]))

	var bonus := UI.panel(Color("#fff3d6"), 30, 4, UI.GOLD)
	var row := UI.hbox(16)
	bonus.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label("Xong cả 3 việc: +%d xu" % Daily.bonus_amount(), 40, UI.BROWN, HORIZONTAL_ALIGNMENT_LEFT))
	var days := Daily.streak()
	var streak_text := "Chuỗi ngày liên tiếp: %d ngày" % days if days > 0 else "Mỗi ngày nhận ít nhất 1 việc để có chuỗi ngày"
	info.add_child(UI.label(streak_text, 34, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(info)
	if Daily.bonus_claimed():
		row.add_child(_small_button("Đã nhận", UI.GREY, true))
	else:
		var b := _small_button("Nhận", UI.GOLD, not Daily.all_claimed())
		b.pressed.connect(_claim_bonus.bind(b))
		row.add_child(b)
	add_child(bonus)
	add_child(_stamp_card())


## Thẻ tích dấu hàng tuần: 12 ô dấu chân mèo, quà ở các mốc.
func _stamp_card() -> PanelContainer:
	var p := UI.panel(Color("#eef7ee"), 30, 4, UI.GREEN)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var head := UI.label("Thẻ tích dấu tuần này · còn %d ngày" % Stamps.days_left(), 38, UI.GREEN.darkened(0.35), HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(head)
	var grid := Control.new()
	grid.custom_minimum_size = Vector2(0, 160)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.draw.connect(_draw_stamps.bind(grid))
	v.add_child(grid)
	var row := UI.hbox(12)
	for r: Dictionary in Stamps.rewards():
		var at := int(r.get("at", 0))
		var text := "%d dấu\n%s" % [at, Stamps.reward_text(r).replace(" + ", "\n+ ")]
		var b: Button
		if Stamps.claimed(at):
			b = _small_button("Đã nhận", UI.GREY, true)
		else:
			b = _small_button(text, UI.GREEN if Stamps.count() >= at else UI.GREY, Stamps.count() < at)
			b.pressed.connect(_claim_stamp.bind(at, b))
		b.add_theme_font_size_override("font_size", 28)
		b.custom_minimum_size = Vector2(0, 130)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	v.add_child(row)
	var note := UI.label("Đóng dấu: khách khen 3 sao, chơi xong lượt trò nhỏ, mèo hiếm ghé (+1), xong cả 3 việc (+2). Tối đa %d dấu mỗi ngày, hôm nay đã có %d." % [Stamps.per_day(), Stamps.today_count()], 28, UI.GREY.darkened(0.35), HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	return p


func _draw_stamps(c: Control) -> void:
	var n := Stamps.slots()
	var per_row := 6
	var gap := c.size.x / per_row
	var r := minf(gap * 0.38, 38.0)
	var marks: Array = Stamps.rewards().map(func(x: Dictionary) -> int: return int(x.get("at", 0)))
	for i in n:
		var center := Vector2(gap * (i % per_row + 0.5), 40.0 + (i / per_row) * 80.0)
		var filled := i < Stamps.count()
		var ring := UI.GOLD if marks.has(i + 1) else UI.GREEN.darkened(0.1)
		c.draw_circle(center, r, Color.WHITE)
		c.draw_arc(center, r, 0.0, TAU, 40, ring, 4.0 if marks.has(i + 1) else 2.5, true)
		if filled:
			_paw(c, center, r * 0.85, UI.ROSE)


## Dấu chân mèo.
static func _paw(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	c.draw_circle(at + Vector2(0, r * 0.22), r * 0.42, col)
	for t: Vector2 in [Vector2(-0.48, -0.18), Vector2(-0.18, -0.5), Vector2(0.18, -0.5), Vector2(0.48, -0.18)]:
		c.draw_circle(at + t * r, r * 0.17, col)


func _claim_stamp(at: int, b: Button) -> void:
	var got := Stamps.claim(at)
	if not got.is_empty():
		Audio.play("confetti")
		_float_text(b, "+%d xu" % int(got.get("coins", 0)))


func _task_row(index: int, task: Dictionary) -> PanelContainer:
	var done := Daily.is_done(task)
	var claimed := bool(task.get("claimed", false))
	var p := UI.panel(Color.WHITE, 30, 3, UI.GREEN if done else UI.PINK)
	var row := UI.hbox(16)
	p.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label(str(task.get("text", "")), 42, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var n := int(task.get("n", 1))
	var progress := mini(int(task.get("progress", 0)), n)
	info.add_child(UI.label("%d/%d · thưởng %d xu" % [progress, n, int(task.get("reward", 0))], 34, UI.GREEN.darkened(0.25) if done else UI.GREY.darkened(0.35), HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(info)
	if claimed:
		row.add_child(_small_button("Đã nhận", UI.GREY, true))
	else:
		var b := _small_button("Nhận", UI.GREEN, not done)
		b.pressed.connect(_claim.bind(index, b))
		row.add_child(b)
	return p


func _small_button(text: String, color: Color, disabled: bool) -> Button:
	var b := UI.button(text, color, 38, 120)
	b.custom_minimum_size = Vector2(200, 120)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = disabled
	return b


func _claim(index: int, b: Button) -> void:
	var got := Daily.claim(index)
	if got > 0:
		Audio.play("coin")
		_float_text(b, "+%d xu" % got)


func _claim_bonus(b: Button) -> void:
	var got := Daily.claim_bonus()
	if got > 0:
		Audio.play("confetti")
		_float_text(b, "+%d xu" % got)


## Chữ "+30 xu" bay lên từ nút vừa bấm.
func _float_text(from: Control, text: String) -> void:
	var root := get_tree().current_scene as Control
	if root == null:
		return
	var l := UI.label(text, 56, UI.GOLD.darkened(0.2))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 50
	root.add_child(l)
	l.global_position = from.get_global_rect().get_center() - Vector2(80, 60)
	var t := l.create_tween()
	t.set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - 160.0, 0.9)
	t.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	t.chain().tween_callback(l.queue_free)
