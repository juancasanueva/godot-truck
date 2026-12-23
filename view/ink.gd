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
