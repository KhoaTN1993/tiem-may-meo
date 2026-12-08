extends Control
## Menu chính.


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 60, 24)
	box.add_child(UI.spacer())
	box.add_child(UI.label("Tiệm May Mèo", 110, UI.TEXT))
	box.add_child(UI.label("Ngọc Linh", 88, UI.ROSE))

	var cat_holder := CenterContainer.new()
	var boss := CatFigure.new()
	boss.setup_cat(str(Data.owner_cat.get("id", "ong_chu")), false)
	boss.wear("", Color.WHITE)
	boss.garment_shape = "apron"
	boss.garment_color = UI.PINK
	boss.custom_minimum_size = Vector2(300, 480)
	cat_holder.add_child(boss)
	box.add_child(cat_holder)
	box.add_child(UI.spacer())

	var play := UI.button("Vào tiệm", UI.ROSE, 60, 150)
	play.pressed.connect(func() -> void: SceneRouter.go("res://scenes/shop.tscn"))
	box.add_child(play)
	var tryon := UI.button("Thử đồ tự do", UI.PINK)
	tryon.pressed.connect(func() -> void: SceneRouter.go("res://scenes/free_tryon.tscn"))
	box.add_child(tryon)
	var visit := UI.button("Ghé tiệm thật", UI.BLUE)
	visit.pressed.connect(func() -> void: SceneRouter.go("res://scenes/visit_shop.tscn"))
	box.add_child(visit)

	var row := UI.hbox(24)
	var settings := UI.button("Cài đặt", UI.GOLD, 46)
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(func() -> void: UI.open_settings(self))
	row.add_child(settings)
	var about := UI.button("Giới thiệu", UI.GREY, 46)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.pressed.connect(func() -> void: SceneRouter.go("res://scenes/about.tscn"))
	row.add_child(about)
	box.add_child(row)


func go_back() -> void:
	Dialog.open(self, "Thoát game?", "Tiến trình đã được lưu.", [
		{"text": "Thoát", "color": UI.ROSE, "action": get_tree().quit},
		{"text": "Chơi tiếp", "color": UI.GREY},
	])
