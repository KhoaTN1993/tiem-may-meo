extends Control
## Sổ truyện (cuốn Sổ mẫu trong truyện): các chương đã xong có câu trong Sổ mẫu và nút xem lại,
## chương đang chơi hiện mục tiêu, chương sau còn khoá.

var _list: VBoxContainer


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 40, 20)
	box.add_child(UI.label("Sổ truyện", 72, UI.ROSE))
	box.add_child(UI.label("Mỗi chương xong là một trang Sổ mẫu được ghép lại.", 38))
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
	for i in Story.chapter_count():
		_list.add_child(_card(i))
	if Story.all_done():
		var end := UI.label("Bạn đã đi hết truyện chính cùng tiệm. Biển Vàng đã treo trên cửa!", 38, UI.ROSE)
		end.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(end)


func _card(i: int) -> PanelContainer:
	var ch: Dictionary = Data.chapters[i]
	var id := str(ch.get("id", ""))
	var current := Story.chapter_index()
	var done := i < current
	var locked := i > current
	var p := UI.panel(Color("#fffaf0") if not locked else Color(1, 1, 1, 0.5), 36, 5, UI.GOLD if done else UI.PINK)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	if locked:
		v.add_child(UI.label("Chương %d · ???" % (i + 1), 46, UI.GREY.darkened(0.2), HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(UI.label("Xong chương trước để mở.", 36, UI.GREY.darkened(0.3), HORIZONTAL_ALIGNMENT_LEFT))
		return p
	v.add_child(UI.label("Chương %d · %s" % [i + 1, str(ch.get("title", ""))], 46, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))
	if done:
		v.add_child(UI.label("“%s”" % str(ch.get("page", "")), 40, UI.BROWN, HORIZONTAL_ALIGNMENT_LEFT))
	else:
		for line: String in Story.goal_lines():
			v.add_child(UI.label(line, 38, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var row := UI.hbox(16)
	var intro := UI.button("Xem mở đầu", UI.PINK, 40, 120)
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.pressed.connect(func() -> void: StoryScene.play(self, Story.scene_for(id, "intro")))
	row.add_child(intro)
	if done:
		var outro := UI.button("Xem đoạn kết", UI.GOLD, 40, 120)
		outro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outro.pressed.connect(func() -> void: StoryScene.play(self, Story.scene_for(id, "outro")))
		row.add_child(outro)
	v.add_child(row)
	return p


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
