class_name Welcome
extends Control
## Giới thiệu ngắn lần đầu mở game (3 trang): tiệm là gì, cách chơi, trò nhỏ mở thế nào.
## Xem lại được ở Sổ tay › Giới thiệu nhanh. Chữ ở PAGES.

signal finished

## Tắt tự mở lần đầu (chỉ dùng khi kiểm tra).
static var enabled := true

const PAGES: Array[Dictionary] = [
	{
		"title": "Chào thợ phụ mới!",
		"who": "ong_chu",
		"text": "Đây là tiệm may của ông chủ mèo ở Phố Lụa. Dạo này tiệm vắng khách vì đầu phố mới mở tiệm đồ may sẵn.\n\nBạn vào làm thợ phụ, giúp ông chủ may đồ thật khéo để giành Biển Vàng đêm 30 Tết.",
	},
	{
		"title": "Cách chơi",
		"who": "bin",
		"garment": "vest",
		"text": "1. Khách vào nói muốn may gì. Bạn chọn đúng loại đồ, vải và màu.\n2. Đo người, cắt vải, rồi may: mỗi bước là một trò chạm hoặc kéo ngắn.\n3. Khách thử đồ, chấm sao và trả xu. Xu dùng để nâng cấp và trang trí tiệm.",
	},
	{
		"title": "Trò chơi nhỏ",
		"who": "mi",
		"garment": "dam_tiec",
		"text": "Nút Trò chơi ở màn đầu có %d trò nhỏ: xếp chỉ, ủi đồ, xâu kim, ghép cúc...\n\nTrò mở dần theo số khách bạn may xong: %d khách mở trò đầu tiên, sau đó mỗi khách mở thêm một trò. Vào Trò chơi để xem trò nào sắp mở.",
	},
]

var page := 0
var _title: Label
var _text: Label
var _cat: CatFigure
var _dots: HBoxContainer
var next_button: Button
var skip_button: Button


## Mở giới thiệu trên parent. on_done chạy khi người chơi xem xong hoặc bỏ qua.
static func open(parent: Node, on_done: Callable = Callable()) -> Welcome:
	var w := Welcome.new()
	parent.add_child(w)
	if on_done.is_valid():
		w.finished.connect(on_done)
	return w


func _enter_tree() -> void:
	SceneRouter.dialogs.append(self)


func _exit_tree() -> void:
	SceneRouter.dialogs.erase(self)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.1, 0.18, 0.6)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UI.panel(UI.CREAM, 48, 6, UI.PINK)
	p.custom_minimum_size = Vector2(940, 0)
	center.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	p.add_child(box)
	_title = UI.label("", 66, UI.ROSE)
	box.add_child(_title)
	_cat = CatFigure.new()
	_cat.custom_minimum_size = Vector2(0, 460)
	box.add_child(_cat)
	_text = UI.label("", 40, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(840, 0)
	box.add_child(_text)
	_dots = UI.hbox(18)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_dots)
	var row := UI.hbox(20)
	box.add_child(row)
	skip_button = UI.button("Bỏ qua", UI.GREY, 44, 120)
	skip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_button.pressed.connect(close)
	row.add_child(skip_button)
	next_button = UI.button("Tiếp", UI.ROSE, 48, 120)
	next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_button.size_flags_stretch_ratio = 1.6
	next_button.pressed.connect(next)
	row.add_child(next_button)
	_show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func page_count() -> int:
	return PAGES.size()


func page_text(i: int) -> String:
	var t := str(PAGES[i].get("text", ""))
	if t.contains("%d"):
		var first := 3
		var list: Array = Data.shop_info.get("game_unlock", [])
		if not list.is_empty():
			first = int((list[0] as Dictionary).get("at", 3))
		t = t % [list.size(), first]
	return t


func _show() -> void:
	var pg: Dictionary = PAGES[page]
	_title.text = str(pg.get("title", ""))
	_text.text = page_text(page)
	var who := str(pg.get("who", "ong_chu"))
	if who == "ong_chu":
		who = str(Data.owner_cat.get("id", "ong_chu"))
	_cat.setup_cat(who, false)
	var g := str(pg.get("garment", ""))
	if g == "":
		_cat.wear("", Color.WHITE)
		_cat.garment_shape = "apron"
		_cat.garment_color = UI.PINK
	else:
		_cat.wear(g, UI.BLUE if g == "vest" else UI.PINK)
	_cat.set_mood("happy")
	for d in _dots.get_children():
		d.queue_free()
	for i in PAGES.size():
		var dot := UI.panel(UI.ROSE if i == page else UI.PINK.lightened(0.45), 14)
		dot.custom_minimum_size = Vector2(28, 28)
		_dots.add_child(dot)
	var last := page == PAGES.size() - 1
	next_button.text = "Bắt đầu thôi!" if last else "Tiếp"
	skip_button.visible = not last
	_cat.queue_redraw()


func next() -> void:
	Audio.play("click")
	if page < PAGES.size() - 1:
		page += 1
		_show()
	else:
		close()


func close() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	GameState.guide_mark_seen("welcome")
	finished.emit()
	queue_free()
