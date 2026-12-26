class_name Post
extends Control
## A steel post with signs on it: the menus.

const GAP := 13.0

var heading := ""
var _signs: Array[Sign] = []


func fill(heading_: String, signs: Array[Sign]) -> void:
	heading = heading_
	for s in _signs:
		remove_child(s)
		s.queue_free()
	_signs = signs
	var y := 118.0
	for i in signs.size():
		var s := signs[i]
		add_child(s)
		if s.beside and i > 0:
			s.position = signs[i - 1].position + Vector2(signs[i - 1].size.x + GAP, 0)
			continue
		s.position = Vector2(0, y)
		y += s.size.y + GAP
	for i in signs.size():
		var up := signs[(i - 1 + signs.size()) % signs.size()].get_path()
		var down := signs[(i + 1) % signs.size()].get_path()
		signs[i].focus_neighbor_top = up
		signs[i].focus_neighbor_bottom = down
		signs[i].focus_neighbor_left = signs[i].get_path()
		signs[i].focus_neighbor_right = signs[i].get_path()
		signs[i].focus_previous = up
		signs[i].focus_next = down
	size = Vector2(520, y)
	queue_redraw()


## How far the signs reach to the right.
func wide() -> float:
	return _signs.reduce(func(far: float, s: Sign) -> float: return maxf(far, s.position.x + s.size.x), 0.0)


func _draw() -> void:
	# A galvanised tube, lit from the right.
	var x := 40.0
	var tall := get_viewport_rect().size.y
	for i in 18:
		var t := i / 17.0
		var shine := 0.20 + 0.52 * pow(sin(PI * clampf(t * 0.9 + 0.02, 0.0, 1.0)), 1.6) + 0.10 * t
		draw_rect(Rect2(x + i, 92, 1.4, tall), Color(shine * 0.97, shine, shine * 1.02))
	draw_rect(Rect2(x - 1.5, 87, 21.5, 7), Color(0.30, 0.31, 0.32))
	for s in _signs.filter(func(s_: Sign) -> bool: return not s_.beside):
		for dy: float in [-3.0, s.size.y - 5.0]:
			draw_rect(Rect2(x - 5, s.position.y + dy, 28, 8), Color(0.36, 0.37, 0.38))
	Ink.write(self, Ink.bold, Vector2(-2, 62), heading, 78 if heading.length() < 14 else 58, Ink.CREAM, 1.0)
