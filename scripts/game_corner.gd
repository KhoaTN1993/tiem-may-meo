extends Control
## Góc trò chơi: chọn trò muốn chơi. Mọi trò dùng chung xu, việc hôm nay và sự kiện với tiệm.
## Thêm trò mới: thêm một mục vào GAMES (scene và mô tả), hoặc để "scene": "" cho trò sắp có.

const GAMES: Array[Dictionary] = [
	{"id": "shop", "name": "Tiệm may", "desc": "Nhận khách, đo, cắt, may và thử đồ", "scene": "res://scenes/shop.tscn", "color": UI.ROSE},
	{"id": "ke_chi", "name": "Kệ chỉ", "desc": "Xếp cuộn chỉ cùng màu lên từng trục", "scene": "res://ke_chi/menu.tscn", "color": UI.BLUE},
	{"id": "ui_do", "name": "Ủi đồ", "desc": "Kéo bàn ủi cho phẳng nếp trước khi nguội", "scene": "res://scenes/corner/ui_do.tscn", "color": UI.GREEN},
	{"id": "xau_kim", "name": "Xâu kim", "desc": "Chạm đúng lúc để xâu chỉ qua lỗ kim", "scene": "res://scenes/corner/xau_kim.tscn", "color": UI.PINK},
	{"id": "nho_so_do", "name": "Nhớ số đo", "desc": "Nhớ số khách đọc rồi chọn đúng thật nhanh", "scene": "res://scenes/corner/nho_so_do.tscn", "color": UI.GOLD},
	{"id": "thu_thach", "name": "Thử thách May và Cắt", "desc": "Cắt rồi may từng mảnh, càng lúc càng nhanh", "scene": "res://scenes/corner/thu_thach.tscn", "color": UI.ROSE},
	{"id": "ghep_vai", "name": "Ghép mảnh vải", "desc": "Ghép mảnh vải vụn kín tấm chăn trước khi hết giờ", "scene": "res://scenes/corner/ghep_vai.tscn", "color": UI.GREEN},
	{"id": "ghep_cuc", "name": "Ghép cúc áo", "desc": "Đổi chỗ cúc để có hàng 3 cúc cùng loại, gom đủ cúc cho khách", "scene": "res://scenes/corner/ghep_cuc.tscn", "color": UI.GOLD},
	{"id": "tim_do", "name": "Tìm đồ thất lạc", "desc": "Tìm các món đồ lẫn trên bàn may bừa bộn", "scene": "res://scenes/corner/tim_do.tscn", "color": UI.BLUE},
	{"id": "hat_cuom", "name": "Đính hạt cườm", "desc": "Nối hạt cùng màu bằng sợi chỉ, phủ kín miếng vải", "scene": "res://scenes/corner/hat_cuom.tscn", "color": UI.PINK},
	{"id": "goi_qua", "name": "Gói quà", "desc": "Xoay khúc ruy băng nối liền về chiếc nơ trên nắp hộp", "scene": "res://scenes/corner/goi_qua.tscn", "color": UI.GOLD},
	{"id": "sap_co", "name": "Trò mới", "desc": "Sắp có", "scene": "", "color": UI.GREY},
]

var buttons: Dictionary = {}   ## id -> Button, để kiểm tra
var descs: Dictionary = {}     ## id -> Label mô tả, để cập nhật lượt sau khi mua
var full_button: Button        ## nút mua gói Trọn bộ (chỉ hiện khi cửa hàng dùng được và chưa mua)
var next_label: Label          ## dòng "Trò tiếp theo ..."

## Trò không tính lượt mỗi ngày.
const NO_LIMIT := ["shop", "ke_chi", "sap_co"]


func _ready() -> void:
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 48, 24)
	box.add_child(Hud.new())
	box.add_child(UI.label("Góc trò chơi", 84, UI.ROSE))
	box.add_child(UI.label("Xu kiếm ở trò nào cũng dùng chung cho tiệm", 38, UI.TEXT))
	next_label = UI.label(_next_text(), 38, UI.ROSE)
	next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(next_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 24)
	scroll.add_child(list)
	for g: Dictionary in GAMES:
		list.add_child(_card(g))
	full_button = UI.button("", UI.ROSE, 44, 116)
	full_button.pressed.connect(func() -> void: Store.buy(Store.FULL_GAME))
	box.add_child(full_button)
	_refresh_full()
	Store.changed.connect(_on_store_changed)
	var row := UI.hbox(20)
	var back := UI.button("Quay lại", UI.GREY)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(go_back)
	row.add_child(back)
	var how := UI.button("Cách chơi", UI.BLUE)
	how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how.pressed.connect(func() -> void: HelpScreen.open("res://scenes/game_corner.tscn"))
	row.add_child(how)
	box.add_child(row)
	GameState.mark_games_seen()
	Tutorial.once.call_deferred(self, "corner", {"list": scroll})


## Dòng nhắc trò sắp mở: may thêm bao nhiêu khách nữa.
func _next_text() -> String:
	var nxt := GameState.next_game()
	if nxt.is_empty():
		return "Đã mở hết các trò. Chơi vui nhé!"
	var left := int(nxt.get("left", 1))
	return "Trò tiếp theo: %s. May xong thêm %d khách ở tiệm để mở." % [str(nxt.get("name", "")), left]


func _card(g: Dictionary) -> Control:
	var id := str(g["id"])
	if str(g["scene"]) != "" and not GameState.game_unlocked(id):
		return _locked_card(g)
	var open := str(g["scene"]) != ""
	var color: Color = g["color"]
	var card := UI.panel(UI.CREAM if open else Color("#f3eaee"), 40, 6, color)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(UI.label(str(g["name"]), 64, color.darkened(0.15) if open else UI.GREY.darkened(0.2)))
	var d := UI.label(_desc(g), 38, UI.TEXT)
	descs[str(g["id"])] = d
	v.add_child(d)
	var b := UI.button("Chơi" if open else "Sắp có", color, 48, 124)
	b.disabled = not open
	if open:
		var path := str(g["scene"])
		b.pressed.connect(func() -> void: SceneRouter.go(path))
	v.add_child(b)
	buttons[str(g["id"])] = b
	return card


## Trò chưa mở: hiện tên, mô tả và còn bao nhiêu khách nữa thì mở.
func _locked_card(g: Dictionary) -> Control:
	var id := str(g["id"])
	var card := UI.panel(Color("#f3eaee"), 40, 6, UI.GREY)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var head := UI.hbox(16)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(Icon.new("lock", 56))
	var name_label := UI.label(str(g["name"]), 56, UI.GREY.darkened(0.25))
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(name_label)
	v.add_child(head)
	var d := UI.label(str(g["desc"]), 38, UI.TEXT.lightened(0.25))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var at := GameState.game_unlock_at(id)
	var b := UI.button("Mở khi may xong %d khách (%d/%d)" % [at, mini(GameState.total_served, at), at], UI.GREY, 40, 116)
	b.disabled = true
	v.add_child(b)
	buttons[id] = b
	return card


## Gói Trọn bộ: chơi các trò nhỏ không giới hạn lượt, không quảng cáo chen giữa.
func _refresh_full() -> void:
	full_button.visible = Store.can_buy_full()
	var price := Store.price(Store.FULL_GAME)
	full_button.text = "Trọn bộ · %s: chơi không giới hạn" % price if price != "" else "Trọn bộ: đang tải giá..."
	full_button.disabled = price == ""


func _on_store_changed() -> void:
	if not is_inside_tree():
		return
	_refresh_full()
	for g: Dictionary in GAMES:
		if descs.has(str(g["id"])):
			(descs[str(g["id"])] as Label).text = _desc(g)


func _desc(g: Dictionary) -> String:
	var text := _desc_base(g)
	var id := str(g["id"])
	if not NO_LIMIT.has(id) and str(g["scene"]) != "":
		var left := GameState.plays_left(id)
		if left < GameState.UNLIMITED:
			text += "\nHôm nay còn %d lượt miễn phí" % left if left > 0 else "\nHết lượt hôm nay · xem quảng cáo để chơi thêm"
	return text


func _desc_base(g: Dictionary) -> String:
	match str(g["id"]):
		"shop":
			return "%s · Ngày %d" % [g["desc"], GameState.day]
		"ke_chi":
			var rare := GameState.rare_in_progress()
			if rare.is_empty():
				return "%s · Màn %d\nĐã mở đủ màu hiếm" % [g["desc"], SaveGame.level]
			return "%s · Màn %d\nCuộn chỉ %s: %d/%d (đủ thì mở màu mới ở tiệm)" % [g["desc"], SaveGame.level, rare["name"], int(rare["count"]), int(rare["need"])]
		"ui_do":
			return "%s\nKỷ lục %d bộ · Đồ phẳng phiu: %d (đơn sau khách trả thêm)" % [g["desc"], GameState.corner_best("ui_do"), GameState.flat_items()]
		"xau_kim":
			return "%s\nKỷ lục %d kim · Cuộn chỉ mới: %d (bước May dễ hơn)" % [g["desc"], GameState.corner_best("xau_kim"), GameState.spools()]
		"thu_thach":
			return "%s\nKỷ lục %d mảnh · Kéo vàng: %d · Kim vàng: %d" % [g["desc"], GameState.corner_best("thu_thach"), GameState.golds("scissors"), GameState.golds("needle")]
		"ghep_vai":
			var pat := GameState.pattern_in_progress()
			if pat.is_empty():
				return "%s\nKỷ lục %d tấm · Đã mở hết họa tiết" % [g["desc"], GameState.corner_best("ghep_vai")]
			return "%s\nKỷ lục %d tấm · Họa tiết %s: %d/%d mảnh" % [g["desc"], GameState.corner_best("ghep_vai"), pat["name"], int(pat["count"]), int(pat["need"])]
		"ghep_cuc":
			var line := "%s\nKỷ lục %d khách · Cúc đẹp đang có: %d" % [g["desc"], GameState.corner_best("ghep_cuc"), GameState.fancy_buttons()]
			if not GameState.decor_owned("lo_cuc"):
				line += " · Lọ cúc %d/%d" % [mini(GameState.buttons_total(), int(Data.decor_item("lo_cuc").get("need_buttons", 20))), int(Data.decor_item("lo_cuc").get("need_buttons", 20))]
			return line
		"tim_do":
			return "%s\nKỷ lục %d bàn · Phiếu làm lại: %d (bước may chưa đạt thì làm lại)" % [g["desc"], GameState.corner_best("tim_do"), GameState.retry_tickets()]
		"hat_cuom":
			var line2 := "%s\nKỷ lục %d miếng · Tặng vòng cườm cho khách quen" % [g["desc"], GameState.corner_best("hat_cuom")]
			if not GameState.decor_owned("rem_cuom"):
				var need := int(Data.decor_item("rem_cuom").get("need_bracelets", 12))
				line2 += " · Rèm cườm %d/%d" % [mini(GameState.bracelets_total(), need), need]
			return line2
		"goi_qua":
			var line3 := "%s\nKỷ lục %d hộp" % [g["desc"], GameState.corner_best("goi_qua")]
			if not GameState.decor_owned("chong_qua"):
				var need_g := int(Data.decor_item("chong_qua").get("need_gifts", 10))
				line3 += " · Chồng hộp quà %d/%d" % [mini(GameState.gifts_total(), need_g), need_g]
			return line3
		"nho_so_do":
			return "%s\nKỷ lục %d khách · Thêm điểm thân thiết với khách quen" % [g["desc"], GameState.corner_best("nho_so_do")]
	return str(g["desc"])


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
