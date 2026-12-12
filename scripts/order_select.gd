extends Control
## Chọn loại đồ, vải, màu theo yêu cầu của khách (và họa tiết nếu đã mở) rồi bấm "Bắt đầu may".

var _garment: String = ""
var _fabric: String = ""
var _color: String = ""
var _pattern: String = "tron"
var _start: Button


func _ready() -> void:
	if not GameState.has_open_order():
		GameState.new_order()
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 36, 18)

	# Yêu cầu của khách
	var order: Dictionary = GameState.order
	var info: Dictionary = Data.customer(str(order["customer"]))
	var req: Dictionary = order["request"]
	var ask := UI.panel(Color.WHITE, 36, 5, UI.PINK)
	var ask_row := UI.hbox(20)
	ask.add_child(ask_row)
	var face := CatFigure.new()
	face.setup_cat(str(info.get("id", "")), false)
	face.custom_minimum_size = Vector2(150, 250)
	ask_row.add_child(face)
	var ask_text := UI.label("%s: “%s”" % [str(info.get("name", "")), str(req.get("text", ""))], 44, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	ask_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask_text.custom_minimum_size = Vector2(600, 0)
	ask_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ask_row.add_child(ask_text)
	box.add_child(ask)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 16)
	scroll.add_child(list)

	# Loại đồ
	list.add_child(UI.label("Loại đồ", 50, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))
	var g_grid := _grid(3)
	var g_group := ButtonGroup.new()
	for g: Dictionary in Data.garments:
		var b := UI.choice_card(str(g.get("name", "")), UI.CREAM, 40)
		b.button_group = g_group
		b.pressed.connect(_pick.bind("garment", str(g.get("id", ""))))
		g_grid.add_child(b)
	list.add_child(g_grid)

	# Vải
	list.add_child(UI.label("Vải", 50, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))
	var f_grid := _grid(4)
	var f_group := ButtonGroup.new()
	for f: Dictionary in Data.fabrics:
		var fid := str(f.get("id", ""))
		var unlocked := GameState.fabric_unlocked(fid)
		var note := str(f.get("note", ""))
		var sub := "\n(khoá)" if not unlocked else ("\n(%s)" % note if note != "" else "")
		var b := UI.choice_card(str(f.get("name", "")) + sub, UI.CREAM, 40)
		b.button_group = f_group
		b.disabled = not unlocked
		b.pressed.connect(_pick.bind("fabric", fid))
		f_grid.add_child(b)
	list.add_child(f_grid)

	# Màu
	list.add_child(UI.label("Màu", 50, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))
	var c_grid := _grid(3)
	var c_group := ButtonGroup.new()
	for c: Dictionary in Data.colors:
		var col := Color(str(c.get("hex", "#ffffff")))
		var cid := str(c.get("id", ""))
		var label := str(c.get("name", ""))
		var open := GameState.color_unlocked(cid)
		if not open:
			label += "\n(Kệ chỉ %d/%d)" % [GameState.rare_spools(cid), GameState.rare_need()]
		var b := UI.choice_card(label, col if open else col.lerp(Color("#d9d2d6"), 0.6), 40)
		b.disabled = not open
		b.button_group = c_group
		b.pressed.connect(_pick.bind("color", str(c.get("id", ""))))
		c_grid.add_child(b)
	list.add_child(c_grid)

	# Họa tiết (mở ở Ghép mảnh vải). Không bắt buộc: mặc định Trơn; có họa tiết thì khách trả thêm.
	list.add_child(UI.label("Họa tiết", 50, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))
	var p_grid := _grid(4)
	var p_group := ButtonGroup.new()
	for p: Dictionary in Data.patterns:
		var pid := str(p.get("id", ""))
		var p_open := GameState.pattern_unlocked(pid)
		var p_label := str(p.get("name", ""))
		if not p_open:
			p_label += "\n(Ghép vải %d/%d)" % [GameState.scraps(pid), GameState.pattern_need(pid)]
		var pb := UI.choice_card(p_label, UI.CREAM, 36)
		pb.button_group = p_group
		pb.disabled = not p_open
		pb.button_pressed = pid == "tron"
		pb.pressed.connect(_pick.bind("pattern", pid))
		p_grid.add_child(pb)
	list.add_child(p_grid)

	_start = UI.button("Bắt đầu may", UI.GREEN, 58, 150)
	_start.disabled = true
	_start.pressed.connect(_on_start)
	box.add_child(_start)

	Tutorial.run(self, "order", {"ask": ask, "choices": scroll, "start": _start})


func _grid(columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	return g


func _pick(kind: String, id: String) -> void:
	match kind:
		"garment":
			_garment = id
		"fabric":
			_fabric = id
		"color":
			_color = id
		"pattern":
			_pattern = id
	_start.disabled = _garment == "" or _fabric == "" or _color == ""


func _on_start() -> void:
	GameState.set_choice(_garment, _fabric, _color, _pattern)
	SceneRouter.go("res://scenes/minigame_runner.tscn")


func go_back() -> void:
	SceneRouter.go("res://scenes/shop.tscn")
