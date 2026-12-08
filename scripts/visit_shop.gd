extends Control
## "Ghé tiệm thật": thông tin Nhà may Ngọc Linh, nút chỉ đường/Zalo/Facebook/gọi,
## và thẻ quà (mã giảm giá) khi đã đạt mốc. Mọi thông tin đọc từ data/shop_info.json.

var _gift_box: VBoxContainer


func _ready() -> void:
	var info: Dictionary = Data.shop_info
	UI.background(self, UI.BG)
	var box := UI.screen_box(self, 36, 20)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 22)
	scroll.add_child(list)

	# Ảnh tiệm
	var photo_path := str(info.get("photo", ""))
	if photo_path != "" and ResourceLoader.exists(photo_path):
		var tex := TextureRect.new()
		tex.texture = load(photo_path) as Texture2D
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.custom_minimum_size = Vector2(0, 560)
		list.add_child(tex)
	else:
		var ph := UI.panel(UI.BG_DEEP, 36)
		ph.custom_minimum_size = Vector2(0, 360)
		ph.add_child(UI.label("(Ảnh tiệm: thả file vào\nassets/ui/tiem_that.jpg)", 40, UI.GREY.darkened(0.3)))
		list.add_child(ph)

	list.add_child(UI.label(str(info.get("name", "")), 80, UI.ROSE))
	list.add_child(UI.label(str(info.get("slogan", "")), 42))

	var details := UI.panel(UI.CREAM, 36)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	details.add_child(dv)
	dv.add_child(UI.label("Địa chỉ: " + str(info.get("address", "")), 42, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	for h: String in info.get("hours", []):
		dv.add_child(UI.label(h, 42, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	dv.add_child(UI.label("Điện thoại: " + str(info.get("phone_display", info.get("phone", ""))), 42, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	dv.add_child(UI.label("Dịch vụ:", 44, UI.ROSE, HORIZONTAL_ALIGNMENT_LEFT))
	for s: String in info.get("services", []):
		dv.add_child(UI.label("• " + s, 40, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	list.add_child(details)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	_link_button(grid, "Chỉ đường", UI.GREEN, _maps_url())
	_link_button(grid, "Zalo", UI.BLUE, str(info.get("zalo_url", "")))
	_link_button(grid, "Facebook", Color("#3b5998"), str(info.get("facebook_url", "")))
	_link_button(grid, "Gọi điện", UI.ROSE, "tel:" + str(info.get("phone", "")))
	list.add_child(grid)

	list.add_child(UI.label("Quà của tiệm", 60, UI.ROSE))
	_gift_box = VBoxContainer.new()
	_gift_box.add_theme_constant_override("separation", 16)
	list.add_child(_gift_box)
	_build_gift()

	var back := UI.button("Quay lại", UI.GREY)
	back.pressed.connect(go_back)
	box.add_child(back)


func _maps_url() -> String:
	var info: Dictionary = Data.shop_info
	var url := str(info.get("maps_url", ""))
	if url != "":
		return url
	return "https://www.google.com/maps/search/?api=1&query=" + str(info.get("maps_query", info.get("address", ""))).uri_encode()


func _link_button(parent: Control, text: String, color: Color, url: String) -> void:
	var b := UI.button(text, color, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = url == "" or url == "tel:"
	b.pressed.connect(func() -> void: OS.shell_open(url))
	parent.add_child(b)


func _build_gift() -> void:
	var coupon: Dictionary = Data.shop_info.get("coupon", {})
	var need := int(coupon.get("unlock_three_star", 5))
	if GameState.coupon_unlocked:
		var card := UI.coupon_card()
		_gift_box.add_child(card)
		var shot := UI.button("Chụp thẻ quà", UI.BLUE)
		shot.pressed.connect(func() -> void: _share_card(card))
		_gift_box.add_child(shot)
	else:
		var have := mini(GameState.three_star_count, need)
		_gift_box.add_child(UI.label("Phục vụ %d khách đạt 3 sao trong game để nhận mã giảm giá dùng ở tiệm thật.\nĐã có: %d/%d" % [need, have, need], 42))


## Hiện riêng thẻ quà toàn màn hình rồi chụp, để ảnh gọn gàng.
func _share_card(card: Control) -> void:
	var overlay := Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.background(overlay, UI.BG)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var big := UI.coupon_card()
	big.custom_minimum_size = Vector2(900, 0)
	center.add_child(big)
	var msg: String = await UI.take_photo(self, [])
	overlay.queue_free()
	UI.toast(self, msg)
	card.modulate = Color.WHITE


func go_back() -> void:
	SceneRouter.go("res://scenes/main_menu.tscn")
