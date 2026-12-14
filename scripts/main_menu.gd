extends Control
## Màn đầu: một nút Chơi lớn, bên dưới một hàng biểu tượng mở dần theo tiến trình
## (data/shop_info.json, menu_unlock). Biểu tượng mới mở thì ông chủ chỉ vào một lần (Tutorial.once).

var _play: Button
## id -> Button của hàng biểu tượng (chỉ các mục đã mở), để kiểm tra và để chỉ dẫn.
var tiles: Dictionary = {}
var _daily_badge: Control


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 60, 28)
	box.add_child(UI.spacer())
	box.add_child(UI.label("Tiệm May Mèo", 110, UI.TEXT))
	box.add_child(UI.label("Ngọc Linh", 88, UI.ROSE))

	var cat_holder := HBoxContainer.new()
	cat_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	cat_holder.add_theme_constant_override("separation", 0)
	var boss := CatFigure.new()
	boss.setup_cat(str(Data.owner_cat.get("id", "ong_chu")), false)
	boss.wear("", Color.WHITE)
	boss.garment_shape = "apron"
	boss.garment_color = UI.PINK
	boss.custom_minimum_size = Vector2(340, 540)
	cat_holder.add_child(boss)
	# Mèo phụ việc Mun đứng cạnh ông chủ sau khi đã nhận vào tiệm.
	if Helper.unlocked() and Helper.introduced():
		cat_holder.add_child(_helper_figure())
	box.add_child(cat_holder)
	box.add_child(UI.spacer())

	var first := GameState.total_served == 0 and not GameState.tutorial_done
	_play = UI.button("Bắt đầu" if first else "Vào tiệm · Ngày %d" % GameState.day, UI.ROSE, 68, 190)
	_play.pressed.connect(func() -> void: SceneRouter.go("res://scenes/shop.tscn"))
	box.add_child(_play)

	var row := UI.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	if unlocked("daily"):
		var daily := _tile(row, "daily", "list", "Việc hôm nay", UI.BLUE)
		daily.pressed.connect(func() -> void: DailyPanel.open(self))
		_daily_badge = _badge(daily)
		Daily.updated.connect(_refresh_daily)
		Stamps.updated.connect(_refresh_daily)
		_refresh_daily()
	if unlocked("corner"):
		var corner := _tile(row, "corner", "spool", "Trò chơi", UI.GOLD)
		corner.pressed.connect(func() -> void: SceneRouter.go("res://scenes/game_corner.tscn"))
		_badge(corner).visible = GameState.games_unseen() > 0
	if unlocked("book"):
		var book := _tile(row, "book", "book", "Sổ tay", UI.PINK)
		book.pressed.connect(open_book)
	var settings := _tile(row, "settings", "gear", "Cài đặt", UI.GREY)
	settings.pressed.connect(func() -> void: UI.open_settings(self))

	var visit := UI.button("Ghé tiệm thật Ngọc Linh ›", UI.BG, 40, 96)
	visit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	visit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	visit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	visit.add_theme_stylebox_override("hover_pressed", StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		visit.add_theme_color_override(state, UI.GREEN.darkened(0.15))
	visit.pressed.connect(func() -> void: SceneRouter.go("res://scenes/visit_shop.tscn"))
	box.add_child(visit)
	var version := UI.label("Phiên bản %s" % str(ProjectSettings.get_setting("application/config/version", "")), 28, UI.GREY.darkened(0.2))
	box.add_child(version)
	if first and Welcome.enabled and GameState.guide_wants("welcome"):
		show_welcome.call_deferred()
	else:
		_guide_new_tiles.call_deferred()


## Lần đầu mở game: giới thiệu ngắn 3 trang, xem xong thì vào tiệm luôn.
func show_welcome() -> void:
	Welcome.open(self, func() -> void:
		if is_inside_tree():
			SceneRouter.go("res://scenes/shop.tscn"))


## Mục id đã mở chưa (theo số đơn đã may xong).
static func unlocked(id: String) -> bool:
	var need: Dictionary = Data.shop_info.get("menu_unlock", {})
	return GameState.total_served >= int(need.get(id, 0))


## Biểu tượng tròn có chữ ở dưới.
func _tile(row: HBoxContainer, id: String, icon: String, caption: String, color: Color) -> Button:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(col)
	var b := UI.button("", color, 40, 176)
	b.custom_minimum_size = Vector2(176, 176)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := (b.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
		s.set_corner_radius_all(88)
		b.add_theme_stylebox_override(state, s)
	var ic := Icon.new(icon, 104)
	ic.position = Vector2(36, 30)
	b.add_child(ic)
	var holder := CenterContainer.new()
	holder.add_child(b)
	col.add_child(holder)
	var l := UI.label(caption, 34, UI.TEXT)
	l.custom_minimum_size = Vector2(200, 0)
	col.add_child(l)
	tiles[id] = b
	return b


## Chấm đỏ góc trên (có quà chờ nhận).
func _badge(b: Button) -> Control:
	var dot := Control.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.size = Vector2(44, 44)
	dot.position = Vector2(132, 0)
	dot.draw.connect(func() -> void:
		dot.draw_circle(Vector2(22, 22), 22, Color.WHITE)
		dot.draw_circle(Vector2(22, 22), 17, UI.ROSE))
	b.add_child(dot)
	return dot


func _refresh_daily() -> void:
	if _daily_badge:
		_daily_badge.visible = Daily.ready_count() + Stamps.ready_count() > 0


## Sổ tay: cách chơi, truyện, khách quen, sổ sưu tập, album ảnh, thử đồ, giới thiệu (gom vào một chỗ cho màn đầu gọn).
func open_book() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	var items := [
		["Giới thiệu nhanh", "welcome", UI.ROSE],
		["Cách chơi", "help", UI.BLUE],
		["Sổ truyện", "res://scenes/story_book.tscn", UI.GOLD],
		["Khách quen", "res://scenes/regulars.tscn", UI.ROSE],
		["Sổ sưu tập", "res://scenes/collection.tscn", UI.GREEN],
		["Album ảnh", "res://scenes/album.tscn", UI.BLUE],
		["Thử đồ", "res://scenes/free_tryon.tscn", UI.PINK],
		["Giới thiệu", "res://scenes/about.tscn", UI.GREY],
	]
	for it: Array in items:
		var b := UI.button(str(it[0]), it[2], 48)
		var path := str(it[1])
		if path == "help":
			b.pressed.connect(func() -> void: HelpScreen.open("res://scenes/main_menu.tscn"))
		elif path == "welcome":
			b.pressed.connect(func() -> void: Welcome.open(self))
		else:
			b.pressed.connect(func() -> void: SceneRouter.go(path))
		box.add_child(b)
	Dialog.open(self, "Sổ tay", "", [{"text": "Đóng", "color": UI.GREY}], box)


## Biểu tượng vừa mở mà chưa xem chỉ dẫn: ông chủ chỉ vào từng cái một. Xong thì tới lượt Mun báo xu.
func _guide_new_tiles() -> void:
	if not GameState.tutorial_done and GameState.total_served == 0:
		return
	for id: String in ["daily", "book", "corner"]:
		if tiles.has(id) and GameState.guide_wants("menu_" + id):
			Tutorial.once(self, "menu_" + id, {id: tiles[id]}, _guide_new_tiles)
			return
	check_helper()


func _helper_figure() -> CatFigure:
	var mun := CatFigure.new()
	mun.setup_cat(Helper.cat_id(), false)
	mun.wear("", Color.WHITE)
	mun.garment_shape = "apron"
	mun.garment_color = UI.BLUE
	mun.custom_minimum_size = Vector2(230, 540)
	return mun


## Mèo phụ việc: lần đầu thì giới thiệu Mun, sau đó báo xu Mun để dành trong lúc vắng.
func check_helper() -> void:
	if not Helper.unlocked():
		return
	if not Helper.introduced():
		Helper.introduce()
		Audio.play("bell")
		Dialog.open(self, "Thợ phụ mới: bé Mun", "Ông chủ nhận bé Mun làm thợ phụ. Lúc bạn tắt game, Mun vẫn may và để dành xu, tối đa %d giờ.\nMun đang may được %d xu mỗi giờ. Nâng cấp tiệm và gặp thêm mèo hiếm thì Mun may nhanh hơn." % [int(Helper.max_hours()), Helper.rate()], [
			{"text": "Chào Mun!", "color": UI.ROSE, "action": func() -> void: SceneRouter.go("res://scenes/main_menu.tscn")},
		])
		return
	if not Helper.ready_to_collect():
		return
	var amount := Helper.pending()
	var mins := int(Helper.hours_away() * 60.0)
	var away := "%d giờ %d phút" % [mins / 60, mins % 60] if mins >= 60 else "%d phút" % mins
	var body := "Trong lúc bạn vắng (%s), Mun đã may và để dành %d xu." % [away, amount]
	if Helper.is_full():
		body += "\nHộp xu đã đầy (%d giờ), Mun nghỉ chờ bạn về." % int(Helper.max_hours())
	var buttons: Array = []
	if Ads.can_offer():
		buttons.append({"text": "Xem quảng cáo: nhận gấp đôi (%d xu)" % (amount * 2), "color": UI.GREEN, "action": _helper_double})
	buttons.append({"text": "Nhận %d xu" % amount, "color": UI.ROSE, "action": _helper_collect.bind(false)})
	Audio.play("coin")
	Dialog.open(self, "Mun may được %d xu" % amount, body, buttons)


func _helper_double() -> void:
	var ok: bool = await Ads.rewarded("helper_double")
	if not is_inside_tree():
		return
	if not ok:
		UI.toast(self, "Quảng cáo chưa xem xong")
	_helper_collect(ok)


func _helper_collect(double: bool) -> void:
	var got := Helper.collect(double)
	Audio.play("coin")
	UI.toast(self, "Nhận %d xu từ Mun!" % got)


func go_back() -> void:
	Dialog.open(self, "Thoát game?", "Tiến trình đã được lưu.", [
		{"text": "Thoát", "color": UI.ROSE, "action": get_tree().quit},
		{"text": "Chơi tiếp", "color": UI.GREY},
	])
