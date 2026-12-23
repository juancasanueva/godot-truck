class_name Sign
extends BaseButton
## A pointed hiking sign that works as a button.

var title := ""
var note := ""
var side := ""
var medal := 0
var paint := Ink.YELLOW

var _out := 0.0


static func make(title_: String, note_ := "", side_ := "", wide := 470.0) -> Sign:
	var s := Sign.new()
	s.title = title_
	s.note = note_
	s.side = side_
	s.custom_minimum_size = Vector2(wide, 82.0 if note_ else 50.0)
	s.size = s.custom_minimum_size
	s.focus_mode = Control.FOCUS_ALL
	s.mouse_entered.connect(s.grab_focus)
	return s


func _process(dt: float) -> void:
	var goal := 1.0 if has_focus() else 0.0
	if absf(goal - _out) > 0.001:
		_out = lerpf(_out, goal, 1.0 - exp(-dt * 16.0))
		queue_redraw()


func _draw() -> void:
	var w := size.x + _out * 16.0
	var h := size.y
	var tip := h * (0.40 if note else 0.46)
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(w - tip, 0), Vector2(w, h * 0.5), Vector2(w - tip, h), Vector2(0, h)])
	for i in 4:
		var under := PackedVector2Array()
		for p in shape:
			under.append(p + Vector2(1.5, 3.0 + i * 2.0))
		draw_colored_polygon(under, Color(0, 0, 0, 0.10))
	var face := paint.lerp(Color.WHITE, 0.10 * _out) if not disabled else paint.darkened(0.3)
	var top := face.lightened(0.10)
	var low := face.darkened(0.07)
	draw_polygon(shape, PackedColorArray([top, top, face, low, low]))
	draw_polyline(PackedVector2Array([Vector2(0, h - 1), Vector2(w - tip, h - 1), Vector2(w - 1, h * 0.5)]), face.darkened(0.35), 2.0, true)
	draw_polyline(PackedVector2Array([Vector2(0, 1), Vector2(w - tip, 1), Vector2(w - 1, h * 0.5)]), face.lightened(0.4), 1.5, true)
	var x := 30.0
	if note:
		Ink.write(self, Ink.bold, Vector2(x, 40), title, 36, Ink.BLACK)
		Ink.write(self, Ink.medium, Vector2(x, 66), note, 21, Color(Ink.BLACK, 0.86))
	else:
		Ink.write(self, Ink.semi, Vector2(x, h * 0.5 + 9.5), title, 27, Ink.BLACK)
	var right := w - tip - 6.0
	if side:
		var wide := Ink.semi.get_string_size(side, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		Ink.write(self, Ink.semi, Vector2(right - wide, 38 if note else h * 0.5 + 9.5), side, 27, Ink.BLACK)
	if medal > 0:
		var c := Vector2(right - 12, 60)
		draw_circle(c, 12.5, Ink.BLACK, true, -1, true)
		draw_circle(c, 9.5, Ink.MEDALS[medal].lightened(0.12), true, -1, true)
		draw_circle(c, 6.0, Ink.MEDALS[medal].darkened(0.22), false, 1.6, true)
