class_name Tutorial
extends Control
## Hướng dẫn lượt đầu: màn hình tối đi, chừa sáng chỗ cần chú ý (có vòng vàng nhấp nháy),
## ông chủ nói từng câu trong khung thoại. Chạm bất kỳ đâu (hoặc nút Back) để qua câu tiếp.
## Lời thoại ở data/tutorial.json.
##
## Ví dụ:
## Tutorial.run(self, "shop", {"take": _take}, _on_tutorial_done)
## Bước đã xem rồi (hoặc đã xem hết hướng dẫn) thì gọi on_done ngay, không hiện gì.

const DIM := Color(0.25, 0.1, 0.18, 0.6)
## Chờ một chút trước khi nhận chạm, để không lỡ tay bỏ qua câu vừa hiện.
const TAP_DELAY := 0.35

var _lines: Array = []
var _targets: Dictionary = {}
var _on_done: Callable
var _index := -1
var _hole := Rect2()
var _time := 0.0
var _ready_at := 0.0
var _closed := false
var _panel: PanelContainer
var _text: Label


## Hiện bước hướng dẫn step_id (tên bước trong data/tutorial.json) trên màn parent.
## targets: tên target -> Control để chỉ vào.
static func run(parent: Control, step_id: String, targets: Dictionary = {}, on_done: Callable = Callable()) -> void:
	var lines: Array = Data.tutorial.get(step_id, [])
	if lines.is_empty() or not GameState.tutorial_wants(step_id):
		if on_done.is_valid():
			on_done.call()
		return
	GameState.tutorial_mark_seen(step_id)
	_show(parent, lines, targets, on_done)


## Lời chỉ dẫn một lần, không phụ thuộc hướng dẫn lượt đầu: khi mở tính năng mới, lần đầu vào một trò...
## Đã xem rồi thì gọi on_done ngay. Trả true nếu có hiện.
static func once(parent: Control, step_id: String, targets: Dictionary = {}, on_done: Callable = Callable()) -> bool:
	var lines: Array = Data.tutorial.get(step_id, [])
	if lines.is_empty() or not GameState.guide_wants(step_id):
		if on_done.is_valid():
			on_done.call()
		return false
	GameState.guide_mark_seen(step_id)
	_show(parent, lines, targets, on_done)
	return true


## Hiện lời của một bước bất kỳ, kể cả đã xem (nút "Cách chơi" trong từng trò).
static func replay(parent: Control, step_id: String, targets: Dictionary = {}, on_done: Callable = Callable()) -> void:
	var lines: Array = Data.tutorial.get(step_id, [])
	if lines.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	_show(parent, lines, targets, on_done)


static func _show(parent: Control, lines: Array, targets: Dictionary, on_done: Callable) -> void:
	var t := Tutorial.new()
	t._lines = lines
	t._targets = targets
	t._on_done = on_done
	parent.add_child(t)
	t._build()


func _enter_tree() -> void:
	SceneRouter.dialogs.append(self)


func _exit_tree() -> void:
	SceneRouter.dialogs.erase(self)


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_panel = UI.panel(UI.CREAM, 40, 6, UI.GOLD)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var row := UI.hbox(24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	var boss := CatFigure.new()
	boss.setup_cat(str(Data.owner_cat.get("id", "ong_chu")), false)
	boss.garment_shape = "apron"
	boss.garment_color = UI.PINK
	boss.custom_minimum_size = Vector2(170, 270)
	boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(boss)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_text = UI.label("", 46, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	col.add_child(_text)
	col.add_child(UI.label("Chạm để tiếp ›", 34, UI.ROSE, HORIZONTAL_ALIGNMENT_RIGHT))

	modulate.a = 0.0
	resized.connect(_layout)
	# Chờ màn hình có kích thước thật và các nút xếp chỗ xong rồi mới đo vị trí để chỉ vào.
	await get_tree().process_frame
	while size.x < 10.0 and is_inside_tree():
		await get_tree().process_frame
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	_advance()


func _advance() -> void:
	if _closed:
		return
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	var line: Dictionary = _lines[_index]
	_text.text = str(line.get("text", ""))
	_ready_at = _time + TAP_DELAY
	if _index > 0:
		Audio.play("click")
	_layout()


func _layout() -> void:
	if _index < 0 or _index >= _lines.size() or size.x < 10.0:
		return
	var line: Dictionary = _lines[_index]
	_hole = Rect2()
	var target: Variant = _targets.get(str(line.get("target", "")))
	if target is Control and is_instance_valid(target) and (target as Control).is_visible_in_tree():
		var r := (target as Control).get_global_rect()
		_hole = Rect2(r.position - get_global_rect().position, r.size).grow(16)
		# Giữ vòng sáng nằm gọn trong màn hình (chừa chỗ cho vòng nhấp nháy).
		_hole = _hole.intersection(Rect2(Vector2.ZERO, size).grow(-14))

	# Khung thoại: chỗ cần chỉ nằm ở nửa dưới thì đặt khung lên trên, và ngược lại.
	var width := size.x - 80.0
	_text.custom_minimum_size = Vector2(width - 170.0 - 24.0 - 80.0, 0)
	_panel.custom_minimum_size = Vector2(width, 0)
	# Godot tính lại chiều cao khung sau khi đổi chữ ở khung hình kế tiếp: chờ rồi mới đặt chỗ.
	_panel.modulate.a = 0.0
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_panel.reset_size()
	_panel.modulate.a = 1.0
	var h := _panel.size.y
	var put_top := bool(line.get("top", false)) or (_hole.has_area() and _hole.get_center().y > size.y * 0.5)
	var y := 80.0 if put_top else size.y - h - 80.0
	if _hole.has_area():
		# Không để khung thoại che chỗ đang chỉ.
		if put_top:
			y = minf(y, maxf(20.0, _hole.position.y - h - 30.0))
		else:
			y = maxf(y, minf(size.y - h - 20.0, _hole.end.y + 30.0))
	_panel.position = Vector2(40, y)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _hole.has_area():
		queue_redraw()


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size)
	if not _hole.has_area():
		draw_rect(full, DIM)
		return
	var h := _hole.intersection(full)
	# Tối 4 phía quanh chỗ cần chỉ, chừa chỗ đó sáng.
	draw_rect(Rect2(0, 0, size.x, h.position.y), DIM)
	draw_rect(Rect2(0, h.end.y, size.x, size.y - h.end.y), DIM)
	draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), DIM)
	draw_rect(Rect2(h.end.x, h.position.y, size.x - h.end.x, h.size.y), DIM)
	# Vòng vàng nhấp nháy.
	var pulse := 6.0 + 6.0 * sin(_time * 5.0)
	var ring := UI.style(Color.TRANSPARENT, 36, 10, UI.GOLD)
	ring.draw(get_canvas_item(), _hole.grow(pulse))


func _gui_input(event: InputEvent) -> void:
	if Minigame.pointer_pressed(event):
		accept_event()
		if _time >= _ready_at:
			_advance()


## Nút Back: qua câu tiếp.
func press_back() -> void:
	_advance()


func _close() -> void:
	if _closed:
		return
	_closed = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneRouter.dialogs.erase(self)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.15)
	t.tween_callback(queue_free)
	if _on_done.is_valid():
		_on_done.call()
