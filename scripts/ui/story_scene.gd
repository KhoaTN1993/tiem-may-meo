class_name StoryScene
extends Control
## Chiếu một đoạn truyện kiểu truyện tranh: mèo đang nói đứng to ở dưới, khung thoại có tên,
## chữ hiện dần. Chạm để qua câu (đang hiện dở thì hiện hết câu), nút "Bỏ qua" để xem nhanh.
## Nút Back của Android = qua câu tiếp.
##
## Ví dụ:
## StoryScene.play(self, Story.pop_pending("intro"), _on_story_done)
## scene là {title, lines}, mỗi câu {who, text, mood, reward}. Lời thoại ở data/story.json.

const DIM := Color(0.22, 0.08, 0.16, 0.62)
const TAP_DELAY := 0.25
## Số giây hiện mỗi chữ.
const CHAR_TIME := 0.022

var _title := ""
var _lines: Array = []
var _on_done: Callable
var _index := -1
var _time := 0.0
var _ready_at := 0.0
var _closed := false
var _typing: Tween
var _slide: Tween
var _speaker := "-"

var _ribbon: PanelContainer
var _skip: Button
var _portrait: CatFigure
var _panel: PanelContainer
var _name_pill: PanelContainer
var _name: Label
var _text: Label
var _hint: Label


## Chiếu đoạn truyện scene trên màn parent. scene rỗng thì gọi on_done ngay.
static func play(parent: Control, scene: Dictionary, on_done: Callable = Callable()) -> void:
	var lines: Array = scene.get("lines", [])
	if lines.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	var s := StoryScene.new()
	s._title = str(scene.get("title", ""))
	s._lines = lines
	s._on_done = on_done
	parent.add_child(s)
	s._build()


func _enter_tree() -> void:
	SceneRouter.dialogs.append(self)


func _exit_tree() -> void:
	SceneRouter.dialogs.erase(self)


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_portrait = CatFigure.new()
	_portrait.visible = false
	add_child(_portrait)

	_panel = UI.panel(UI.CREAM, 44, 6, UI.GOLD)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(col)
	_name_pill = PanelContainer.new()
	_name_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_name_pill)
	_name = UI.label("", 42, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name_pill.add_child(_name)
	_text = UI.label("", 48, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	# Xếp chữ theo cả câu ngay từ đầu để chữ hiện dần không bị nhảy dòng.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	col.add_child(_text)
	_hint = UI.label("Chạm để tiếp ›", 34, UI.ROSE, HORIZONTAL_ALIGNMENT_RIGHT)
	col.add_child(_hint)

	_ribbon = UI.panel(UI.ROSE, 36, 6, UI.GOLD)
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ribbon_text := UI.label(_title, 50, Color.WHITE)
	ribbon_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_ribbon.add_child(ribbon_text)
	_ribbon.visible = _title != ""
	add_child(_ribbon)

	_skip = UI.button("Bỏ qua ›", Color(1, 1, 1, 0.85), 40, 120)
	_skip.custom_minimum_size = Vector2(240, 120)
	_skip.pressed.connect(_finish)
	add_child(_skip)

	resized.connect(_layout)
	modulate.a = 0.0
	await get_tree().process_frame
	while size.x < 10.0 and is_inside_tree():
		await get_tree().process_frame
	_layout()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	if _ribbon.visible:
		_ribbon.pivot_offset = _ribbon.size / 2.0
		_ribbon.scale = Vector2(0.4, 0.4)
		create_tween().tween_property(_ribbon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_advance()


func _layout() -> void:
	if size.x < 10.0:
		return
	var w := size.x - 80.0
	# Chỗ cho 4 dòng chữ, để khung thoại không đổi cỡ giữa các câu.
	_text.custom_minimum_size = Vector2(w - 60.0, 240)
	_panel.custom_minimum_size = Vector2(w, 0)
	_panel.reset_size()
	_panel.position = Vector2(40, size.y - _panel.size.y - 50.0)
	_skip.position = Vector2(size.x - 240 - 32, 40)
	_ribbon.reset_size()
	_ribbon.position = Vector2((size.x - _ribbon.size.x) / 2.0, 190)
	var ph := minf(size.y * 0.5, 900.0)
	_portrait.size = Vector2(ph * 0.6, ph)
	if not (_slide and _slide.is_running()):
		_place_portrait(false)
	queue_redraw()


func _portrait_x(who: String) -> float:
	var left := who == str(Data.owner_cat.get("id", "ong_chu"))
	return 50.0 if left else size.x - _portrait.size.x - 50.0


func _place_portrait(animate: bool) -> void:
	var target := Vector2(_portrait_x(_speaker), _panel.position.y - _portrait.size.y + 70.0)
	if not animate:
		_portrait.position = target
		return
	var from_x := -_portrait.size.x if target.x < size.x / 2.0 else size.x
	_portrait.position = Vector2(from_x, target.y)
	if _slide:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_portrait, "position", target, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _advance() -> void:
	if _closed:
		return
	_index += 1
	if _index >= _lines.size():
		_finish()
		return
	var line: Dictionary = _lines[_index]
	var who := str(line.get("who", ""))
	var info: Dictionary = Data.cat(who) if who != "" else {}
	var mood := str(line.get("mood", ""))
	var is_reward := bool(line.get("reward", false))

	if info.is_empty():
		_portrait.visible = false
		_name_pill.visible = false
		_speaker = ""
	else:
		var changed := who != _speaker or not _portrait.visible
		_speaker = who
		_portrait.setup_cat(who, false)
		_portrait.set_mood(mood)
		if who == str(Data.owner_cat.get("id", "ong_chu")):
			_portrait.wear("", Color.WHITE)
			_portrait.garment_shape = "apron"
			_portrait.garment_color = UI.PINK
		else:
			_portrait.wear("", Color.WHITE)
		_portrait.visible = true
		if changed:
			_place_portrait(true)
		else:
			_portrait.bounce()
		var fur := Color(str(info.get("fur", "#f4a259")))
		_name_pill.add_theme_stylebox_override("panel", _pill_style(fur.darkened(0.25)))
		_name.text = str(info.get("name", who))
		_name_pill.visible = true

	_text.text = str(line.get("text", ""))
	_text.add_theme_color_override("font_color", UI.GOLD.darkened(0.25) if is_reward else UI.TEXT)
	if is_reward:
		Audio.play("coin")
	elif _index > 0:
		Audio.play("click")
	_text.visible_ratio = 0.0
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, maxf(0.15, _text.text.length() * CHAR_TIME))
	_ready_at = _time + TAP_DELAY
	_hint.text = "Chạm để tiếp ›" if _index < _lines.size() - 1 else "Chạm để đóng ›"
	# Câu dài hơn 4 dòng thì khung thoại cao lên: chờ Godot đo lại rồi xếp chỗ.
	await get_tree().process_frame
	if is_inside_tree():
		_layout()


func _pill_style(color: Color) -> StyleBoxFlat:
	var s := UI.style(color, 28)
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	s.content_margin_left = 28.0
	s.content_margin_right = 28.0
	return s


func _process(delta: float) -> void:
	_time += delta


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM)


func _gui_input(event: InputEvent) -> void:
	if Minigame.pointer_pressed(event):
		accept_event()
		_tap()


func _tap() -> void:
	if _time < _ready_at:
		return
	if _typing and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
		return
	_advance()


## Nút Back: như chạm.
func press_back() -> void:
	_tap()


func _finish() -> void:
	if _closed:
		return
	_closed = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneRouter.dialogs.erase(self)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)
	if _on_done.is_valid():
		_on_done.call()
