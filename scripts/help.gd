class_name HelpScreen
extends Control
## Màn Cách chơi: các mục ngắn từ data/help.json. Mở từ Sổ tay, Cài đặt, Góc trò chơi.
## Quay lại thì về màn đã mở nó (SceneRouter.help_return, mặc định màn đầu).

const COLORS := {"rose": UI.ROSE, "gold": UI.GOLD, "blue": UI.BLUE, "green": UI.GREEN, "pink": UI.PINK}

## Màn để quay về (đặt trước khi mở).
static var return_to := "res://scenes/main_menu.tscn"

var sections: Array = []


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 48, 24)
	box.add_child(UI.label("Cách chơi", 80, UI.ROSE))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 22)
	scroll.add_child(list)
	sections = (Data.help.get("sections", []) as Array)
	for sec: Dictionary in sections:
		list.add_child(_section(sec))
	var back := UI.button("Quay lại", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)


func _section(sec: Dictionary) -> Control:
	var color: Color = COLORS.get(str(sec.get("color", "rose")), UI.ROSE)
	var card := UI.panel(UI.CREAM, 36, 5, color)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(UI.label(str(sec.get("title", "")), 54, color.darkened(0.15), HORIZONTAL_ALIGNMENT_LEFT))
	for line: Variant in sec.get("lines", []):
		var l := UI.label("•  " + str(line), 38, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(l)
	return card


## Mở màn Cách chơi từ màn from (để Quay lại về đúng chỗ).
static func open(from: String) -> void:
	return_to = from
	SceneRouter.go("res://scenes/help.tscn")


func go_back() -> void:
	SceneRouter.go(return_to)
