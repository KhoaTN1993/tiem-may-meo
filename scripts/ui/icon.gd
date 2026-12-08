class_name Icon
extends Control
## Biểu tượng vẽ bằng code: "star", "star_empty", "coin", "gear".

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
		"star_empty":
			draw_colored_polygon(star_points(c, r, r * 0.45), Color(0.6, 0.5, 0.55, 0.5))
		"coin":
			draw_circle(c, r, UI.GOLD.darkened(0.25))
			draw_circle(c, r * 0.8, Color("#ffd54a"))
			draw_rect(Rect2(c - Vector2(r * 0.12, r * 0.4), Vector2(r * 0.24, r * 0.8)), UI.GOLD.darkened(0.2))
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
