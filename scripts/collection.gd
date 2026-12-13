extends Control
## Sổ sưu tập: mèo hiếm đã gặp (data/visitors.json). Mèo chưa gặp hiện bóng mờ và gợi ý món đồ nó thích.
## Chạm mèo đã gặp để xem chuyện và kỷ vật nó để lại.

var _list: GridContainer
## id -> thẻ (để kiểm tra).
var cards: Dictionary = {}


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 40, 20)
	box.add_child(UI.label("Sổ sưu tập", 72, UI.ROSE))
	var sub := UI.label("Mèo hiếm đã gặp: %d/%d. Bày đúng đồ trang trí thì mèo hiếm sẽ ghé tiệm." % [Visitors.met_count(), Visitors.total()], 34)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = GridContainer.new()
	_list.columns = 2
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 20)
	_list.add_theme_constant_override("v_separation", 20)
	scroll.add_child(_list)
	for v: Dictionary in Visitors.list:
		_list.add_child(_card(v))
	var back := UI.button("Quay lại", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)


func _card(v: Dictionary) -> PanelContainer:
	var id := str(v.get("id", ""))
	var met := Visitors.is_met(id)
	var p := UI.panel(Color("#fffaf0") if met else Color(1, 1, 1, 0.5), 36, 5, UI.GOLD if met else UI.PINK)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(col)
	var portrait := CatFigure.new()
	portrait.setup_cat(id, false)
	portrait.wear("", Color.WHITE)
	portrait.custom_minimum_size = Vector2(0, 360)
	if not met:
		portrait.modulate = Color(0.15, 0.1, 0.15, 0.5)
	else:
		portrait.set_mood("happy")
	col.add_child(portrait)
	if met:
		col.add_child(UI.label(str(v.get("name", id)), 40, UI.ROSE))
		col.add_child(UI.label("Đã ghé %d lần" % Visitors.visits(id), 30, UI.TEXT))
		p.gui_input.connect(func(e: InputEvent) -> void:
			if Minigame.pointer_pressed(e):
				show_details(id))
	else:
		col.add_child(UI.label("???", 40, UI.GREY.darkened(0.2)))
		var h := UI.label("Thích: " + Visitors.hint(v), 28, UI.GREY.darkened(0.35))
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(h)
	cards[id] = p
	return p


func show_details(id: String) -> void:
	var v: Dictionary = Visitors.info(id)
	Audio.play("click")
	var body := "%s\n\nKỷ vật: %s.\nGặp lần đầu ngày %d, đã ghé %d lần." % [str(v.get("description", "")), str(v.get("memento", "")),
			int((GameState.visitors_state.get("first_day", {}) as Dictionary).get(id, GameState.day)), Visitors.visits(id)]
	Dialog.open(self, str(v.get("name", id)), body, [{"text": "Đóng", "color": UI.GREY}])


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
