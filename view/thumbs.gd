class_name Thumbs
extends Control
## The controls on the glass of a phone or a tablet: pedals for the right thumb, leaning for the left, and
## small buttons for the rest. The pedals press the same actions as the keys do.

## A small button was touched.
signal asked(action: String)

enum {NONE, DRIVE, FILM}

const PEDALS := ["drive", "brake", "lean_back", "lean_front"]
const NAMES := {"drive": "Gas", "brake": "Brake", "lean_back": "Lean back", "lean_front": "Lean forward", "back": "Pause", "camera": "Camera", "again": "Start again", "ghost": "Ghost", "horn": "Horn", "ui_accept": "Skip"}
## Where things are on a phone, from the lower right, the lower left and the upper right corner: the middle, and the size.
const RIGHT := {"drive": [Vector2(-128, -146), Vector2(196, 236)], "brake": [Vector2(-334, -122), Vector2(176, 188)]}
const LEFT := {"lean_back": [Vector2(112, -118), Vector2(176, 176)], "lean_front": [Vector2(306, -118), Vector2(176, 176)], "horn": [Vector2(76, -312), Vector2(100, 100)]}
const COLUMN := ["back", "camera", "again", "ghost"]
const SMALL := 92.0
const STEP := 108.0
## On a tablet the button for a pause is beside the clock, and the others stay clear of what is below that.
const BELOW := 90.0
## Everything is smaller on a tablet, whose glass is larger for the same picture.
const TABLET := 0.72
## A thumb this far beside a button still means it.
const NEAR := 22.0

## Whether the glass was the last thing touched, and not a keyboard or a gamepad.
var used := true
## How much of the names beside the buttons is seen.
var hints := 0.0
## Where each button is now.
var spots := {}

var _mode := NONE
var _ghost := false
var _safe := Rect2()
var _big := 1.0
## Which pedal each finger is on.
var _fingers := {}
## Which actions this presses at the moment.
var _down := {}
## Where the button is that is being drawn.
var _base := Transform2D()


## Whether this machine is played by touch. `--touch` after `--` shows it on a desktop.
static func at_hand() -> bool:
	return OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()


## Phones are much wider than tablets.
static func phone(size_: Vector2) -> bool:
	return size_.x > size_.y * 1.6


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Shows what can be done now.
func offer(mode: int, ghost: bool) -> void:
	var safe := Margins.of(get_viewport())
	if mode != _mode or ghost != _ghost or safe != _safe:
		_mode = mode
		_ghost = ghost
		_safe = safe
		_place()
	if visible != (mode != NONE and used):
		visible = not visible
	if not visible:
		let_go()
	queue_redraw()


## The space that the column of small buttons takes from the right edge.
func column() -> float:
	return (SMALL + 26.0) * _big if visible and _mode == DRIVE else 0.0


func _place() -> void:
	spots.clear()
	_big = 1.0 if phone(size) else TABLET
	if _mode == FILM:
		var pill := Vector2(150, 74) * _big
		spots["ui_accept"] = Rect2(_safe.end - pill - Vector2(24, 12) * _big, pill)
	if _mode != DRIVE:
		return
	for side: Array in [[RIGHT, _safe.end], [LEFT, Vector2(_safe.position.x, _safe.end.y)]]:
		for action: String in side[0]:
			_put(action, side[1] + side[0][action][0] * _big, side[0][action][1] * _big)
	for i in COLUMN.size() if _ghost else COLUMN.size() - 1:
		_put(COLUMN[i], Vector2(_safe.end.x, _safe.position.y) + Vector2(-SMALL * 0.5 - 24.0, 24.0 + SMALL * 0.5 + i * STEP + (BELOW if i > 0 and _big < 1.0 else 0.0)) * _big, Vector2.ONE * SMALL * _big)


func _put(action: String, middle: Vector2, wide: Vector2) -> void:
	spots[action] = Rect2(middle - wide * 0.5, wide)


## Lifts every finger off every pedal.
func let_go() -> void:
	_fingers.clear()
	_press()


## Tells the game which pedals are down, but only when that has changed.
func _press() -> void:
	for action: String in PEDALS:
		var down: bool = action in _fingers.values()
		if down != _down.get(action, false):
			_down[action] = down
			if down:
				Input.action_press(action)
			else:
				Input.action_release(action)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		used = false
	elif event is InputEventScreenTouch:
		used = used or event.pressed
		if event.pressed and not event.canceled:
			_touch(event.index, event.position)
		else:
			_fingers.erase(event.index)
			_press()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		# A thumb that drifts off keeps its pedal, until it comes to another one.
		var at := _at(event.position)
		if at in PEDALS:
			_fingers[event.index] = at
			_press()


func _touch(finger: int, at: Vector2) -> void:
	var action := _at(at) if visible else ""
	if action in PEDALS:
		_fingers[finger] = action
		_press()
	elif action:
		asked.emit(action)


## The button at a place, or the nearest one beside it.
func _at(place: Vector2) -> String:
	var best := ""
	var far := NEAR * _big
	for action: String in spots:
		var box: Rect2 = spots[action]
		var off := place.distance_to(place.clamp(box.position, box.end))
		if off < far:
			best = action
			far = off
	return best


func _draw() -> void:
	for action: String in spots:
		var box: Rect2 = spots[action]
		var down: bool = _down.get(action, false)
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(Ink.YELLOW, 0.92) if down else Color(0.06, 0.06, 0.05, 0.46)
		plate.border_color = Color(Ink.BLACK, 0.9) if down else Color(Ink.CREAM, 0.72)
		plate.set_border_width_all(roundi(3.0 * _big))
		plate.set_corner_radius_all(roundi((30.0 if action in ["drive", "brake"] else 90.0) * _big))
		plate.corner_detail = 16
		draw_style_box(plate, box)
		_base = Transform2D(0.0, Vector2.ONE * _big, 0.0, box.get_center() + Vector2(0, 2.0 if down else 0.0))
		draw_set_transform_matrix(_base)
		_icon(action, Ink.BLACK if down else Ink.CREAM)
		if hints > 0.01:
			_name(action, box.size / _big * 0.5)
		draw_set_transform(Vector2.ZERO)


## What a button does, in words, while someone has still to find out.
func _name(action: String, half: Vector2) -> void:
	if action in ["drive", "brake", "back", "ui_accept"]:
		return
	var wide := Ink.semi.get_string_size(NAMES[action], HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	var at := Vector2(-wide * 0.5, -half.y - 14.0)
	if action in COLUMN:
		at = Vector2(-half.x - 16.0 - wide, 9)
	elif action == "horn":
		at = Vector2(half.x + 16.0, 9)
	Ink.write(self, Ink.semi, at, NAMES[action], 27, Color(Ink.CREAM, hints), hints)


func _icon(action: String, ink: Color) -> void:
	match action:
		"drive", "brake", "ui_accept":
			var tall := 48 if action == "drive" else 40 if action == "brake" else 34
			var wide := Ink.bold.get_string_size(NAMES[action], HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
			Ink.write(self, Ink.bold, Vector2(-wide * 0.5, tall * 0.34), NAMES[action], tall, ink)
			if action != "ui_accept":
				# The ribs of a pedal.
				for y: float in ([-78, -62, 62, 78] if action == "drive" else [-56, 56]):
					draw_line(Vector2(-46, y), Vector2(46, y), Color(ink, 0.5), 6.0, true)
		"lean_back":
			_lean(-1.0, ink)
		"lean_front":
			_lean(1.0, ink)
		"back":
			for x: float in [-9.0, 9.0]:
				draw_line(Vector2(x, -15), Vector2(x, 15), ink, 8.0, true)
		"again":
			draw_arc(Vector2.ZERO, 17.0, -PI * 0.28, PI * 1.35, 32, ink, 5.0, true)
			_tip(Vector2.from_angle(-PI * 0.28) * 17.0, -PI * 0.28 - PI * 0.5, 12.0, ink)
		"camera":
			for box: Rect2 in [Rect2(-22, -12, 44, 29), Rect2(-9, -19, 18, 8)]:
				draw_rect(box, ink)
			draw_circle(Vector2(0, 2), 9.5, Color(0.10, 0.10, 0.09), true, -1, true)
			draw_circle(Vector2(0, 2), 5.5, ink, true, -1, true)
		"horn":
			draw_colored_polygon(PackedVector2Array([Vector2(-21, -7), Vector2(-9, -7), Vector2(9, -19), Vector2(9, 19), Vector2(-9, 7), Vector2(-21, 7)]), ink)
			for r: float in [9.0, 18.0]:
				draw_arc(Vector2(8, 0), r, -0.8, 0.8, 16, ink, 4.0, true)
		"ghost":
			var body := PackedVector2Array()
			for i in 17:
				body.append(Vector2(0, -4) + Vector2.from_angle(PI + PI * i / 16.0) * 17.0)
			body.append_array([Vector2(17, 20), Vector2(8.5, 13), Vector2(0, 20), Vector2(-8.5, 13), Vector2(-17, 20)])
			draw_colored_polygon(body, ink)
			for x: float in [-6.5, 6.5]:
				draw_circle(Vector2(x, -4), 3.6, Color(0.10, 0.10, 0.09), true, -1, true)


## The truck from the side, and an arrow over it for the way it turns.
func _lean(way: float, ink: Color) -> void:
	draw_set_transform_matrix(_base * Transform2D(way * 0.26, Vector2.ZERO))
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 8), Vector2(8, 8), Vector2(8, -10), Vector2(21, -10), Vector2(29, 6), Vector2(36, 8), Vector2(36, 22), Vector2(-34, 22)]), ink)
	for x: float in [-19.0, 21.0]:
		draw_circle(Vector2(x, 24), 9.0, ink, true, -1, true)
	draw_set_transform_matrix(_base)
	var from := -PI * 0.5 - way * 0.62
	var to := -PI * 0.5 + way * 0.62
	draw_arc(Vector2(0, 16), 60.0, minf(from, to), maxf(from, to), 32, ink, 6.0, true)
	_tip(Vector2(0, 16) + Vector2.from_angle(to) * 60.0, to + way * PI * 0.5, 15.0, ink)


func _tip(at: Vector2, turn: float, long: float, ink: Color) -> void:
	var a := Vector2.from_angle(turn)
	draw_colored_polygon(PackedVector2Array([at + a * long, at + a.orthogonal() * long * 0.8 - a * 2.0, at - a.orthogonal() * long * 0.8 - a * 2.0]), ink)
