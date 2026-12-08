extends CanvasLayer
## Chuyển màn có hiệu ứng mờ dần, và xử lý nút Back của Android (Esc trên máy tính).

## Hộp thoại đang mở, mới nhất ở cuối. Dialog tự đăng ký/huỷ.
var dialogs: Array = []
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color(1.0, 0.93, 0.95, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func go(path: String) -> void:
	if _busy:
		return
	_busy = true
	Audio.loop_stop()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.2)
	await t.finished
	dialogs.clear()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.25)
	await t2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		back()


## Nút Back: hộp thoại đang mở thì đóng nó, không thì gọi go_back() của màn hiện tại.
func back() -> void:
	if _busy:
		return
	while not dialogs.is_empty():
		var d: Variant = dialogs.back()
		if is_instance_valid(d):
			d.press_back()
			return
		dialogs.pop_back()
	var scene := get_tree().current_scene
	if scene and scene.has_method("go_back"):
		scene.go_back()
