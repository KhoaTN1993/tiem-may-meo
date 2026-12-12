class_name KcDialog
extends ColorRect
## Hộp thoại phủ tối, có tiêu đề, nội dung, phần tuỳ ý ở giữa và các nút.
## Dùng: var d := KcDialog.open(self, tiêu đề, nội dung, [[id, chữ, màu], ...]); var id = await d.chosen

signal chosen(id: String)

var buttons := {}   ## id -> Button, để kiểm tra bấm được
var box: VBoxContainer


static func open(parent: Node, title: String, body: String, options: Array, extra: Control = null, width := 860.0) -> KcDialog:
	var d := KcDialog.new()
	d.color = Color(0, 0, 0, 0.45)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(d)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM, 40))
	panel.custom_minimum_size = Vector2(width, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	d.add_child(panel)
	d.box = VBoxContainer.new()
	d.box.add_theme_constant_override("separation", 26)
	panel.add_child(d.box)
	d.box.add_child(UiKit.label(title, 60))
	if body != "":
		d.box.add_child(UiKit.label(body, 38, UiKit.WOOD_DARK))
	if extra:
		d.box.add_child(extra)
	for o in options:
		var b := UiKit.button(o[1], o[2], 42)
		b.custom_minimum_size = Vector2(0, 120)
		var id: String = o[0]
		b.pressed.connect(func(): d.choose(id))
		d.box.add_child(b)
		d.buttons[id] = b
	return d


func choose(id: String) -> void:
	chosen.emit(id)
	queue_free()
