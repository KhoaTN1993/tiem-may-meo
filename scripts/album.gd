extends Control
## Album ảnh: mỗi khách quen một trang, mỗi món khách hay đặt một ô ảnh (autoload Album).
## Ảnh tự dán khi khách nhận đồ. Chạm ảnh để xem to và lưu ảnh về máy.

var _list: VBoxContainer
## "khách|món" -> thẻ ảnh (để kiểm tra).
var cards: Dictionary = {}
## Lớp ảnh to đang chụp (để kiểm tra).
var photo_view: Control


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 40, 20)
	box.add_child(UI.label("Album ảnh", 72, UI.ROSE))
	var sub := UI.label("Ảnh khách mặc đồ tiệm may: %d/%d. Mỗi món khách nhận là một tấm ảnh; đủ ảnh một trang được %d xu." % [Album.count(), Album.total(), Album.page_reward()], 34)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 18)
	scroll.add_child(_list)
	for c: Dictionary in Data.customers:
		_add_page(str(c.get("id", "")))
	var back := UI.button("Quay lại", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)


func _add_page(cid: String) -> void:
	var slots := Album.slots(cid)
	if slots.is_empty():
		return
	var met := GameState.served.has(cid) or Album.page_count(cid) > 0
	var title := str(Data.customer(cid).get("name", cid)) if met else "Khách chưa tới tiệm"
	var head := "%s · %d/%d" % [title, Album.page_count(cid), slots.size()]
	if Album.page_done(cid):
		head += " · Đủ trang!"
	var h := UI.label(head, 42, UI.GOLD.darkened(0.15) if Album.page_done(cid) else UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT)
	_list.add_child(h)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_list.add_child(grid)
	for g: String in slots:
		grid.add_child(_card(cid, g))


func _polaroid(cid: String, g: String, height: float, caption_size: int) -> PanelContainer:
	var ph := Album.photo(cid, g)
	var p := UI.panel(Color.WHITE, 14, 4, UI.GOLD if int(ph.get("stars", 0)) >= 3 else Color("#e8dde1"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(col)
	var frame := UI.panel(Color("#fdeff3"), 8)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(frame)
	var cat := CatFigure.new()
	cat.setup_cat(cid, false)
	cat.wear(g, Data.color_value(str(ph.get("color", ""))), str(ph.get("pattern", "")))
	cat.fancy_buttons = bool(ph.get("fancy", false))
	cat.set_mood("happy")
	cat.custom_minimum_size = Vector2(0, height)
	cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(cat)
	var gname := str(Data.garment(g).get("name", g)).get_slice(" (", 0)
	col.add_child(UI.label(gname, caption_size, UI.TEXT))
	var stars := int(ph.get("stars", 0))
	var row := UI.hbox(2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var star := Icon.new("star" if i < stars else "star_empty", caption_size + 6)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(star)
	col.add_child(row)
	var day := UI.label("Ngày %d" % int(ph.get("day", 1)), caption_size - 6, UI.GREY.darkened(0.3))
	day.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(day)
	return p


func _card(cid: String, g: String) -> Control:
	var p: PanelContainer
	if Album.has_photo(cid, g):
		p = _polaroid(cid, g, 300, 30)
		p.gui_input.connect(func(e: InputEvent) -> void:
			if Minigame.pointer_pressed(e):
				show_photo(cid, g))
	else:
		p = UI.panel(Color(1, 1, 1, 0.45), 14, 4, Color("#e8dde1"))
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.custom_minimum_size = Vector2(0, 400)
		p.add_child(col)
		col.add_child(UI.label("?", 90, UI.GREY))
		var gname := str(Data.garment(g).get("name", g)).get_slice(" (", 0)
		var t := UI.label("Chưa có ảnh\n" + gname, 28, UI.GREY.darkened(0.3))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards[Album.key(cid, g)] = p
	return p


func show_photo(cid: String, g: String) -> void:
	Audio.play("click")
	var ph := Album.photo(cid, g)
	var extra := _polaroid(cid, g, 620, 40)
	var cname := str(Data.customer(cid).get("name", cid))
	var gname := str(Data.garment(g).get("name", g)).get_slice(" (", 0).to_lower()
	var body := "%s mặc %s, %d sao." % [cname, gname, int(ph.get("stars", 0))]
	if int(ph.get("stars", 0)) < 3:
		body += " May lại món này được 3 sao thì ảnh đẹp hơn."
	Dialog.open(self, "", body, [
		{"text": "Lưu ảnh", "color": UI.BLUE, "action": save_photo.bind(cid, g)},
		{"text": "Đóng", "color": UI.GREY},
	], extra)


## Lưu ảnh về máy: hiện ảnh to trên nền tiệm, chụp màn hình rồi cất đi.
func save_photo(cid: String, g: String) -> String:
	photo_view = Control.new()
	add_child(photo_view)
	photo_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UI.BG
	photo_view.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	photo_view.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 30)
	center.add_child(col)
	col.add_child(UI.label("Tiệm May Mèo", 64, UI.ROSE))
	var pol := _polaroid(cid, g, 1000, 48)
	pol.custom_minimum_size = Vector2(860, 0)
	col.add_child(pol)
	var msg: String = await UI.take_photo(self, [])
	if is_instance_valid(photo_view):
		photo_view.queue_free()
	photo_view = null
	if is_inside_tree():
		UI.toast(self, msg)
	return msg


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
