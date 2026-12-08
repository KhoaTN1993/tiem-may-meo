class_name Minigame
extends Control
## Khung chung cho mini-game. Kết thúc thì gọi finish(score) với điểm 0–100.
## Mở riêng scene mini-game và bấm F6 để chơi thử: tự hiện điểm và nút "Chơi lại".

signal finished(score: int)

var params: Dictionary = {}
var _done := false


func setup(p: Dictionary) -> void:
	params = p


func param(key: String, default_value: Variant) -> Variant:
	return params.get(key, default_value)


func is_standalone() -> bool:
	return get_tree().current_scene == self


func finish(score: int) -> void:
	if _done:
		return
	_done = true
	score = clampi(score, 0, 100)
	if is_standalone():
		Dialog.open(self, "Điểm: %d" % score, UI.score_word(score), [
			{"text": "Chơi lại", "action": get_tree().reload_current_scene},
		])
	else:
		finished.emit(score)


## Đọc vị trí chạm/nhấn chuột. Trả về true nếu là sự kiện chạm/kéo.
static func pointer_pressed(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	return mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed


static func pointer_released(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	return mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed
