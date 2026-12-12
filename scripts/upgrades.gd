extends Control
## Nâng cấp tiệm: mỗi nâng cấp 3 cấp, giá tăng dần (data/upgrades.json).

var _list: VBoxContainer


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 36, 20)
	box.add_child(Hud.new())
	box.add_child(UI.label("Nâng cấp tiệm", 72, UI.ROSE))
	var decor := UI.button("Trang trí tiệm", UI.ROSE, 46, 124)
	decor.pressed.connect(func() -> void: SceneRouter.go("res://scenes/decor.tscn"))
	box.add_child(decor)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 20)
	scroll.add_child(_list)
	var back := UI.button("Quay lại tiệm", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)
	_refresh()


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for u: Dictionary in Data.upgrades:
		_list.add_child(_card(u))


func _card(u: Dictionary) -> PanelContainer:
	var id := str(u.get("id", ""))
	var level := GameState.upgrade_level(id)
	var max_level := GameState.upgrade_max_level(id)
	var cost := GameState.upgrade_cost(id)
	var effects: Array = u.get("effects", [])

	var card := UI.panel(UI.CREAM, 36, 4, UI.PINK)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var head := UI.hbox(16)
	var name_label := UI.label(str(u.get("name", "")), 52, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	for i in max_level:
		head.add_child(Icon.new("star" if i < level else "star_empty", 56))
	v.add_child(head)
	v.add_child(UI.label(str(u.get("description", "")), 40, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var now_text := str(effects[level]) if level < effects.size() else ""
	if cost < 0:
		v.add_child(UI.label("Đã tối đa: " + now_text, 40, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT))
	else:
		var next_text := str(effects[level + 1]) if level + 1 < effects.size() else ""
		v.add_child(UI.label("Cấp %d → %d: %s" % [level, level + 1, next_text], 40, UI.BROWN, HORIZONTAL_ALIGNMENT_LEFT))
		var buy := UI.button("Mua: %d xu" % cost, UI.GREEN, 48, 124)
		buy.disabled = GameState.coins < cost
		buy.pressed.connect(_buy.bind(id))
		v.add_child(buy)
	return card


func _buy(id: String) -> void:
	if GameState.buy_upgrade(id):
		Audio.play("coin")
		UI.toast(self, "Đã nâng cấp!")
		_refresh()


func go_back() -> void:
	SceneRouter.go("res://scenes/shop.tscn")
