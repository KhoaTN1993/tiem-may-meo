extends Control
## Sổ khách quen: mỗi khách có tim thân thiết (tối đa 3), thanh điểm tới tim kế tiếp,
## nút xem lại chuyện riêng đã mở. Khách chưa tới tiệm thì hiện ngày sẽ ghé.

var _list: VBoxContainer


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 40, 20)
	box.add_child(UI.label("Sổ khách quen", 72, UI.ROSE))
	box.add_child(UI.label("Khách càng vui càng thân. Mỗi tim mở một chuyện riêng.", 36))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 20)
	scroll.add_child(_list)
	var back := UI.button("Quay lại", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)
	_rebuild()


func _rebuild() -> void:
	for child in _list.get_children():
		child.queue_free()
	var open_ids: Array = GameState.unlocked_customers().map(func(c: Dictionary) -> String: return str(c.get("id", "")))
	for c: Dictionary in Data.customers:
		_list.add_child(_card(c, open_ids.has(str(c.get("id", "")))))


func _card(c: Dictionary, unlocked: bool) -> PanelContainer:
	var id := str(c.get("id", ""))
	var lv := Friends.level(id)
	var p := UI.panel(Color("#fffaf0") if unlocked else Color(1, 1, 1, 0.5), 36, 5, UI.ROSE if lv >= Friends.max_level() else UI.PINK)
	var row := UI.hbox(20)
	p.add_child(row)

	var portrait := CatFigure.new()
	portrait.setup_cat(id, false)
	portrait.wear("", Color.WHITE)
	portrait.custom_minimum_size = Vector2(190, 290)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		portrait.modulate = Color(0.2, 0.15, 0.2, 0.45)
	elif lv > 0:
		portrait.set_mood("happy")
	row.add_child(portrait)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	row.add_child(v)

	if not unlocked:
		v.add_child(UI.label("???", 46, UI.GREY.darkened(0.2), HORIZONTAL_ALIGNMENT_LEFT))
		var when := "Sẽ ghé tiệm vào ngày %d." % int(c.get("unlock_day", 1))
		if int(c.get("unlock_chapter", 0)) > 0:
			when = "Sẽ ghé tiệm ở chương %d." % int(c.get("unlock_chapter", 0))
		v.add_child(UI.label(when, 36, UI.GREY.darkened(0.3), HORIZONTAL_ALIGNMENT_LEFT))
		return p

	v.add_child(UI.label(str(c.get("name", id)), 48, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))
	var desc := UI.label(str(c.get("description", "")), 32, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)

	var hearts := UI.hbox(10)
	for i in Friends.max_level():
		hearts.add_child(Icon.new("heart" if i < lv else "heart_empty", 56))
	v.add_child(hearts)

	var target := Friends.next_threshold(id)
	var status := "Đã thân nhất với tiệm!" if target < 0 else "Điểm thân thiết: %d/%d" % [Friends.points(id), target]
	v.add_child(UI.label(status, 32, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	if target >= 0:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.value = Friends.level_ratio(id)
		bar.custom_minimum_size = Vector2(0, 20)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", _bar_style(UI.BG_DEEP))
		bar.add_theme_stylebox_override("fill", _bar_style(UI.PINK))
		v.add_child(bar)
	if Friends.special_unlocked(id):
		v.add_child(UI.label("Đã mở đơn đặc biệt", 32, UI.GREEN.darkened(0.2), HORIZONTAL_ALIGNMENT_LEFT))
	elif lv < 2:
		v.add_child(UI.label("Đủ 2 tim: mở đơn đặc biệt", 30, UI.GREY.darkened(0.35), HORIZONTAL_ALIGNMENT_LEFT))

	if lv > 0:
		var buttons := UI.hbox(12)
		for i in lv:
			var b := UI.button("Chuyện %d" % (i + 1), UI.GOLD if i == 2 else UI.PINK, 34, 120)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void: StoryScene.play(self, Friends.scene_for(id, i + 1)))
			buttons.add_child(b)
		v.add_child(buttons)
	return p


static func _bar_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(10)
	return s


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
