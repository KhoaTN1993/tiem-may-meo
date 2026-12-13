class_name ShopArt
extends RefCounted
## Vẽ khung cảnh tiệm may bằng code (kiểu sticker: màu pastel, viền nâu đậm).
## Vẽ theo kích thước khung nên màn hình dài hay ngắn đều không bị méo.
## draw_room: tường, cờ dây, biển hiệu, đèn treo, kệ vải, cửa sổ nhìn sang phố, cửa ra vào, sàn gỗ, thảm.
## draw_counter: quầy gỗ, máy may, gối cắm kim, kéo, cuộn thước.
## decor: các id đồ trang trí đã mua (data/decor.json), vẽ thêm lên khung cảnh.

const LINE := Color("#7a4a35")
const WOOD := Color("#c98b5e")
const WOOD_DARK := Color("#8d5a3a")
const WALL := Color("#fde3ea")
const WALL_STRIPE := Color("#fad3df")
const PANEL := Color("#f6c2d1")


static func draw_room(ci: Control, s: Vector2, fy: float, font: Font, decor: Array = []) -> void:
	var wall_col := WALL
	var stripe_col := WALL_STRIPE
	var panel_col := PANEL
	if decor.has("wallpaper_mint"):
		wall_col = Color("#e3f4ec")
		stripe_col = Color("#d2ecdf")
		panel_col = Color("#b9dfcb")
	# Tường: sọc dọc + hoa nhỏ
	ci.draw_rect(Rect2(0, 0, s.x, fy), wall_col)
	var x := 0.0
	while x < s.x:
		ci.draw_rect(Rect2(x, 0, 60, fy), stripe_col)
		x += 120.0
	var row := 0
	var y := 70.0
	while y < fy - 200:
		var off := 60.0 if row % 2 == 0 else 0.0
		x = off + 30.0
		while x < s.x:
			_tiny_flower(ci, Vector2(x, y), 7.0, Color(1, 1, 1, 0.75))
			x += 120.0
		y += 110.0
		row += 1
	# Ốp tường dưới + nẹp gỗ
	ci.draw_rect(Rect2(0, fy - 170, s.x, 170), panel_col)
	x = 30.0
	while x < s.x:
		_round_rect(ci, Rect2(x, fy - 140, 160, 110), panel_col.lightened(0.15), 14, 3, panel_col.darkened(0.15))
		x += 200.0
	ci.draw_rect(Rect2(0, fy - 182, s.x, 16), WOOD)
	ci.draw_line(Vector2(0, fy - 182), Vector2(s.x, fy - 182), LINE, 3.0)
	ci.draw_line(Vector2(0, fy - 166), Vector2(s.x, fy - 166), LINE, 3.0)
	# Sàn gỗ: ván so le
	ci.draw_rect(Rect2(0, fy, s.x, s.y - fy), Color("#e9c39b"))
	y = fy
	row = 0
	while y < s.y:
		ci.draw_line(Vector2(0, y), Vector2(s.x, y), Color("#d0a173"), 3.0)
		var step := 260.0
		x = 80.0 + (row % 3) * 85.0
		while x < s.x:
			ci.draw_line(Vector2(x, y), Vector2(x, y + 56), Color("#d6ab7f"), 3.0)
			x += step
		y += 56.0
		row += 1
	ci.draw_rect(Rect2(0, fy, s.x, 8), Color(0.45, 0.25, 0.15, 0.18))
	# Thảm tròn chỗ khách đứng
	var rug_c := Vector2(s.x * 0.74, fy + 110)
	_ellipse(ci, rug_c, Vector2(250, 62), Color("#d9668a"))
	_ellipse(ci, rug_c, Vector2(222, 50), Color("#f3a6bf"))
	_ellipse(ci, rug_c, Vector2(150, 30), Color("#fbd3df"))
	# Cửa sổ nhìn sang phố (giữa)
	_window(ci, Rect2(s.x * 0.44, 200, s.x * 0.3, 300), font)
	# Cửa ra vào bên phải
	var door := Rect2(s.x - 250, fy - 520, 220, 520)
	_round_rect(ci, door.grow(10), WOOD_DARK, 8)
	ci.draw_rect(door, Color("#b9764d"))
	var glass := Rect2(door.position + Vector2(28, 28), Vector2(door.size.x - 56, 230))
	ci.draw_rect(glass, Color("#cfe8f3"))
	ci.draw_line(glass.position + Vector2(30, glass.size.y - 30), glass.position + Vector2(90, glass.size.y - 110), Color(1, 1, 1, 0.7), 6.0)
	ci.draw_rect(glass, LINE, false, 4.0)
	_round_rect(ci, Rect2(door.position + Vector2(28, 290), Vector2(door.size.x - 56, 190)), Color("#a8683f"), 10, 3, LINE)
	ci.draw_circle(Vector2(door.position.x + 40, door.position.y + 300), 12, UI.GOLD)
	# Bảng "Mở cửa" treo trên cửa kính
	var tag := Rect2(door.position.x + 55, door.position.y + 120, 110, 52)
	ci.draw_line(tag.position + Vector2(20, 0), Vector2(tag.get_center().x, tag.position.y - 30), LINE, 3.0)
	ci.draw_line(tag.position + Vector2(90, 0), Vector2(tag.get_center().x, tag.position.y - 30), LINE, 3.0)
	_round_rect(ci, tag, UI.CREAM, 10, 3, LINE)
	ci.draw_string(font, Vector2(tag.position.x, tag.position.y + 37), "Mở cửa", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 28, UI.GREEN.darkened(0.2))
	# Chuông cửa
	var bell := Vector2(door.position.x + door.size.x / 2.0, door.position.y - 26)
	ci.draw_colored_polygon(PackedVector2Array([bell + Vector2(-20, 14), bell + Vector2(-14, -10), bell + Vector2(0, -18), bell + Vector2(14, -10), bell + Vector2(20, 14)]), UI.GOLD)
	ci.draw_circle(bell + Vector2(0, 16), 5, UI.GOLD.darkened(0.3))
	# Kệ vải bên trái
	var rolls: Array[Color] = [Color("#1f2f5c"), Color("#d6333f"), Color("#f7f4ee"), Color("#f29bb8"), Color("#f2c14e"), Color("#2a2a2a")]
	for r in 2:
		var shelf_y := 230.0 + r * 170.0
		for i in 3:
			_fabric_roll(ci, Rect2(50 + i * 125, shelf_y - 112, 108, 112), rolls[r * 3 + i])
		_round_rect(ci, Rect2(26, shelf_y, 408, 20), WOOD, 6, 3, LINE)
		for bx: float in [60.0, 400.0]:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(bx, shelf_y + 20), Vector2(bx + 24, shelf_y + 20), Vector2(bx, shelf_y + 50)]), WOOD_DARK)
	# Cờ dây trang trí trên trần
	_bunting(ci, s.x, 6.0)
	# Biển hiệu
	var sign_rect := Rect2(s.x / 2.0 - 300, 28, 600, 120)
	var golden := decor.has("bien_vang")
	_round_rect(ci, sign_rect.grow(8), UI.GOLD.darkened(0.15), 36)
	_round_rect(ci, sign_rect, Color("#ffd75e") if golden else UI.CREAM, 30, 4, UI.GOLD)
	if golden:
		# Biển Vàng sau Đêm hội: viền lấp lánh
		for i in 9:
			var a := TAU * i / 9.0
			var p := sign_rect.get_center() + Vector2(cos(a) * 330, sin(a) * 85)
			ci.draw_circle(p, 5, Color(1, 1, 0.85, 0.9))
	for corner: Vector2 in [Vector2(26, 26), Vector2(574, 26), Vector2(26, 94), Vector2(574, 94)]:
		ci.draw_circle(sign_rect.position + corner, 7, UI.GOLD)
	ci.draw_string(font, Vector2(sign_rect.position.x, sign_rect.position.y + 80), "Nhà may NGỌC LINH", HORIZONTAL_ALIGNMENT_CENTER, sign_rect.size.x, 54, UI.ROSE.darkened(0.15) if golden else UI.ROSE)
	# Đèn treo
	for lx: float in [s.x * 0.86]:
		_pendant_lamp(ci, Vector2(lx, 0), 150.0)
	draw_decor(ci, s, fy, decor)
	_ambient_light(ci, s, fy)


## Đồ trang trí đã mua (id trong data/decor.json). Đồ đặt trên quầy vẽ ở draw_counter.
static func draw_decor(ci: Control, s: Vector2, fy: float, decor: Array) -> void:
	if decor.has("lights"):
		var pts := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			pts.append(Vector2(t * s.x, 170 + sin(t * PI * 3.0) * 18 + 20))
		ci.draw_polyline(pts, Color("#5b6b4a"), 3.0, true)
		var bulbs: Array[Color] = [Color("#ffd54a"), Color("#f48fb1"), Color("#81d4fa"), Color("#a5d6a7")]
		for i in range(1, 24, 2):
			var p := pts[i]
			ci.draw_circle(p + Vector2(0, 12), 16, Color(bulbs[i % 4], 0.25))
			ci.draw_circle(p + Vector2(0, 12), 8, bulbs[i % 4])
	if decor.has("rem_cuom"):
		_bead_curtain(ci, Rect2(s.x * 0.44, 200, s.x * 0.3, 300))
	if decor.has("lantern"):
		for lx: float in [s.x * 0.36, s.x * 0.62]:
			_lantern(ci, Vector2(lx, 0), 200.0)
	if decor.has("peach"):
		_flower_vase(ci, Vector2(s.x * 0.6, fy - 186), Color("#f48fb1"), 1.0)
	if decor.has("chong_qua"):
		_gift_stack(ci, Vector2(s.x * 0.6, fy + 40))
	if decor.has("kumquat"):
		_kumquat(ci, Vector2(s.x - 290, fy + 20))
	if decor.has("plant"):
		_plant(ci, Vector2(s.x * 0.47, fy + 30))
	if decor.has("couplets"):
		for cx: float in [s.x - 300, s.x - 20]:
			_round_rect(ci, Rect2(cx - 22, fy - 500, 44, 300), Color("#d6333f"), 6, 3, Color("#a12230"))
			for k in 4:
				ci.draw_circle(Vector2(cx, fy - 460 + k * 70), 12, UI.GOLD)


static func draw_counter(ci: Control, fy: float, height: float, decor: Array = []) -> void:
	var top := Rect2(20, fy - 250, 520, 40)
	# Mặt quầy kéo xuống tới đáy khung cảnh để che chân ông chủ đứng sau quầy.
	var front := Rect2(40, fy - 215, 480, height - fy + 215)
	ci.draw_rect(front, WOOD)
	for i in 2:
		_round_rect(ci, Rect2(70 + i * 220, fy - 180, 200, 150), WOOD.lightened(0.08), 14, 3, WOOD_DARK)
		ci.draw_line(Vector2(95 + i * 220, fy - 150), Vector2(140 + i * 220, fy - 150), Color(1, 1, 1, 0.25), 4.0)
	ci.draw_rect(front, WOOD_DARK, false, 5.0)
	_round_rect(ci, top, UI.CREAM, 10, 5, WOOD_DARK)
	ci.draw_line(top.position + Vector2(20, 12), top.position + Vector2(200, 12), Color(1, 1, 1, 0.9), 4.0)
	# Máy may kiểu cổ (thân đen viền vàng)
	var base := Vector2(330, fy - 250)
	var body := PackedVector2Array([
		base + Vector2(0, 0), base + Vector2(0, -26), base + Vector2(30, -26), base + Vector2(30, -96),
		base + Vector2(46, -112), base + Vector2(190, -112), base + Vector2(206, -96), base + Vector2(206, -40),
		base + Vector2(184, -40), base + Vector2(184, -86), base + Vector2(56, -86), base + Vector2(56, -26),
		base + Vector2(220, -26), base + Vector2(220, 0)])
	ci.draw_colored_polygon(body, Color("#2f2a33"))
	body.append(body[0])
	ci.draw_polyline(body, Color("#17141a"), 4.0, true)
	ci.draw_line(base + Vector2(60, -99), base + Vector2(170, -99), UI.GOLD, 4.0)
	ci.draw_circle(base + Vector2(206, -70), 18, Color("#9e9aa3"))
	ci.draw_circle(base + Vector2(206, -70), 8, Color("#5d5963"))
	ci.draw_line(base + Vector2(192, -40), base + Vector2(192, -26), Color("#c9c5cf"), 4.0)
	# Cuộn chỉ trên máy
	ci.draw_rect(Rect2(base + Vector2(110, -134), Vector2(18, 22)), Color("#e85d8a"))
	# Gối cắm kim hình quả cà chua
	var pin := Vector2(90, fy - 268)
	_ellipse(ci, pin, Vector2(34, 22), Color("#d6333f"))
	_ellipse(ci, pin + Vector2(-8, -6), Vector2(10, 5), Color(1, 1, 1, 0.4))
	ci.draw_colored_polygon(PackedVector2Array([pin + Vector2(-10, -20), pin + Vector2(0, -32), pin + Vector2(10, -20)]), Color("#4caf6a"))
	for v: Vector2 in [Vector2(-14, -18), Vector2(6, -22), Vector2(20, -14)]:
		ci.draw_line(pin + v, pin + v + Vector2(v.x * 0.3, -18), Color("#b0bec5"), 2.0)
		ci.draw_circle(pin + v + Vector2(v.x * 0.3, -18), 4, UI.GOLD)
	# Kéo
	var k := Vector2(170, fy - 258)
	ci.draw_line(k, k + Vector2(70, -10), Color("#9e9aa3"), 6.0, true)
	ci.draw_line(k + Vector2(4, -8), k + Vector2(70, -10), Color("#c9c5cf"), 6.0, true)
	ci.draw_arc(k + Vector2(-8, 0), 10, 0, TAU, 16, Color("#e85d8a"), 4.0, true)
	ci.draw_arc(k + Vector2(-6, -16), 10, 0, TAU, 16, Color("#e85d8a"), 4.0, true)
	if decor.has("lo_cuc"):
		_button_jar(ci, Vector2(285, fy - 250))
	if decor.has("kitten"):
		_kitten(ci, Vector2(470, fy - 250))


## Rèm hạt cườm (đồ trang trí "rem_cuom"): các chuỗi hạt nhiều màu buông hai bên cửa sổ r.
static func _bead_curtain(ci: Control, r: Rect2) -> void:
	var cols: Array[Color] = [Color("#e85d8a"), Color("#4f9ad6"), Color("#f2b632"), Color("#4caf6a"), Color("#8f5bd1"), Color("#3fbfb0")]
	ci.draw_line(Vector2(r.position.x - 40, r.position.y - 14), Vector2(r.end.x + 40, r.position.y - 14), Color("#8a5a33"), 8.0)
	for side in 2:
		for i in 5:
			var x := r.position.x - 30 + i * 16 if side == 0 else r.end.x - 34 + i * 16
			var hang := r.size.y * (0.55 + 0.09 * (i if side == 0 else 4 - i))
			ci.draw_line(Vector2(x, r.position.y - 14), Vector2(x, r.position.y + hang), Color(1, 1, 1, 0.6), 1.5)
			var n := int(hang / 20.0)
			for k in n:
				var p := Vector2(x, r.position.y + 4 + k * 20)
				var c := cols[(i + k + side * 2) % cols.size()]
				ci.draw_circle(p, 6.5, c)
				ci.draw_circle(p - Vector2(2, 2), 2.2, Color(1, 1, 1, 0.7))


## Chồng hộp quà thắt nơ (đồ trang trí "chong_qua"), đáy chồng đặt tại base.
static func _gift_stack(ci: Control, base: Vector2) -> void:
	# [rộng, cao, lệch ngang, màu giấy, màu ruy băng]
	var boxes := [[150, 80, 0, "#f6a5b8", "#d94f7c"], [116, 66, -8, "#a9cdee", "#e0a93b"], [84, 56, 10, "#f5d38a", "#d64545"]]
	var y := base.y
	for bx: Array in boxes:
		var bw := float(bx[0])
		var bh := float(bx[1])
		var r := Rect2(base.x - bw / 2.0 + float(bx[2]), y - bh, bw, bh)
		var paper := Color(str(bx[3]))
		var rib := Color(str(bx[4]))
		_round_rect(ci, r, paper, 6, 3, paper.darkened(0.3))
		ci.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 14), paper.darkened(0.08))
		ci.draw_rect(Rect2(r.get_center().x - 9, r.position.y, 18, r.size.y), rib)
		ci.draw_rect(Rect2(r.position.x, r.get_center().y - 7, r.size.x, 14), rib)
		y -= bh
	# Nơ trên hộp trên cùng
	var top := Vector2(base.x + 10, y)
	var rib_top := Color("#d64545")
	for sgn: float in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([top, top + Vector2(sgn * 30, -22), top + Vector2(sgn * 34, 4)]), rib_top)
	ci.draw_circle(top, 8, rib_top.darkened(0.2))


## Lọ thủy tinh đựng cúc (đồ trang trí "lo_cuc"), đáy lọ đặt tại base.
static func _button_jar(ci: Control, base: Vector2) -> void:
	var glass := Rect2(base + Vector2(-26, -66), Vector2(52, 66))
	var colors := [Color("#f27a9b"), Color("#6fc9b4"), Color("#f5c84b"), Color("#7d9be0"), Color("#b98be0"), Color("#f4a259")]
	var n := 0
	for row in 4:
		for col in 3:
			var p := base + Vector2(-15 + col * 15 + (row % 2) * 6, -9 - row * 13)
			if p.x > glass.end.x - 9:
				continue
			ci.draw_circle(p, 7.5, colors[n % colors.size()])
			ci.draw_circle(p + Vector2(-2, -1), 1.6, Color(0, 0, 0, 0.35))
			ci.draw_circle(p + Vector2(2, 1), 1.6, Color(0, 0, 0, 0.35))
			n += 1
	ci.draw_rect(glass, Color(0.85, 0.95, 1.0, 0.28))
	ci.draw_rect(glass, Color("#9fb7c4"), false, 3.0)
	ci.draw_line(glass.position + Vector2(9, 8), glass.position + Vector2(9, 52), Color(1, 1, 1, 0.7), 4.0)
	# Nắp gỗ và nơ
	_round_rect(ci, Rect2(base + Vector2(-30, -78), Vector2(60, 14)), WOOD.lightened(0.15), 5, 3, WOOD_DARK)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(0, -71), base + Vector2(-14, -80), base + Vector2(-14, -62)]), UI.ROSE)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(0, -71), base + Vector2(14, -80), base + Vector2(14, -62)]), UI.ROSE)


## Ánh nắng từ cửa sổ rọi xuống sàn, quầng đèn ấm, góc màn hình tối nhẹ cho có chiều sâu.
static func _ambient_light(ci: Control, s: Vector2, fy: float) -> void:
	var win := Rect2(s.x * 0.44, 200, s.x * 0.3, 300)
	var sun := Color(1.0, 0.96, 0.78, 0.16)
	var clear := Color(1.0, 0.96, 0.78, 0.0)
	ci.draw_polygon(PackedVector2Array([
		Vector2(win.position.x, win.end.y), Vector2(win.end.x, win.end.y),
		Vector2(win.end.x - 140, fy + 190), Vector2(win.position.x - 300, fy + 190),
	]), PackedColorArray([sun, sun, clear, clear]))
	# Vệt nắng trên sàn
	_ellipse(ci, Vector2(win.get_center().x - 200, fy + 120), Vector2(230, 44), Color(1.0, 0.97, 0.82, 0.18))
	# Quầng đèn treo
	var lamp := Vector2(s.x * 0.86, 176)
	for i in 4:
		ci.draw_circle(lamp, 120.0 + i * 70.0, Color(1.0, 0.9, 0.55, 0.05))
	# Tối nhẹ ở hai mép và mép trên
	var shade := Color(0.4, 0.15, 0.22, 0.14)
	var none := Color(0.4, 0.15, 0.22, 0.0)
	var w := 110.0
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, s.y), Vector2(0, s.y)]), PackedColorArray([shade, none, none, shade]))
	ci.draw_polygon(PackedVector2Array([Vector2(s.x - w, 0), Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(s.x - w, s.y)]), PackedColorArray([none, shade, shade, none]))
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, 70), Vector2(0, 70)]), PackedColorArray([shade, shade, none, none]))


# ---------- Hình nhỏ ----------

static func _round_rect(ci: Control, r: Rect2, color: Color, radius: int = 12, border: int = 0, border_color: Color = Color.TRANSPARENT) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.anti_aliasing = true
	sb.draw(ci.get_canvas_item(), r)


static func _ellipse(ci: Control, c: Vector2, r: Vector2, color: Color, n: int = 40) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / float(n)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	ci.draw_colored_polygon(pts, color)


static func _tiny_flower(ci: Control, c: Vector2, r: float, color: Color) -> void:
	for i in 4:
		ci.draw_circle(c + Vector2.from_angle(TAU * i / 4.0) * r, r * 0.7, color)
	ci.draw_circle(c, r * 0.5, Color("#f7b6c8"))


static func _fabric_roll(ci: Control, r: Rect2, c: Color) -> void:
	_round_rect(ci, r, c, 22, 3, c.darkened(0.4))
	# Nếp gấp sáng
	ci.draw_line(r.position + Vector2(18, 16), r.position + Vector2(18, r.size.y - 16), c.lightened(0.3), 6.0)
	# Đầu cuộn hình xoắn
	var e := r.position + Vector2(r.size.x - 26, r.size.y / 2.0)
	_ellipse(ci, e, Vector2(16, 30), c.lightened(0.18))
	ci.draw_arc(e, 9, 0, TAU, 16, c.darkened(0.3), 3.0, true)


static func _window(ci: Control, r: Rect2, font: Font) -> void:
	_round_rect(ci, r.grow(14), WOOD_DARK, 16)
	ci.draw_rect(r, Color("#bfe3f5"))
	# Mây
	for v: Vector3 in [Vector3(0.25, 0.18, 26), Vector3(0.35, 0.16, 32), Vector3(0.45, 0.19, 24)]:
		ci.draw_circle(r.position + Vector2(r.size.x * v.x, r.size.y * v.y), v.z, Color(1, 1, 1, 0.9))
	# Dãy nhà bên kia đường, có tiệm Mèo Nhanh
	var gy := r.position.y + r.size.y * 0.42
	var houses: Array[Color] = [Color("#f7d9a8"), Color("#cfd8dc"), Color("#f4b8c8")]
	var w := r.size.x / 3.0
	for i in 3:
		var hr := Rect2(r.position.x + i * w, gy + (i % 2) * 18, w, r.size.y - r.size.y * 0.42 - (i % 2) * 18)
		ci.draw_rect(hr, houses[i])
		ci.draw_rect(Rect2(hr.position + Vector2(w * 0.3, 26), Vector2(w * 0.4, 36)), Color("#8fb7cf"))
	var meo := Rect2(r.position.x + w + 8, gy + 18 + 70, w - 16, 30)
	ci.draw_rect(meo, Color("#78909c"))
	ci.draw_string(font, Vector2(meo.position.x, meo.position.y + 23), "MÈO NHANH", HORIZONTAL_ALIGNMENT_CENTER, meo.size.x, 20, Color.WHITE)
	# Khung chia ô + bậu cửa
	ci.draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), WOOD_DARK, 10.0)
	ci.draw_line(Vector2(r.position.x, r.position.y + r.size.y * 0.42), Vector2(r.end.x, r.position.y + r.size.y * 0.42), WOOD_DARK, 10.0)
	_round_rect(ci, Rect2(r.position.x - 26, r.end.y + 8, r.size.x + 52, 22), WOOD, 6, 3, LINE)
	# Rèm hai bên
	for side: float in [0.0, 1.0]:
		var cx := r.position.x - 20 + side * (r.size.x + 40)
		var dir := 1.0 if side == 0.0 else -1.0
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 26 * dir, r.position.y - 20), Vector2(cx + 46 * dir, r.position.y - 20),
			Vector2(cx + 20 * dir, r.position.y + r.size.y * 0.5), Vector2(cx + 40 * dir, r.end.y + 10),
			Vector2(cx - 26 * dir, r.end.y + 10)]), Color("#f48fb1"))
		ci.draw_circle(Vector2(cx + 14 * dir, r.position.y + r.size.y * 0.52), 9, UI.GOLD)
	ci.draw_line(Vector2(r.position.x - 60, r.position.y - 20), Vector2(r.end.x + 60, r.position.y - 20), WOOD_DARK, 8.0)


static func _bunting(ci: Control, width: float, top: float) -> void:
	var cols: Array[Color] = [Color("#f48fb1"), Color("#f2c14e"), Color("#fff8f0"), Color("#8ecae6")]
	var pts := PackedVector2Array()
	var n := int(width / 70.0) + 1
	for i in n + 1:
		var t := i / float(n)
		pts.append(Vector2(t * width, top + sin(t * PI) * 34))
	ci.draw_polyline(pts, LINE, 3.0, true)
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var tip := (a + b) / 2.0 + Vector2(0, 42)
		var tri := PackedVector2Array([a, b, tip])
		ci.draw_colored_polygon(tri, cols[i % cols.size()])
		tri.append(a)
		ci.draw_polyline(tri, LINE.lightened(0.2), 2.0, true)


static func _pendant_lamp(ci: Control, top: Vector2, length: float) -> void:
	var c := top + Vector2(0, length)
	ci.draw_line(top, c, LINE, 3.0)
	ci.draw_circle(c + Vector2(0, 30), 70, Color(1.0, 0.92, 0.6, 0.14))
	ci.draw_circle(c + Vector2(0, 26), 16, Color("#fff3b0"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-46, 26), c + Vector2(-24, -4), c + Vector2(24, -4), c + Vector2(46, 26)]), UI.GOLD)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-46, 26), c + Vector2(-24, -4), c + Vector2(24, -4), c + Vector2(46, 26), c + Vector2(-46, 26)]), LINE, 3.0, true)


static func _lantern(ci: Control, top: Vector2, length: float) -> void:
	var c := top + Vector2(0, length)
	ci.draw_line(top, c - Vector2(0, 46), LINE, 3.0)
	ci.draw_circle(c, 80, Color(1.0, 0.4, 0.3, 0.12))
	_ellipse(ci, c, Vector2(52, 46), Color("#d6333f"))
	for dx: float in [-26.0, 0.0, 26.0]:
		ci.draw_line(c + Vector2(dx, -44), c + Vector2(dx * 1.1, 44), Color("#a12230"), 2.5)
	ci.draw_rect(Rect2(c + Vector2(-22, -54), Vector2(44, 12)), UI.GOLD)
	ci.draw_rect(Rect2(c + Vector2(-22, 42), Vector2(44, 12)), UI.GOLD)
	for dx: float in [-12.0, 0.0, 12.0]:
		ci.draw_line(c + Vector2(dx, 54), c + Vector2(dx, 90), UI.GOLD, 3.0)


static func _flower_vase(ci: Control, base: Vector2, petal: Color, scale: float) -> void:
	var branch := Color("#6d4c41")
	var tips: Array[Vector2] = [Vector2(-90, -170), Vector2(-20, -220), Vector2(60, -190), Vector2(100, -130), Vector2(-60, -110)]
	for t: Vector2 in tips:
		var tip := base + t * scale
		ci.draw_line(base + Vector2(0, -40), tip, branch, 5.0, true)
		for k in 3:
			var p := (base + Vector2(0, -40)).lerp(tip, 0.45 + k * 0.27)
			for i in 5:
				ci.draw_circle(p + Vector2.from_angle(TAU * i / 5.0) * 7 * scale, 6 * scale, petal)
			ci.draw_circle(p, 3.5 * scale, Color("#ffd54a"))
	var vase := PackedVector2Array([base + Vector2(-30, 0), base + Vector2(-38, -40), base + Vector2(-18, -60), base + Vector2(18, -60), base + Vector2(38, -40), base + Vector2(30, 0)])
	ci.draw_colored_polygon(vase, Color("#5b84d6"))
	vase.append(vase[0])
	ci.draw_polyline(vase, LINE, 3.0, true)


static func _kumquat(ci: Control, base: Vector2) -> void:
	var pot := PackedVector2Array([base + Vector2(-60, 0), base + Vector2(-70, -80), base + Vector2(70, -80), base + Vector2(60, 0)])
	ci.draw_colored_polygon(pot, Color("#c0392b"))
	ci.draw_rect(Rect2(base + Vector2(-78, -96), Vector2(156, 20)), Color("#a12230"))
	ci.draw_line(base + Vector2(0, -96), base + Vector2(0, -200), Color("#6d4c41"), 8.0)
	_ellipse(ci, base + Vector2(0, -270), Vector2(110, 100), Color("#3f8f4a"))
	_ellipse(ci, base + Vector2(-30, -300), Vector2(60, 50), Color("#4caf6a"))
	for v: Vector2 in [Vector2(-60, -250), Vector2(-20, -320), Vector2(40, -290), Vector2(70, -230), Vector2(0, -230), Vector2(-75, -300), Vector2(30, -340), Vector2(85, -280)]:
		ci.draw_circle(base + v, 12, Color("#f39c12"))
		ci.draw_circle(base + v + Vector2(-3, -4), 4, Color(1, 1, 1, 0.5))
	ci.draw_rect(Rect2(base + Vector2(30, -230), Vector2(26, 46)), Color("#d6333f"))


static func _plant(ci: Control, base: Vector2) -> void:
	for a: float in [-0.9, -0.5, -0.15, 0.2, 0.55, 0.9]:
		var tip := base + Vector2(sin(a) * 120, -110 - cos(a) * 90)
		var mid := base.lerp(tip, 0.5) + Vector2(a * 30, -20)
		ci.draw_colored_polygon(PackedVector2Array([base + Vector2(0, -40), mid + Vector2(-18, 0), tip, mid + Vector2(18, 0)]), Color("#4caf6a"))
	var pot := PackedVector2Array([base + Vector2(-50, 0), base + Vector2(-58, -60), base + Vector2(58, -60), base + Vector2(50, 0)])
	ci.draw_colored_polygon(pot, Color("#e8a87c"))
	pot.append(pot[0])
	ci.draw_polyline(pot, LINE, 3.0, true)


static func _kitten(ci: Control, base: Vector2) -> void:
	# Mèo con cuộn tròn ngủ trên quầy
	var fur := Color("#cfd8dc")
	_ellipse(ci, base + Vector2(0, -26), Vector2(48, 28), fur.darkened(0.35))
	_ellipse(ci, base + Vector2(0, -26), Vector2(45, 25), fur)
	ci.draw_circle(base + Vector2(-34, -38), 22, fur)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-52, -48), base + Vector2(-50, -70), base + Vector2(-36, -56)]), fur)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-30, -58), base + Vector2(-22, -74), base + Vector2(-16, -54)]), fur)
	ci.draw_arc(base + Vector2(-42, -38), 5, 0.2, PI - 0.2, 8, Color("#3b2730"), 2.5, true)
	ci.draw_arc(base + Vector2(-28, -38), 5, 0.2, PI - 0.2, 8, Color("#3b2730"), 2.5, true)
	ci.draw_arc(base + Vector2(30, -20), 20, -PI * 0.2, PI * 0.9, 12, fur.darkened(0.15), 9.0, true)
