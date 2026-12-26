class_name Sign
extends BaseButton
## A pointed hiking sign that works as a button.

## Left (-1) or right (1) was asked for while this sign had the focus.
signal turned(way: int)

var title := ""
var note := ""
var side := ""
var medal := 0
var paint := Ink.YELLOW
## How hard the trail is, as painted on the tips of Alpine signs: 0 plain yellow, 1 white-red-white, 2 white-blue-white.
var grade := 0
## For the sign that names a region: arrows at both ends, and a dot for the medal of each haul.
var dots: Array[int] = []
## Whether it hangs next to the sign before it instead of below.
var beside := false

var _out := 0.0
var _back := false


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


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_back = event.position.x < size.x * 0.5
	elif event is InputEventKey or event is InputEventJoypadButton:
		_back = false
	for way_: Array in [["ui_left", -1], ["ui_right", 1]]:
		if event.is_action_pressed(way_[0], true):
			accept_event()
			turned.emit(way_[1])


## The way a press points: a click on the left half goes back, anything else goes on.
func way() -> int:
	return -1 if _back else 1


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
	if grade > 0:
		var band := [Color(0.93, 0.925, 0.90), Ink.RED if grade == 1 else Color(0.10, 0.27, 0.58), Color(0.93, 0.925, 0.90)]
		for k in 3:
			var from := w - tip - 22.0 + k * 13.0
			var to := from + 13.0 if k < 2 else w - 1.0
			var a := h * 0.5 * clampf((w - from) / tip, 0.0, 1.0)
			var b := h * 0.5 * clampf((w - to) / tip, 0.0, 1.0)
			var stripe := PackedVector2Array([Vector2(from, h * 0.5 - a)])
			if from < w - tip and to > w - tip:
				stripe.append(Vector2(w - tip, 0))
			stripe.append_array([Vector2(to, h * 0.5 - b), Vector2(to, h * 0.5 + b)])
			if from < w - tip and to > w - tip:
				stripe.append(Vector2(w - tip, h))
			stripe.append(Vector2(from, h * 0.5 + a))
			draw_colored_polygon(stripe, band[k])
	if dots:
		_region(w, h)
		return
	var x := 30.0
	if note:
		Ink.write(self, Ink.bold, Vector2(x, 40), title, 36, Ink.BLACK)
		Ink.write(self, Ink.medium, Vector2(x, 66), note, 21, Color(Ink.BLACK, 0.86))
	else:
		Ink.write(self, Ink.semi, Vector2(x, h * 0.5 + 9.5), title, 27, Ink.BLACK)
	var right := w - tip - (30.0 if grade > 0 else 6.0)
	if side:
		var wide := Ink.semi.get_string_size(side, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		Ink.write(self, Ink.semi, Vector2(right - wide, 38 if note else h * 0.5 + 9.5), side, 27, Ink.BLACK)
	if medal > 0:
		var c := Vector2(right - 12, 60)
		draw_circle(c, 12.5, Ink.BLACK, true, -1, true)
		draw_circle(c, 9.5, Ink.MEDALS[medal].lightened(0.12), true, -1, true)
		draw_circle(c, 6.0, Ink.MEDALS[medal].darkened(0.22), false, 1.6, true)


func _region(w: float, h: float) -> void:
	var wide := Ink.bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x
	Ink.write(self, Ink.bold, Vector2(48, h * 0.5 + 11), title, 31, Ink.BLACK)
	for end: Array in [[24.0, -1.0], [w - h * 0.46 - 4.0, 1.0]]:
		var c := Vector2(end[0], h * 0.5)
		draw_polyline(PackedVector2Array([c - Vector2(end[1] * 5.0, 9), c + Vector2(end[1] * 5.0, 0), c - Vector2(end[1] * 5.0, -9)]), Ink.BLACK, 3.4, true)
	var x := 48.0 + wide + 24.0
	for m in dots:
		var c := Vector2(x, h * 0.5)
		if m > 0:
			draw_circle(c, 9.5, Ink.BLACK, true, -1, true)
			draw_circle(c, 7.2, Ink.MEDALS[m].lightened(0.12), true, -1, true)
		else:
			draw_arc(c, 7.6, 0.0, TAU, 32, Color(Ink.BLACK, 0.45), 1.8, true)
		x += 24.0
	if side:
		var at := w - h * 0.46 - 28.0 - Ink.semi.get_string_size(side, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		Ink.write(self, Ink.semi, Vector2(at, h * 0.5 + 9), side, 25, Color(Ink.BLACK, 0.8))
