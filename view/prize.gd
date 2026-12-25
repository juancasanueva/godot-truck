class_name Prize
extends Control
## A card with a new badge on it, for every one that a haul has won.

const CARD := Vector2(400, 124)
const GAP := 16.0
const INK := Color(0.13, 0.14, 0.20)
## Seconds until the first card comes, and between two of them.
const WAIT := 0.9
const STEP := 0.35
## How many fit on the screen; the page of badges has them all.
const MOST := 4

signal landed

var keys: Array = []
var _age := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func give(keys_: Array) -> void:
	keys = keys_.slice(0, MOST)
	_age = 0.0
	size = Vector2(CARD.x, keys.size() * (CARD.y + GAP) - GAP)
	visible = not keys.is_empty()
	queue_redraw()


func _process(dt: float) -> void:
	if not visible:
		return
	for i in keys.size():
		var at := WAIT + i * STEP + 0.3
		if _age < at and _age + dt >= at:
			landed.emit()
	_age += dt
	queue_redraw()


func _draw() -> void:
	for i in keys.size():
		var in_ := clampf((_age - WAIT - i * STEP) / 0.35, 0.0, 1.0)
		if in_ == 0.0:
			continue
		var badge: Dictionary = Badges.ALL.filter(func(b: Dictionary) -> bool: return b.key == keys[i])[0]
		var base := Transform2D(0.012 * (1.0 if i % 2 == 0 else -1.0), Vector2(0, i * (CARD.y + GAP) + pow(1.0 - in_, 3.0) * 500.0))
		draw_set_transform_matrix(base)
		Ink.paper(self, CARD)
		Ink.write(self, Ink.semi, Vector2(128, 36), "New badge", 22, Ink.RED)
		Ink.write(self, Ink.bold, Vector2(127, 72), badge.name, 36, INK)
		draw_multiline_string(Ink.medium, Vector2(128, 97), badge.what, HORIZONTAL_ALIGNMENT_LEFT, CARD.x - 146.0, 19, 2, INK)
		Pin.draw(self, Vector2(66, 62), 44.0, badge.key, true, base)
	draw_set_transform_matrix(Transform2D())
