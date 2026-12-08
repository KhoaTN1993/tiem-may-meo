class_name Dialog
extends Control
## Hộp thoại phủ mờ màn hình. Nút Back của Android bấm nút CUỐI CÙNG
## (nên đặt nút "Thôi/Để sau" ở cuối).
##
## Ví dụ:
## Dialog.open(self, "Thoát game?", "", [
##     {"text": "Thoát", "action": get_tree().quit},
##     {"text": "Chơi tiếp", "color": UI.GREY},
## ])

var _buttons: Array[Button] = []
var _closed := false


static func open(parent: Node, title: String, body: String, buttons: Array = [], extra: Control = null) -> Dialog:
	var d := Dialog.new()
	parent.add_child(d)
	d._build(title, body, buttons, extra)
	return d


func _enter_tree() -> void:
	SceneRouter.dialogs.append(self)


func _exit_tree() -> void:
	SceneRouter.dialogs.erase(self)


func _build(title: String, body: String, buttons: Array, extra: Control) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.1, 0.18, 0.55)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UI.panel(UI.CREAM, 48)
	p.custom_minimum_size = Vector2(920, 0)
	center.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	p.add_child(box)
	if title != "":
		box.add_child(UI.label(title, 64, UI.ROSE))
	if body != "":
		box.add_child(UI.label(body, 46))
	if extra:
		box.add_child(extra)
	for spec: Dictionary in buttons:
		var b := UI.button(str(spec.get("text", "OK")), spec.get("color", UI.ROSE))
		var action: Callable = spec.get("action", Callable())
		b.pressed.connect(_on_button.bind(action))
		box.add_child(b)
		_buttons.append(b)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _on_button(action: Callable) -> void:
	close()
	if action.is_valid():
		action.call()


func close() -> void:
	if _closed:
		return
	_closed = true
	SceneRouter.dialogs.erase(self)
	queue_free()


## Nút Back: bấm nút cuối (thường là "Thôi"), không có nút thì đóng.
func press_back() -> void:
	if _buttons.is_empty():
		close()
	else:
		_buttons.back().pressed.emit()
