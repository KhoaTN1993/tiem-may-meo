extends Control
## Màn đầu của trò Kệ chỉ (trước đây là game riêng Mèo Xếp Chỉ): mèo mặc bộ vừa may, nút chơi tiếp,
## tủ đồ, gói bỏ quảng cáo, nút về Góc trò chơi. Xu dùng chung với tiệm; quà ngày, lì xì và
## cài đặt âm thanh nằm ở phần tiệm nên không lặp lại ở đây.

const CatFace := preload("res://ke_chi/ui/cat_face.gd")
const CORNER := "res://scenes/game_corner.tscn"

var _title: Label
var _sub: Label
var _play: Button
var _coins: Label
var _symbols: Button
var _wardrobe: Button
var _shop: Button
var _back: Button
var _note: Label
var _tet_banner: Label
var _tet_progress: Label
var tet := false   ## đang dịp Tết (đọc lúc mở menu)
var _how: Label
var _cat: Control
var dialog: KcDialog   ## hộp thoại đang mở (để kiểm tra)


func _ready() -> void:
	Audio.suspend_music(true)
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	tet = Progress.in_tet(Progress.today())
	if tet:
		add_child(TetDeco.new())
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 80)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 80)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 28)
	margin.add_child(col)
	_back = UiKit.button("", UiKit.WOOD, 40)
	_back.custom_minimum_size = Vector2(0, 110)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back.pressed.connect(leave)
	col.add_child(_back)
	_title = UiKit.label("", 110, UiKit.ACCENT)
	col.add_child(_title)
	_sub = UiKit.label("", 40, UiKit.WOOD_DARK)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_sub)
	_tet_banner = UiKit.label("", 34, TetDeco.GOLD)
	_tet_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tet_banner.add_theme_stylebox_override("normal", UiKit.box(TetDeco.RED, 30))
	_tet_banner.visible = tet
	col.add_child(_tet_banner)
	_cat = CatFace.new()
	_cat.custom_minimum_size = Vector2(0, 480)
	_cat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dress_cat()
	col.add_child(_cat)
	_coins = UiKit.label("", 46, UiKit.WOOD_DARK)
	col.add_child(_coins)
	_tet_progress = UiKit.label("", 34, UiKit.WOOD_DARK)
	_tet_progress.visible = tet
	col.add_child(_tet_progress)
	_play = UiKit.button("", UiKit.ACCENT, 64)
	_play.custom_minimum_size = Vector2(0, 170)
	_play.pressed.connect(func(): SceneRouter.go("res://ke_chi/game.tscn"))
	col.add_child(_play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	_wardrobe = _small(row, open_wardrobe, UiKit.GOLD)
	_symbols = _small(row, func():
		SaveGame.data["symbols"] = not SaveGame.data.get("symbols", false)
		SaveGame.save_data()
		Sfx.play("pick")
		_refresh())
	_shop = UiKit.button("", UiKit.WOOD, 40)
	_shop.custom_minimum_size = Vector2(0, 100)
	_shop.pressed.connect(open_shop)
	_shop.visible = Store.can_buy_full()
	col.add_child(_shop)
	_how = UiKit.label("", 32, UiKit.WOOD_DARK)
	_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_how)
	Lang.changed.connect(_refresh)
	SaveGame.coins_changed.connect(func(_v): _refresh())
	Music.play("menu")
	_note = UiKit.label("", 38, Color.WHITE)
	_note.add_theme_stylebox_override("normal", UiKit.box(Color(0.2, 0.12, 0.08, 0.85), 30))
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.position.y -= 220
	_note.visible = false
	add_child(_note)
	Store.message.connect(note)
	Store.changed.connect(func():
		_shop.visible = Store.can_buy_full()
		_refresh())
	Portal.save_synced.connect(func():
		_dress_cat()
		_refresh())
	Ads.gameplay(false)
	_refresh()


## Về Góc trò chơi: tắt nhạc Kệ chỉ, bật lại nhạc tiệm.
func leave() -> void:
	Music.stop()
	Audio.suspend_music(false)
	SceneRouter.go(CORNER)


## Mèo trên menu mặc bộ đồ vừa may xong (dịp Tết thì mặc áo dài Tết nếu đã có).
func _dress_cat() -> void:
	var done := Progress.outfits_done(SaveGame.level)
	_cat.outfit = -1
	if tet and bool(SaveGame.data.get("tet_outfit", false)):
		_cat.outfit = Progress.TET_OUTFIT
	elif done > 0:
		_cat.outfit = Progress.outfit_of(done - 1, Lang.OUTFITS.size())
		_cat.cat = Progress.cat_of(done - 1, Lang.CATS.size())
	_cat.queue_redraw()


## Câu báo ngắn ở cuối màn hình (mua xong, lỗi mua...).
func note(text: String) -> void:
	if not is_instance_valid(_note):
		return
	_note.text = "  " + text + "  "
	_note.visible = true
	var t := get_tree().create_timer(2.5)
	t.timeout.connect(func(): if is_instance_valid(_note): _note.visible = false)


## Gói Trọn bộ (chỉ có trên Android cài plugin Google Play Billing).
func open_shop() -> void:
	Sfx.play("pick")
	var p := Store.price(Store.FULL_GAME)
	var opts := [
		["no_ads", Lang.t("no_ads_buy", [p]) if p != "" else Lang.t("store_loading"), UiKit.ACCENT],
		["close", Lang.t("close"), UiKit.WOOD],
	]
	dialog = KcDialog.open(self, Lang.t("shop"), Lang.t("shop_body"), opts)
	dialog.buttons["no_ads"].disabled = p == ""
	var c: String = await dialog.chosen
	dialog = null
	if c == "no_ads":
		Store.buy(Store.FULL_GAME)


## Nút Quay lại của Android (SceneRouter gọi): đang mở hộp thoại thì đóng, không thì về Góc trò chơi.
func go_back() -> void:
	if dialog != null and is_instance_valid(dialog):
		if dialog.buttons.has("close"):
			dialog.choose("close")
	else:
		leave()


func _small(row: Control, cb: Callable, color: Color = UiKit.WOOD) -> Button:
	var b := UiKit.button("", color, 34)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 110)
	b.pressed.connect(cb)
	row.add_child(b)
	return b


func open_wardrobe() -> void:
	Sfx.play("pick")
	dialog = KcDialog.open(self, Lang.t("wardrobe_title"), "", [["close", Lang.t("close"), UiKit.WOOD]], Wardrobe.build(SaveGame.level), 960.0)
	await dialog.chosen
	dialog = null


func _refresh() -> void:
	_back.text = Lang.t("corner")
	_title.text = Lang.t("title")
	_sub.text = Lang.t("subtitle")
	_coins.text = "● %d · %s" % [SaveGame.coins, Lang.t("shared_coins")]
	_play.text = Lang.t("play", [SaveGame.level])
	_symbols.text = Lang.t("symbols_on") if SaveGame.data.get("symbols", false) else Lang.t("symbols_off")
	_wardrobe.text = Lang.t("wardrobe")
	_shop.text = Lang.t("shop")
	_tet_banner.text = Lang.t("tet_banner")
	if tet:
		var have := bool(SaveGame.data.get("tet_outfit", false))
		_tet_progress.text = Lang.t("tet_got") if have else Lang.t("tet_progress", [mini(SaveGame.tet_levels(Progress.today()), Progress.TET_LEVELS), Progress.TET_LEVELS])
	_how.text = Lang.t("how_to")
