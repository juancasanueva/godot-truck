class_name Ink
extends RefCounted
## Colours and type for everything drawn on the screen: yellow hiking signs, black letters, cream paper.

const YELLOW := Color(0.965, 0.745, 0.075)
const BLACK := Color(0.085, 0.080, 0.070)
const CREAM := Color(0.955, 0.930, 0.865)
const RED := Color(0.760, 0.165, 0.110)
const MEDALS := [Color(0.0, 0.0, 0.0, 0.0), Color(0.72, 0.44, 0.24), Color(0.74, 0.76, 0.78), Color(0.93, 0.72, 0.20)]
const MEDAL_NAMES := ["", "Bronze", "Silver", "Gold"]

static var bold: Font = load("res://view/fonts/BarlowCondensed-Bold.ttf")
static var semi: Font = load("res://view/fonts/BarlowCondensed-SemiBold.ttf")
static var medium: Font = load("res://view/fonts/BarlowCondensed-Medium.ttf")


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


## Text with a soft shadow, for reading over a landscape. Returns its width.
static func write(on: CanvasItem, font: Font, at: Vector2, text: String, size: int, color: Color, shadow := 0.0) -> float:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if shadow > 0.0:
		for ring: Array in [[14, 0.05], [10, 0.08], [6, 0.12], [3, 0.16]]:
			on.draw_string_outline(font, at + Vector2(0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ring[0], Color(0.03, 0.03, 0.02, shadow * ring[1]))
	on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return wide


## A sheet of cream paper with its shadow, from the origin of `on`.
static func paper(on: CanvasItem, size: Vector2) -> void:
	for i in 6:
		on.draw_rect(Rect2(Vector2(-i * 2.0, 4.0 + i), size + Vector2(i * 4.0, i * 3.0)), Color(0, 0, 0, 0.055))
	var top := CREAM.lightened(0.25)
	on.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([top, CREAM, CREAM.darkened(0.05), CREAM]))


## A dark plate under words that have to be read at a glance.
static func plate(on: CanvasItem, box: Rect2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.06, 0.05, 0.62)
	s.set_corner_radius_all(12)
	on.draw_style_box(s, box)


## A key cap with its letter, standing on the line of a text. Returns its width.
static func key(on: CanvasItem, at: Vector2, text: String, seen: float) -> float:
	var w := key_width(text)
	on.draw_style_box(_cap(seen), Rect2(at.x, at.y - 26, w, 36))
	_glyph(on, text, at, w, seen)
	return w


static func key_width(text: String) -> float:
	return maxf(36.0, bold.get_string_size(text.replace("→", "").replace("←", "").replace("↑ ↓", "MMi").replace("↑", "").replace("↓", "").replace("↶", "").replace("↷", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 20.0)


## Arrows are drawn, because the typeface has none.
static func _glyph(on: CanvasItem, text: String, at: Vector2, w: float, seen: float) -> void:
	var ink := Color(BLACK, seen)
	var c := at + Vector2(w * 0.5, -8)
	match text:
		"→": _arrow(on, c, 0.0, ink)
		"←": _arrow(on, c, PI, ink)
		"↑": _arrow(on, c, -PI / 2.0, ink)
		"↓": _arrow(on, c, PI / 2.0, ink)
		"↶": _turn(on, c, -1.0, ink)
		"↷": _turn(on, c, 1.0, ink)
		"↑ ↓":
			_arrow(on, c - Vector2(11, 0), -PI / 2.0, ink)
			_arrow(on, c + Vector2(11, 0), PI / 2.0, ink)
		_:
			var wide := bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
			write(on, bold, Vector2(at.x + (w - wide) * 0.5, at.y), text, 23, ink)


static func _arrow(on: CanvasItem, c: Vector2, turn: float, ink: Color) -> void:
	var a := Vector2.from_angle(turn)
	var b := a.orthogonal()
	on.draw_line(c - a * 8.0, c + a * 7.0, ink, 2.6, true)
	on.draw_polyline(PackedVector2Array([c + a * 1.5 + b * 6.0, c + a * 8.0, c + a * 1.5 - b * 6.0]), ink, 2.6, true)


## An arrow that bends over to the left or to the right.
static func _turn(on: CanvasItem, c: Vector2, way: float, ink: Color) -> void:
	var from := -PI * 0.5 - way * 1.25
	var to := -PI * 0.5 + way * 0.95
	on.draw_arc(c + Vector2(0, 4), 9.0, minf(from, to), maxf(from, to), 20, ink, 2.6, true)
	var tip := c + Vector2(0, 4) + Vector2.from_angle(to) * 9.0
	var a := Vector2.from_angle(to + way * PI * 0.5)
	on.draw_colored_polygon(PackedVector2Array([tip + a * 6.5, tip + a.orthogonal() * 5.5, tip - a.orthogonal() * 5.5]), ink)


static func _cap(seen: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(CREAM, seen)
	s.set_corner_radius_all(6)
	s.border_width_bottom = 3
	s.border_color = Color(0.62, 0.58, 0.50, seen)
	return s
