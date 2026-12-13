extends Control
## Trang trí tiệm: mua đồ bằng xu, bày ra hoặc cất đi (data/decor.json).
## Khung xem trước ở trên vẽ lại tiệm bằng ShopArt với đồ đang bày.

## Khung cảnh ảo để vẽ xem trước, cùng tỉ lệ với màn tiệm.
const STAGE := Vector2(1080, 1150)

var _preview: Control
var _list: VBoxContainer


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 36, 20)
	box.add_child(Hud.new())
	box.add_child(UI.label("Trang trí tiệm", 72, UI.ROSE))

	var frame := UI.panel(UI.CREAM, 30, 4, UI.GOLD)
	box.add_child(frame)
	_preview = Control.new()
	_preview.custom_minimum_size = Vector2(0, 520)
	_preview.clip_contents = true
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.draw.connect(_draw_preview)
	frame.add_child(_preview)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 18)
	scroll.add_child(_list)
	var back := UI.button("Quay lại", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)
	_refresh()


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	if Events.is_active():
		var note := UI.label("Dịp Tết: đèn lồng và câu đối được treo miễn phí.", 34, UI.ROSE)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(note)
	for item: Dictionary in Data.decor:
		_list.add_child(_card(item))
	_preview.queue_redraw()


func _card(item: Dictionary) -> PanelContainer:
	var id := str(item.get("id", ""))
	var owned := GameState.decor_owned(id)
	var card := UI.panel(UI.CREAM, 32, 4, UI.ROSE if GameState.decor_shown(id) else UI.PINK)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var title := str(item.get("name", id))
	if bool(item.get("tet", false)):
		title += " · Đồ Tết"
	v.add_child(UI.label(title, 46, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var desc := UI.label(str(item.get("description", "")), 34, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	var fans := Visitors.liking(id)
	if not fans.is_empty():
		var names: Array = fans.map(func(f: Dictionary) -> String: return str(f.get("name", "")) if Visitors.is_met(str(f.get("id", ""))) else "một mèo hiếm chưa gặp")
		var fan := UI.label("Mèo hiếm thích món này: " + ", ".join(names), 32, UI.GREEN.darkened(0.25), HORIZONTAL_ALIGNMENT_LEFT)
		fan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(fan)
	if owned:
		var shown := GameState.decor_shown(id)
		var b := UI.button("Đang bày · Cất đi" if shown else "Đang cất · Bày ra", UI.GOLD if shown else UI.GREEN, 42, 124)
		b.pressed.connect(_toggle.bind(id))
		v.add_child(b)
	else:
		var price := int(item.get("price", 0))
		var need := int(item.get("need_buttons", 0))
		var label := "Mua: %d xu" % price if price > 0 else "Nhận và bày ra"
		if not GameState.decor_ready(id):
			if int(item.get("need_gifts", 0)) > 0:
				label = "Gói hộp quà: %d/%d" % [GameState.gifts_total(), int(item.get("need_gifts", 0))]
			elif int(item.get("need_bracelets", 0)) > 0:
				label = "Đính vòng cườm: %d/%d" % [GameState.bracelets_total(), int(item.get("need_bracelets", 0))]
			else:
				label = "Gom cúc đẹp: %d/%d" % [GameState.buttons_total(), need]
		var buy := UI.button(label, UI.GREEN, 42, 124)
		buy.disabled = GameState.coins < price or not GameState.decor_ready(id)
		buy.pressed.connect(_buy.bind(id))
		v.add_child(buy)
	return card


func _buy(id: String) -> void:
	if GameState.buy_decor(id):
		Audio.play("coin")
		UI.toast(self, "Đã bày %s!" % str(Data.decor_item(id).get("name", "")))
		_refresh()


func _toggle(id: String) -> void:
	Audio.play("click")
	GameState.toggle_decor(id)
	_refresh()


## Vẽ thu nhỏ khung cảnh tiệm với đồ đang bày (giống màn tiệm).
func _draw_preview() -> void:
	var k := minf(_preview.size.x / STAGE.x, _preview.size.y / STAGE.y)
	var off := Vector2((_preview.size.x - STAGE.x * k) / 2.0, (_preview.size.y - STAGE.y * k) / 2.0)
	var decor: Array = GameState.shown_decor()
	for e: String in Events.decor():
		if not decor.has(e):
			decor.append(e)
	if Story.all_done():
		decor.append("bien_vang")
	_preview.draw_set_transform(off, 0.0, Vector2(k, k))
	var fy := STAGE.y * 0.74
	ShopArt.draw_room(_preview, STAGE, fy, get_theme_default_font(), decor)
	ShopArt.draw_counter(_preview, fy, STAGE.y, decor)
	_preview.draw_set_transform(Vector2.ZERO)


func go_back() -> void:
	SceneRouter.go("res://scenes/upgrades.tscn")
