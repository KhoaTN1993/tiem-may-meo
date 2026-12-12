extends Control
## Giới thiệu: phiên bản, ghi công (CREDITS), chính sách quyền riêng tư.


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 48, 24)
	box.add_child(UI.label("Giới thiệu", 72, UI.ROSE))
	var version := str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	box.add_child(UI.label("Tiệm May Mèo Ngọc Linh\nPhiên bản " + version, 48))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var credits := UI.label(_credits_text(), 38, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(credits)

	var privacy_url := str(Data.shop_info.get("privacy_url", ""))
	if privacy_url != "":
		var privacy := UI.button("Chính sách quyền riêng tư", UI.BLUE, 46)
		privacy.pressed.connect(func() -> void: OS.shell_open(privacy_url))
		box.add_child(privacy)
	var back := UI.button("Quay lại", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)


func _credits_text() -> String:
	var text := "Game của Nhà may Ngọc Linh. Tiến trình chỉ lưu trên máy. Bản Android có quảng cáo của Google AdMob (Google có thể dùng mã thiết bị để hiện quảng cáo), xem chính sách quyền riêng tư bên dưới."
	if FileAccess.file_exists("res://CREDITS.md"):
		text += "\n\n" + FileAccess.get_file_as_string("res://CREDITS.md")
	return text


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
