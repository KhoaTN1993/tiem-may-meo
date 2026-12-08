class_name Hud
extends PanelContainer
## Thanh trên cùng: xu, sao, ngày và nút cài đặt.

var _coins: Label
var _stars: Label
var _day: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.style(Color(1, 1, 1, 0.75), 40))
	var row := UI.hbox(18)
	add_child(row)
	row.add_child(Icon.new("coin", 70))
	_coins = UI.label("0", 52, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_coins.autowrap_mode = TextServer.AUTOWRAP_OFF
	_coins.custom_minimum_size = Vector2(150, 0)
	row.add_child(_coins)
	row.add_child(Icon.new("star", 70))
	_stars = UI.label("0", 52, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_stars.autowrap_mode = TextServer.AUTOWRAP_OFF
	_stars.custom_minimum_size = Vector2(120, 0)
	row.add_child(_stars)
	_day = UI.label("", 44, UI.ROSE)
	_day.autowrap_mode = TextServer.AUTOWRAP_OFF
	_day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_day)
	var settings := UI.button("", UI.PINK, 40, 120)
	settings.custom_minimum_size = Vector2(120, 120)
	var gear := Icon.new("gear", 72)
	settings.add_child(gear)
	gear.position = Vector2(24, 24)
	settings.pressed.connect(func() -> void: UI.open_settings(get_tree().current_scene as Control))
	row.add_child(settings)
	GameState.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_coins.text = str(GameState.coins)
	_stars.text = str(GameState.stars)
	_day.text = "Ngày %d" % GameState.day
