class_name Wardrobe
extends RefCounted
## Tủ đồ (3 cột): mỗi kiểu đồ một ô, có mèo mặc thử và số lần đã may. Kiểu chưa may thì mờ đi.

const CatFace := preload("res://ke_chi/ui/cat_face.gd")


static func build(level: int) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	var styles: int = Lang.OUTFITS.size()
	var done := Progress.outfits_done(level)
	var next_name := Lang.pick(Lang.OUTFITS[Progress.outfit_of(done, styles)])
	col.add_child(UiKit.label(Lang.t("wardrobe_count", [done, Progress.levels_to_next_outfit(level), next_name]), 34, UiKit.WOOD_DARK))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	col.add_child(grid)
	var counts := Progress.outfit_counts(level, styles)
	var day := Progress.today()
	if Progress.in_tet(day) or bool(SaveGame.data.get("tet_outfit", false)):
		grid.add_child(_tet_card(day))
	for i in styles:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.box(UiKit.BG, 26))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("outfit", i)
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		card.add_child(v)
		var cat := CatFace.new()
		cat.cat = Progress.cat_of(i, Lang.CATS.size())
		cat.outfit = i
		cat.locked = counts[i] == 0
		cat.custom_minimum_size = Vector2(0, 200)
		v.add_child(cat)
		v.add_child(UiKit.label(Lang.pick(Lang.OUTFITS[i]), 32))
		var n := UiKit.label(Lang.t("sewn_times", [counts[i]]) if counts[i] > 0 else Lang.t("not_yet"), 28, UiKit.WOOD_DARK)
		v.add_child(n)
	return col


## Ô áo dài Tết: trong dịp Tết hiện số màn đã thắng, đã nhận thì ghi đã nhận.
static func _tet_card(day: int) -> Control:
	var owned := bool(SaveGame.data.get("tet_outfit", false))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color("FBE3E1"), 26, TetDeco.RED, 4))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.set_meta("outfit", Progress.TET_OUTFIT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	card.add_child(v)
	var cat := CatFace.new()
	cat.cat = 3
	cat.outfit = Progress.TET_OUTFIT
	cat.locked = not owned
	cat.custom_minimum_size = Vector2(0, 200)
	v.add_child(cat)
	v.add_child(UiKit.label(Lang.pick(Lang.TET_OUTFIT_NAME), 32, TetDeco.RED))
	var txt := Lang.t("tet_owned") if owned else Lang.t("tet_progress", [SaveGame.tet_levels(day), Progress.TET_LEVELS])
	v.add_child(UiKit.label(txt, 28, UiKit.WOOD_DARK))
	return card
