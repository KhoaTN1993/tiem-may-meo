class_name UiKit
extends RefCounted
## Màu và nút dùng chung, vẽ bằng StyleBox nên không cần file hình.

const BG := Color("FDF2E6")
const INK := Color("4A3426")
const ACCENT := Color("E0677A")
const WOOD := Color("B9825A")
const WOOD_DARK := Color("8B5A3C")
const CREAM := Color("FFF9F2")
const GOLD := Color("F2B33D")

## 12 màu chỉ, chọn để dễ phân biệt cả với người khó nhìn màu (thêm hoa văn ở board).
const THREAD := [
	Color("E5484D"), Color("3E8EDE"), Color("F2C230"), Color("43A863"),
	Color("9B5DE5"), Color("F28C28"), Color("F15BB5"), Color("2EC4B6"),
	Color("8D6E63"), Color("1D3557"), Color("A7C957"), Color("BDBDBD"),
]


static func box(color: Color, radius: int = 28, border: Color = Color.TRANSPARENT, bw: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	sb.shadow_color = Color(0, 0, 0, 0.12)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func button(text: String, color: Color = ACCENT, font_size: int = 44) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", box(color.lerp(Color.GRAY, 0.6)))
	return b


static func label(text: String, font_size: int = 44, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
