class_name Confetti
extends Control
## Mưa giấy màu và cúc áo khi thắng màn. Tự xoá sau khoảng 2,5 giây.

var _bits: Array = []
var _t := 0.0


static func burst(parent: Control, count := 90) -> Confetti:
	var c := Confetti.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	var w := parent.size.x if parent.size.x > 0.0 else 1080.0
	for i in count:
		c._bits.append({
			"p": Vector2(randf() * w, -40.0 - randf() * 500.0),
			"v": Vector2(randf_range(-120, 120), randf_range(200, 520)),
			"rot": randf() * TAU, "spin": randf_range(-8, 8),
			"col": UiKit.THREAD[i % 8], "size": randf_range(14, 26), "button": i % 6 == 0,
		})
	return c


func _process(delta: float) -> void:
	_t += delta
	for b in _bits:
		b["v"].y += 300.0 * delta
		b["v"].x += sin(_t * 3.0 + b["rot"]) * 40.0 * delta
		b["p"] += b["v"] * delta
		b["rot"] += b["spin"] * delta
	modulate.a = clampf((2.5 - _t) / 0.6, 0.0, 1.0)
	queue_redraw()
	if _t > 2.5:
		queue_free()


func _draw() -> void:
	for b in _bits:
		var s: float = b["size"]
		if b["button"]:
			# cúc áo: tròn có bốn lỗ
			draw_circle(b["p"], s * 0.6, b["col"])
			for k in 4:
				draw_circle(b["p"] + Vector2(s * 0.18, 0).rotated(b["rot"] + k * PI / 2.0), s * 0.08, Color(0, 0, 0, 0.35))
		else:
			draw_set_transform(b["p"], b["rot"], Vector2.ONE)
			draw_rect(Rect2(-s * 0.5, -s * 0.25, s, s * 0.5), b["col"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
