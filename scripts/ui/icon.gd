class_name Icon
extends Control
## Biểu tượng vẽ bằng code: "star", "star_empty", "coin", "gear", "heart", "heart_empty",
## "list" (việc hôm nay), "spool" (cuộn chỉ, Góc trò chơi), "book" (sổ tay), "help" (dấu hỏi),
## "lock" (ổ khóa, trò chưa mở).

var kind: String = "star"


func _init(icon_kind: String = "star", px: int = 64) -> void:
	kind = icon_kind
	custom_minimum_size = Vector2(px, px)
	size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size / 2.0
	var r: float = minf(size.x, size.y) / 2.0
	match kind:
		"star":
			draw_colored_polygon(star_points(c, r, r * 0.45), UI.GOLD.darkened(0.25))
			draw_colored_polygon(star_points(c, r * 0.82, r * 0.37), Color("#ffd54a"))
			draw_colored_polygon(star_points(c + Vector2(-r * 0.08, -r * 0.1), r * 0.42, r * 0.19), Color("#fff1a8"))
			draw_circle(c + Vector2(-r * 0.2, -r * 0.28), r * 0.09, Color(1, 1, 1, 0.85))
		"star_empty":
			draw_colored_polygon(star_points(c, r, r * 0.45), Color(0.6, 0.5, 0.55, 0.5))
		"coin":
			draw_circle(c, r, UI.GOLD.darkened(0.25))
			draw_circle(c, r * 0.8, Color("#ffd54a"))
			draw_rect(Rect2(c - Vector2(r * 0.12, r * 0.4), Vector2(r * 0.24, r * 0.8)), UI.GOLD.darkened(0.2))
			draw_arc(c, r * 0.62, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.7), maxf(2.0, r * 0.1), true)
		"heart":
			draw_colored_polygon(heart_points(c, r), UI.ROSE.darkened(0.2))
			draw_colored_polygon(heart_points(c + Vector2(0, -r * 0.04), r * 0.8), UI.PINK)
			draw_circle(c + Vector2(-r * 0.32, -r * 0.3), r * 0.12, Color(1, 1, 1, 0.75))
		"heart_empty":
			draw_colored_polygon(heart_points(c, r), Color(0.6, 0.5, 0.55, 0.45))
		"list":
			var paper := Rect2(c - Vector2(r * 0.72, r * 0.9), Vector2(r * 1.44, r * 1.8))
			draw_rect(Rect2(paper.position + Vector2(r * 0.08, r * 0.1), paper.size), Color(0.35, 0.12, 0.2, 0.18))
			draw_rect(paper, Color("#fffaf2"))
			draw_rect(paper, UI.BLUE.darkened(0.2), false, maxf(2.0, r * 0.08))
			for i in 3:
				var y := paper.position.y + r * (0.45 + 0.5 * i)
				var bx := paper.position.x + r * 0.22
				draw_rect(Rect2(bx, y - r * 0.13, r * 0.26, r * 0.26), UI.GREEN if i < 2 else UI.GREY, false, maxf(2.0, r * 0.07))
				if i < 2:
					draw_polyline(PackedVector2Array([Vector2(bx + r * 0.04, y), Vector2(bx + r * 0.12, y + r * 0.1), Vector2(bx + r * 0.3, y - r * 0.18)]), UI.GREEN, maxf(2.0, r * 0.08))
				draw_line(Vector2(bx + r * 0.42, y), Vector2(paper.end.x - r * 0.2, y), UI.TEXT.lightened(0.3), maxf(2.0, r * 0.08))
		"spool":
			var w := r * 0.62
			draw_rect(Rect2(c - Vector2(w, r * 0.62), Vector2(w * 2.0, r * 1.24)), UI.ROSE)
			var y2 := c.y - r * 0.5
			while y2 < c.y + r * 0.6:
				draw_line(Vector2(c.x - w, y2), Vector2(c.x + w, y2 + r * 0.06), UI.ROSE.darkened(0.2), maxf(1.5, r * 0.05))
				y2 += r * 0.16
			draw_rect(Rect2(c.x - w * 0.6, c.y - r * 0.5, w * 0.35, r), Color(1, 1, 1, 0.28))
			for side in [-1.0, 1.0]:
				draw_rect(Rect2(c.x - r * 0.85, c.y + side * r * 0.62 - r * 0.14 + (r * 0.14 if side > 0 else 0.0), r * 1.7, r * 0.28), UI.BROWN)
		"book":
			var b := Rect2(c - Vector2(r * 0.8, r * 0.85), Vector2(r * 1.6, r * 1.7))
			draw_rect(Rect2(b.position + Vector2(r * 0.08, r * 0.1), b.size), Color(0.35, 0.12, 0.2, 0.18))
			draw_rect(b, UI.GOLD.darkened(0.1))
			draw_rect(Rect2(b.position, Vector2(r * 0.26, b.size.y)), UI.GOLD.darkened(0.35))
			draw_rect(Rect2(b.end.x - r * 0.18, b.position.y + r * 0.12, r * 0.12, b.size.y - r * 0.24), Color("#fffaf2"))
			draw_colored_polygon(heart_points(c + Vector2(r * 0.12, 0), r * 0.36), UI.CREAM)
		"help":
			draw_circle(c, r, UI.BLUE.darkened(0.15))
			draw_circle(c, r * 0.86, UI.BLUE)
			var font := ThemeDB.fallback_font
			var fs := int(r * 1.3)
			draw_string(font, Vector2(c.x - r, c.y + r * 0.45), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE)
		"lock":
			var grey := UI.GREY.darkened(0.35)
			draw_arc(c + Vector2(0, -r * 0.18), r * 0.42, PI, TAU, 16, grey, maxf(3.0, r * 0.18), true)
			var body := Rect2(c + Vector2(-r * 0.68, -r * 0.2), Vector2(r * 1.36, r * 1.08))
			draw_rect(body, grey)
			draw_rect(body.grow(-r * 0.12), UI.GREY.lightened(0.2))
			draw_circle(c + Vector2(0, r * 0.25), r * 0.15, grey)
			draw_rect(Rect2(c + Vector2(-r * 0.06, r * 0.25), Vector2(r * 0.12, r * 0.3)), grey)
		"gear":
			var col := UI.TEXT
			for i in 8:
				var a := TAU * i / 8.0
				var dir := Vector2.from_angle(a)
				var side := dir.orthogonal() * r * 0.16
				var p1 := c + dir * r * 0.55
				var p2 := c + dir * r
				draw_colored_polygon(PackedVector2Array([p1 - side, p2 - side, p2 + side, p1 + side]), col)
			draw_circle(c, r * 0.7, col)
			draw_circle(c, r * 0.3, UI.CREAM)


static func star_points(center: Vector2, r_out: float, r_in: float, points: int = 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := -PI / 2.0 + PI * i / points
		var r := r_out if i % 2 == 0 else r_in
		pts.append(center + Vector2.from_angle(a) * r)
	return pts


## Hình trái tim vừa trong hình tròn bán kính r quanh center.
static func heart_points(center: Vector2, r: float, steps: int = 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps:
		var t := TAU * i / steps
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(center + Vector2(x, -y - 2.5) * (r / 17.0))
	return pts
