extends Control
## Thử đồ tự do: chọn mèo, chọn bộ đồ đã may được (mở khóa trong tiệm), đổi màu, chụp ảnh.

var _cat: CatFigure
var _cat_id: String = ""
var _garment: String = ""
var _color: Color = Color("#f29bb8")
var _pattern: String = "tron"
var _controls: VBoxContainer


func _ready() -> void:
	UI.background(self, Color("#fbe3ea"))
	var box := UI.screen_box(self, 30, 16)
	box.add_child(UI.label("Thử đồ tự do", 66, UI.ROSE))

	var stage := CenterContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(stage)
	_cat = CatFigure.new()
	_cat.custom_minimum_size = Vector2(440, 760)
	stage.add_child(_cat)

	_controls = VBoxContainer.new()
	_controls.add_theme_constant_override("separation", 14)
	box.add_child(_controls)

	# Mèo: khách đã mở khóa + ông chủ
	var cats: Array = [Data.owner_cat]
	cats.append_array(GameState.unlocked_customers())
	var cat_row := _scroll_row()
	for c: Dictionary in cats:
		var b := UI.button(str(c.get("name", "")), Color(str(c.get("fur", "#ffffff"))), 40, 124)
		b.custom_minimum_size = Vector2(230, 124)
		b.pressed.connect(_pick_cat.bind(str(c.get("id", ""))))
		cat_row.add_child(b)

	# Đồ đã từng may
	var g_row := _scroll_row()
	if GameState.made_garments.is_empty():
		# Nằm trong hàng cuộn nên không được tự xuống dòng (sẽ bị bóp thành một cột chữ dọc).
		var hint := UI.label("May xong một bộ trong tiệm để mở khóa tủ đồ!", 40)
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		g_row.add_child(hint)
	else:
		var none := UI.button("Không mặc", UI.GREY, 40, 124)
		none.custom_minimum_size = Vector2(260, 124)
		none.pressed.connect(_pick_garment.bind(""))
		g_row.add_child(none)
		for g: Dictionary in Data.garments:
			var gid := str(g.get("id", ""))
			if GameState.made_garments.has(gid):
				var b := UI.button(str(g.get("name", "")), UI.CREAM, 40, 124)
				b.custom_minimum_size = Vector2(300, 124)
				b.pressed.connect(_pick_garment.bind(gid))
				g_row.add_child(b)

	# Màu
	var c_row := _scroll_row()
	for col: Dictionary in Data.colors:
		if not GameState.color_unlocked(str(col.get("id", ""))):
			continue
		var cv := Color(str(col.get("hex", "#ffffff")))
		var b := UI.button(str(col.get("name", "")), cv, 38, 124)
		b.custom_minimum_size = Vector2(230, 124)
		b.pressed.connect(_pick_color.bind(cv))
		c_row.add_child(b)

	# Họa tiết đã mở ở Ghép mảnh vải (chỉ hiện khi có ít nhất một họa tiết ngoài Trơn).
	var opened: Array = Data.patterns.filter(func(p: Dictionary) -> bool: return GameState.pattern_unlocked(str(p.get("id", ""))))
	if opened.size() > 1:
		var p_row := _scroll_row()
		for p: Dictionary in opened:
			var pb := UI.button(str(p.get("name", "")), UI.CREAM, 38, 124)
			pb.custom_minimum_size = Vector2(230, 124)
			pb.pressed.connect(_pick_pattern.bind(str(p.get("id", ""))))
			p_row.add_child(pb)

	var row := UI.hbox(20)
	var photo := UI.button("Chụp ảnh", UI.BLUE)
	photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	photo.pressed.connect(_take_photo)
	row.add_child(photo)
	var back := UI.button("Quay lại", UI.GREY)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(go_back)
	row.add_child(back)
	_controls.add_child(row)

	_pick_cat(str(Data.owner_cat.get("id", "ong_chu")))
	if not GameState.made_garments.is_empty():
		_pick_garment(str(GameState.made_garments[0]))


func _scroll_row() -> HBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 136)
	_controls.add_child(scroll)
	var h := UI.hbox(14)
	scroll.add_child(h)
	return h


func _pick_cat(id: String) -> void:
	_cat_id = id
	_cat.setup_cat(id, true)
	_cat.bounce()


func _pick_garment(id: String) -> void:
	_garment = id
	_cat.wear(id, _color, _pattern)
	_cat.bounce()


func _pick_color(c: Color) -> void:
	_color = c
	_cat.wear(_garment, _color, _pattern)


func _pick_pattern(id: String) -> void:
	_pattern = id
	_cat.wear(_garment, _color, _pattern)


func _take_photo() -> void:
	var msg: String = await UI.take_photo(self, [_controls])
	UI.toast(self, msg)


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
