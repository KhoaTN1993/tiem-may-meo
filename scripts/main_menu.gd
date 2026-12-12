extends Control
## Menu chính.

var _daily: Button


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
	var corner := UI.button("Góc trò chơi · Kệ chỉ", UI.GOLD, 50)
	corner.pressed.connect(func() -> void: SceneRouter.go("res://scenes/game_corner.tscn"))
	box.add_child(corner)
	_daily = UI.button("", UI.BLUE)
	_daily.pressed.connect(func() -> void: DailyPanel.open(self))
	box.add_child(_daily)
	Daily.updated.connect(_refresh_daily)
	_refresh_daily()
	var row2 := UI.hbox(16)
	var book := UI.button("Sổ truyện", UI.GOLD, 46)
	book.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book.pressed.connect(func() -> void: SceneRouter.go("res://scenes/story_book.tscn"))
	row2.add_child(book)
	var regulars := UI.button("Khách quen", UI.ROSE, 46)
	regulars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	regulars.pressed.connect(func() -> void: SceneRouter.go("res://scenes/regulars.tscn"))
	row2.add_child(regulars)
	var tryon := UI.button("Thử đồ", UI.PINK, 46)
	tryon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tryon.pressed.connect(func() -> void: SceneRouter.go("res://scenes/free_tryon.tscn"))
	row2.add_child(tryon)
	box.add_child(row2)
	var visit := UI.button("Ghé tiệm thật", UI.GREEN)
	visit.pressed.connect(func() -> void: SceneRouter.go("res://scenes/visit_shop.tscn"))
	box.add_child(visit)

	var row := UI.hbox(24)
	var settings := UI.button("Cài đặt", UI.GREY, 46)
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(func() -> void: UI.open_settings(self))
	row.add_child(settings)
	var about := UI.button("Giới thiệu", UI.GREY, 46)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.pressed.connect(func() -> void: SceneRouter.go("res://scenes/about.tscn"))
	row.add_child(about)
	box.add_child(row)


func _refresh_daily() -> void:
	var waiting := Daily.ready_count()
	var done := Daily.claimed_count()
	var total := Daily.tasks().size()
	if waiting > 0:
		_daily.text = "Việc hôm nay · %d phần quà chờ nhận" % waiting
	else:
		_daily.text = "Việc hôm nay · %d/%d" % [done, total]


func go_back() -> void:
	Dialog.open(self, "Thoát game?", "Tiến trình đã được lưu.", [
		{"text": "Thoát", "color": UI.ROSE, "action": get_tree().quit},
		{"text": "Chơi tiếp", "color": UI.GREY},
	])
