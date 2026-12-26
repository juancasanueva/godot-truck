class_name Hud
extends Control
## What the driver needs while hauling: the load, the clock, and the lie of the road.

const WARNINGS := {"logs": ["Logs on the road", "Slow down"], "sag": ["Sagging bridge", "Take it slowly"], "jump": ["Broken bridge", ""], "ice": ["Ice", "Brake early"], "mud": ["Mud", "Keep your foot down"], "wind": ["Gusts on the bridge", "Watch the windsock, cross in a lull"]}

## What to know about a load with a will of its own, said at the start.
const ADVICE := {"crate": ["Eggs on board", "A hard landing breaks them"], "goat": ["Goats on board", "Bumps scare them, and scared goats jump out"],
	"hill": ["Big hills ahead", "Off the gas in the air: it lifts the nose"],
	"log": ["Logs on board, tailgate down", "Take hills with a run-up: they creep out at the back"], "milk": ["Milk on board, and no lid", "Gentle on the pedals, slow over short waves"]}

## What the keys in the tips are called, on the keyboard, on a gamepad and on a touch screen.
const KEYS := {"drive": [["→"], ["RT"], ["Gas"]], "brake": [["←"], ["LT"], ["Brake"]], "lean_back": [["↑"], ["Stick", "↓"], ["↶"]], "lean_front": [["↓"], ["Stick", "↑"], ["↷"]]}
## The size of the letters in a tip, and the space between words and keys.
const TOLD := 30
const SPACE := 11.0
## Half the length of the lines that show how the truck and the road lie, in metres.
const LINE := 3.1

const AHEAD := Color(0.55, 0.86, 0.36)
## A log that has crept this far out, in metres, is about to tip over the edge.
const OUT := 1.0
const BEHIND := Color(1.0, 0.70, 0.56)
const GHOST := Color(0.74, 0.88, 1.0)

var haul: Haul
## The best run of this haul, whether or not it drives along.
var best: Track
var hints := 0.0
## The tips for a new driver.
var lessons: Lessons
## Whether the last thing touched was a gamepad.
var pad := false
## The controls on the glass, if there are any.
var thumbs: Thumbs
## The part of the screen that nothing gets in the way of.
var safe := Rect2()

var _line := PackedVector2Array()
var _road: RouteProfile
var _low := 0.0
var _high := 1.0
var _fell := {}
## How much of the latest flight is still shown.
var _flown := 0.0
var _advice := ""


## What the game is played with: 0 for a keyboard, 1 for a gamepad, 2 for a touch screen.
func hand() -> int:
	return 2 if thumbs and thumbs.used else int(pad)


func watch(haul_: Haul) -> void:
	haul = haul_
	_fell.clear()
	_flown = 0.0
	var kinds := haul.cargo.items.map(func(b: RigidBody3D) -> String: return b.get_meta("kind"))
	var hilly: bool = haul.info.sections.any(func(s: Dictionary) -> bool: return s.kind == "hill")
	_advice = "milk" if haul.cargo.milk else "hill" if hilly else ""
	for kind: String in ["crate", "goat", "log"]:
		if kind in kinds:
			_advice = kind
	if _road != haul.world.road:
		_road = haul.world.road
		_line.clear()
		_low = INF
		_high = -INF
		for i in 221:
			var y := _road.height(_road.length * i / 220.0)
			_line.append(Vector2(i / 220.0, y))
			_low = minf(_low, y)
			_high = maxf(_high, y)
	if not haul.spilled.is_connected(_on_spill):
		haul.spilled.connect(_on_spill)


func _on_spill(item: int) -> void:
	_fell[item] = 1.0


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		pad = true


func _process(dt: float) -> void:
	for k: int in _fell:
		_fell[k] = maxf(_fell[k] - dt * 0.9, 0.0)
	_flown = 1.0 if haul and haul.running and haul.truck.airborne > Haul.HOP else maxf(_flown - dt * 0.7, 0.0)
	if visible:
		queue_redraw()


func _draw() -> void:
	if haul == null or haul.cargo == null:
		return
	# The word "Paused" stands in the same corner.
	if not get_tree().paused:
		_tally(safe.position + Vector2(44, 40))
	_clock(Vector2(safe.end.x - maxf(44.0, thumbs.column() + 18.0 if thumbs else 0.0), safe.position.y + 40))
	_strip(strip())
	var top := Vector2(size.x * 0.5, safe.position.y + 74)
	if not _warn(top) and lessons:
		_teach(top)
	if _flown > 0.0:
		_flight(top + Vector2(0, 138 if lessons and lessons.title else 98))
	# On a touch screen the names are beside the buttons.
	if help() > 0.01 and hand() != 2:
		_hints(help())


## How much of the hints is seen. Someone who is stuck needs to be told about starting again.
func help() -> float:
	return maxf(hints, clampf(haul.stuck - 6.0, 0.0, 1.0)) if haul else 0.0


## Where the picture of the road is.
func strip() -> Rect2:
	return Rect2(size.x * 0.5 - 330, safe.end.y - 92, 660, 44)


## One small drawing for every piece; those that fell off stay as outlines.
func _tally(at: Vector2) -> void:
	if haul.cargo.milk:
		_vat(at, haul.cargo.milk)
		return
	var x := at.x
	var last := ""
	for i in haul.cargo.items.size():
		var kind: String = haul.cargo.items[i].get_meta("kind")
		var gone := haul.cargo.manifest.fell(i)
		var flash: float = _fell.get(i, 0.0)
		if last != "" and kind != last:
			x += 10.0
		last = kind
		var c := Vector2(x + 13, at.y + 16 + flash * flash * 14.0)
		var line := Ink.CREAM.lerp(Ink.RED, minf(flash * 2.0, 1.0))
		match kind:
			"cheese":
				_cheese(c, gone, line)
				x += 29.0
			"churn":
				_churn(c, gone, line)
				x += 24.0
			"crate":
				_egg(c, gone, haul.cargo.manifest.broken(i), line)
				x += 26.0
			"goat":
				_goat(c + Vector2(3, 0), gone, line, (haul.cargo.items[i] as Goat).fear)
				x += 37.0
			"log":
				_log(c, gone, line, haul.cargo.slid(i))
				x += 30.0
	var word := "safe" if haul.cargo.items.any(func(b: RigidBody3D) -> bool: return b.get_meta("kind") == "crate") else "aboard"
	var under := 74.0 if last in ["goat", "log"] or not haul.cargo.herd.is_empty() else 62.0
	Ink.write(self, Ink.semi, Vector2(at.x, at.y + under), haul.cargo.manifest.tell(haul.cargo.manifest.aboard(), haul.cargo.manifest.total) + " " + word, 25, Ink.CREAM, 1.0)


func _cheese(c: Vector2, gone: bool, line: Color) -> void:
	if gone:
		draw_arc(c, 11.0, 0, TAU, 32, Color(0, 0, 0, 0.35), 4.0, true)
		draw_arc(c, 11.0, 0, TAU, 32, line, 1.6, true)
		return
	draw_circle(c + Vector2(0, 1.5), 13.0, Color(0, 0, 0, 0.35), true, -1, true)
	draw_circle(c, 12.0, Color(0.71, 0.45, 0.17), true, -1, true)
	draw_circle(c, 9.6, Color(0.95, 0.77, 0.40), true, -1, true)
	for hole: Vector3 in [Vector3(-3.4, -2.6, 1.9), Vector3(3.2, 1.0, 2.3), Vector3(-1.4, 4.2, 1.3)]:
		draw_circle(c + Vector2(hole.x, hole.y), hole.z, Color(0.80, 0.56, 0.22), true, -1, true)


func _churn(c: Vector2, gone: bool, line: Color) -> void:
	var body := PackedVector2Array()
	for p: Array in [[-4, -13], [4, -13], [4.5, -8.5], [8.5, -3.5], [8.5, 12], [-8.5, 12], [-8.5, -3.5], [-4.5, -8.5]]:
		body.append(c + Vector2(p[0], p[1]))
	if gone:
		_outline(body, line)
		return
	_shade(body)
	draw_polygon(body, PackedColorArray([Color(0.80, 0.83, 0.85), Color(0.80, 0.83, 0.85), Color(0.7, 0.73, 0.75), Color(0.60, 0.63, 0.66), Color(0.50, 0.53, 0.56), Color(0.78, 0.81, 0.83), Color(0.92, 0.94, 0.95), Color(0.9, 0.92, 0.93)]))
	draw_line(c + Vector2(-6.5, -9.5), c + Vector2(6.5, -9.5), Color(0.33, 0.35, 0.37), 2.0, true)


## An egg for a crate of them. A broken one lies open, with its yolk run out.
func _egg(c: Vector2, gone: bool, broken: bool, line: Color) -> void:
	var body := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		body.append(c + Vector2(cos(a) * (9.6 + 1.3 * sin(a)), sin(a) * 12.5))
	if not gone:
		_shade(body)
		draw_colored_polygon(body, Color(0.86, 0.66, 0.48))
		draw_circle(c + Vector2(-2.6, -4.2), 3.6, Color(0.97, 0.84, 0.70, 0.8), true, -1, true)
		return
	if broken:
		draw_circle(c + Vector2(1.0, 10.5), 6.5, Color(0, 0, 0, 0.35), true, -1, true)
		draw_circle(c + Vector2(0.5, 9.5), 5.6, Color(0.98, 0.68, 0.10), true, -1, true)
	_outline(body, line)
	if broken:
		draw_polyline(PackedVector2Array([c + Vector2(-9.5, -1), c + Vector2(-5, 3), c + Vector2(-1.5, -3), c + Vector2(2.5, 3), c + Vector2(6, -2), c + Vector2(10, 1)]), line, 1.6, true)


## The head of a goat, and below it how frightened it is.
func _goat(c: Vector2, gone: bool, line: Color, fear: float) -> void:
	var face := PackedVector2Array()
	for p: Array in [[-5.5, -4], [5.5, -4], [5.0, 3], [3.0, 12], [-3.0, 12], [-5.0, 3]]:
		face.append(c + Vector2(p[0], p[1]))
	var horns := []
	for s: float in [-1.0, 1.0]:
		var horn := PackedVector2Array()
		for k in 8:
			var a := -PI * 0.5 + k / 7.0 * 1.9
			horn.append(c + Vector2(s * (2.2 + 9.0 * (1.0 + sin(a)) * 0.72), -4.0 - 10.5 * cos(a)))
		horns.append(horn)
	for horn: PackedVector2Array in horns:
		draw_polyline(horn, Color(0, 0, 0, 0.35), 5.0, true)
		draw_polyline(horn, line if gone else Color(0.80, 0.69, 0.52), 1.6 if gone else 3.0, true)
	if gone:
		_outline(face, line)
		return
	_shade(face)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([c + Vector2(s * 5.0, -3.0), c + Vector2(s * 13.0, 0.5), c + Vector2(s * 5.0, 1.5)]), Color(0.45, 0.39, 0.33))
	draw_colored_polygon(face, Color(0.12, 0.10, 0.09))
	face.append(face[0])
	draw_polyline(face, Color(0.66, 0.60, 0.53), 1.2, true)
	for s: float in [-1.0, 1.0]:
		draw_circle(c + Vector2(s * 3.2, 0.5), 1.4, Color(0.96, 0.74, 0.25), true, -1, true)
	_bar(c, fear)


## The sawn end of a log, and below it how far it has crept out at the back.
func _log(c: Vector2, gone: bool, line: Color, slid: float) -> void:
	if gone:
		draw_arc(c, 11.0, 0, TAU, 32, Color(0, 0, 0, 0.35), 4.0, true)
		draw_arc(c, 11.0, 0, TAU, 32, line, 1.6, true)
		return
	draw_circle(c + Vector2(0, 1.5), 13.5, Color(0, 0, 0, 0.35), true, -1, true)
	draw_circle(c, 12.5, Color(0.33, 0.19, 0.12), true, -1, true)
	draw_circle(c, 10.4, Color(0.87, 0.69, 0.45), true, -1, true)
	for r: float in [8.0, 5.4, 2.8]:
		draw_arc(c, r, 0, TAU, 28, Color(0.62, 0.42, 0.22), 1.2, true)
	draw_circle(c + Vector2(2.6, 1.4), 3.6, Color(0.78, 0.14, 0.08), true, -1, true)
	_bar(c, clampf(slid / OUT, 0.0, 1.0))


## A little bar that fills and turns from green to red as things get worse.
func _bar(c: Vector2, much: float) -> void:
	draw_rect(Rect2(c + Vector2(-14, 18), Vector2(28, 6)), Color(0.04, 0.04, 0.03, 0.75))
	draw_rect(Rect2(c + Vector2(-13, 19), Vector2(26, 4)), Color(Ink.CREAM, 0.30))
	var tone := Color(0.55, 0.86, 0.36).lerp(Ink.YELLOW, clampf(much * 2.5, 0.0, 1.0)).lerp(Ink.RED, clampf(much * 2.5 - 1.2, 0.0, 1.0))
	draw_rect(Rect2(c + Vector2(-13, 19), Vector2(26.0 * maxf(much, 0.12), 4)), tone)


## The vat from the side, cut open: the milk moves in it as it does on the truck.
func _vat(at: Vector2, milk: Milk) -> void:
	var wide := 132.0
	var tall := wide * Milk.RIM / (Milk.RADIUS * 2.0)
	var flash := 0.0
	for unit: int in _fell:
		flash = maxf(flash, _fell[unit])
	var foot := Vector2(at.x + 4.0, at.y + 6.0 + tall)
	var inside := PackedVector2Array([foot + Vector2(wide, 0), foot])
	for i in Milk.CELLS + 1:
		var part := float(i) / Milk.CELLS
		inside.append(foot + Vector2(wide * part, -minf(milk.level(part * 2.0 - 1.0) / Milk.RIM, 1.12) * tall))
	draw_rect(Rect2(foot - Vector2(4, tall - 1), Vector2(wide + 8, tall + 7)), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(foot - Vector2(0, tall), Vector2(wide, tall)), Color(0.10, 0.08, 0.07, 0.62))
	if milk.litres > 5.0:
		# A sliver at least, or a dry corner makes a shape that cannot be filled.
		for i in range(2, inside.size()):
			inside[i].y = minf(inside[i].y, foot.y - 0.6)
		draw_colored_polygon(inside, Color(0.96, 0.94, 0.88))
	var wall := Color(0.80, 0.44, 0.25).lerp(Ink.RED, minf(flash * 1.6, 1.0))
	draw_polyline(PackedVector2Array([foot - Vector2(2, tall + 2), foot + Vector2(-2, 2), foot + Vector2(wide + 2, 2), foot + Vector2(wide + 2, -tall - 2)]), wall, 5.0, true)
	for side: float in [-2.0, wide + 2.0]:
		draw_circle(foot + Vector2(side, -tall - 2), 4.0, wall, true, -1, true)
	var m := haul.cargo.manifest
	Ink.write(self, Ink.semi, Vector2(at.x, foot.y + 36.0), m.tell(m.aboard(), m.total), 25, Ink.CREAM.lerp(Ink.RED, minf(flash * 1.6, 1.0)), 1.0)


func _outline(shape: PackedVector2Array, line: Color) -> void:
	shape.append(shape[0])
	draw_polyline(shape, Color(0, 0, 0, 0.35), 4.0, true)
	draw_polyline(shape, line, 1.6, true)


func _shade(shape: PackedVector2Array) -> void:
	var under := PackedVector2Array()
	for p in shape:
		under.append(p + Vector2(0.5, 2.0))
	draw_colored_polygon(under, Color(0, 0, 0, 0.35))


## Every digit keeps its place, so the clock never jitters.
func _clock(at: Vector2) -> void:
	var text := "%s.%d" % [Ink.clock(haul.time), int(haul.time * 10.0) % 10]
	var late: bool = haul.time > haul.info.par
	var x := at.x
	for i in range(text.length() - 1, -1, -1):
		var big := 58 if i < text.length() - 2 else 36
		var cell := (0.30 if text[i] in ":." else 0.475) * big
		var wide := Ink.bold.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		x -= cell
		Ink.write(self, Ink.bold, Vector2(x + (cell - wide) * 0.5, at.y + 38), text[i], big, Ink.CREAM, 1.0)
	var par := "Gold within " + Ink.clock(haul.info.par)
	var w := Ink.semi.get_string_size(par, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	Ink.write(self, Ink.semi, Vector2(at.x - w, at.y + 62 + 6), par, 25, Color(Ink.CREAM, 0.55) if late else Ink.YELLOW, 2.0)
	if haul.rival == null:
		return
	var gap := haul.gap()
	var line := "Best run %s.%d, %s" % [Ink.clock(haul.rival.seconds), int(haul.rival.seconds * 10.0) % 10, haul.cargo.manifest.tell(haul.rival.aboard, haul.rival.total)]
	var ink := GHOST
	if haul.time > 1.0:
		var level := absf(gap) < 0.05
		line = "Level with your best" if level else "%.1f s %s your best" % [absf(gap), "ahead of" if gap < 0.0 else "behind"]
		ink = GHOST if level else AHEAD if gap < 0.0 else BEHIND
	w = Ink.semi.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	Ink.write(self, Ink.semi, Vector2(at.x - w, at.y + 100), line, 25, ink, 2.2)


## Says what the last sign beside the road was about, until it is behind the truck. Returns whether there is
## anything to say.
func _warn(at: Vector2) -> bool:
	var x := haul.truck.global_position.x
	# A new driver is told about hills when they come.
	if haul.time < 5.0 and _advice != "" and not (_advice == "hill" and lessons and lessons.active()):
		var seen := clampf(5.0 - haul.time, 0.0, 1.0)
		for line: Array in [[Ink.bold, ADVICE[_advice][0], 40, 0.0, Ink.CREAM], [Ink.semi, ADVICE[_advice][1], 27, 34.0, Ink.YELLOW]]:
			var long: float = line[0].get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2]).x
			Ink.write(self, line[0], Vector2(at.x - long * 0.5, at.y + line[3]), line[1], line[2], Color(line[4], seen), seen)
		return true
	for danger in _road.dangers:
		if x < danger.sign - 5.0 or x > danger.at:
			continue
		var text: String = WARNINGS[danger.kind][0]
		var advice: String = WARNINGS[danger.kind][1]
		var ink := Ink.YELLOW
		if danger.speed > 0:
			var now := int(maxf(haul.truck.linear_velocity.x, 0.0) * 3.6)
			advice = "%d km/h or faster, now %d" % [danger.speed, now]
			ink = AHEAD if now >= danger.speed else Ink.YELLOW
		var wide := Ink.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var x0 := at.x - (wide + 56.0) * 0.5
		var c := Vector2(x0 + 21.0, at.y - 13.0)
		for ring: Array in [[25.0, Color(0, 0, 0, 0.3)], [22.0, Ink.RED], [12.5, Ink.CREAM]]:
			var corners := PackedVector2Array()
			for k in 3:
				corners.append(c + Vector2(0, 4) + Vector2.from_angle(-PI / 2.0 + k * TAU / 3.0) * ring[0])
			draw_colored_polygon(corners, ring[1])
		Ink.write(self, Ink.bold, Vector2(x0 + 56.0, at.y), text, 40, Ink.CREAM, 1.0)
		var w := Ink.semi.get_string_size(advice, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		Ink.write(self, Ink.semi, Vector2(at.x - w * 0.5, at.y + 34), advice, 27, ink, 1.0)
		return true
	return false


## What a new driver should do now, on a dark plate to be read at a glance, and marks for it in the landscape.
func _teach(at: Vector2) -> void:
	if not is_nan(lessons.spot):
		_mark(lessons.spot)
	# From behind nobody sees how the truck lies.
	if lessons.turning and haul.eye.mode == Eye.SIDE:
		_level()
	if lessons.title == "":
		return
	var parts := _parts(lessons.advice)
	var wide := Ink.bold.get_string_size(lessons.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	var plate := maxf(wide, _wide(parts)) + 56.0
	Ink.plate(self, Rect2(at.x - plate * 0.5, at.y - 50, plate, 114 if parts else 66))
	Ink.write(self, Ink.bold, Vector2(at.x - wide * 0.5, at.y), lessons.title, 46, AHEAD if lessons.good else Ink.CREAM)
	_tell(Vector2(at.x - _wide(parts) * 0.5, at.y + 44), parts)


## A line of text, taken apart into words and keys.
func _parts(text: String) -> Array:
	var parts := []
	for i in text.split("{").size():
		var piece := text.split("{")[i]
		if i > 0:
			for cap: String in KEYS[piece.get_slice("}", 0)][hand()]:
				parts.append([true, cap])
			piece = piece.get_slice("}", 1)
		if piece.strip_edges():
			parts.append([false, piece.strip_edges()])
	return parts


func _wide(parts: Array) -> float:
	var wide := -SPACE
	for p: Array in parts:
		wide += SPACE + (Ink.key_width(p[1]) if p[0] else Ink.semi.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, TOLD).x)
	return wide


func _tell(at: Vector2, parts: Array) -> void:
	for p: Array in parts:
		at.x += SPACE + (Ink.key(self, at - Vector2(0, 1), p[1], 1.0) if p[0] else Ink.write(self, Ink.semi, at, p[1], TOLD, Ink.YELLOW))


## Where a place in the landscape is on the screen.
func _seen_at(place: Vector3) -> Vector2:
	var eye := haul.eye
	var to := eye.global_transform.affine_inverse() * place
	var flat := eye.get_camera_projection() * Vector4(to.x, to.y, to.z, 1.0)
	if flat.w <= 0.0:
		return Vector2(-1e4, -1e4)
	return Vector2(flat.x / flat.w * 0.5 + 0.5, 0.5 - flat.y / flat.w * 0.5) * size


## A post at the place where the foot should come off the gas.
func _mark(x: float) -> void:
	var foot := _seen_at(Vector3(x, _road.height(x), 1.2))
	var top := _seen_at(Vector3(x, _road.height(x) + 2.6, 1.2))
	draw_line(foot, top, Color(0, 0, 0, 0.35), 9.0, true)
	draw_line(foot, top, Ink.CREAM, 5.0, true)
	draw_circle(foot, 8.0, Ink.CREAM, true, -1, true)
	var cap: String = KEYS.drive[hand()][0]
	draw_set_transform(top, 0.0, Vector2.ONE * 1.7)
	Ink.key(self, Vector2(-Ink.key_width(cap) * 0.5, 0), cap, 1.0)
	draw_arc(Vector2(0, -8), 25.0, 0.0, TAU, 40, Color(0, 0, 0, 0.3), 7.0, true)
	draw_arc(Vector2(0, -8), 25.0, 0.0, TAU, 40, Ink.RED, 4.5, true)
	draw_line(Vector2(-17, 9), Vector2(17, -25), Ink.RED, 3.5, true)
	draw_set_transform(Vector2.ZERO)


## Two lines through the truck: how it lies, and how the road lies where it comes down.
func _level() -> void:
	var truck := haul.truck.get_global_transform_interpolated()
	var middle := truck * Vector3(0.0, 0.9, 1.3)
	var turn := truck.basis.get_euler().z
	var want := turn + deg_to_rad(lessons.off)
	for line: Array in [[want, Ink.CREAM, 5.0], [turn, AHEAD if lessons.good else Ink.YELLOW, 7.0]]:
		var way := Vector3(cos(line[0]), sin(line[0]), 0.0) * LINE
		var from := _seen_at(middle - way)
		var to := _seen_at(middle + way)
		draw_line(from, to, Color(0, 0, 0, 0.35), line[2] + 5.0, true)
		draw_line(from, to, line[1], line[2], true)


## How far the truck flies, counted while it is in the air.
func _flight(at: Vector2) -> void:
	var seen := minf(_flown * 2.0, 1.0)
	for line: Array in [[Ink.bold, "%.0f m" % haul.flight.y, 62, 0.0, Ink.CREAM], [Ink.semi, "%.1f s in the air" % haul.flight.x, 27, 32.0, Ink.YELLOW]]:
		var long: float = line[0].get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2]).x
		Ink.write(self, line[0], Vector2(at.x - long * 0.5, at.y + line[3]), line[1], line[2], Color(line[4], seen), seen)


func _strip(box: Rect2) -> void:
	var scale_y := box.size.y / maxf(_high - _low, 6.0)
	var done := clampf(haul.truck.global_position.x / _road.length, 0.0, 1.0)
	var all := PackedVector2Array()
	var past := PackedVector2Array()
	for p in _line:
		var q := Vector2(box.position.x + p.x * box.size.x, box.end.y - (p.y - _low) * scale_y)
		all.append(q)
		if p.x <= done:
			past.append(q)
	draw_polyline(all, Color(0, 0, 0, 0.16), 13.0, true)
	draw_polyline(all, Color(0, 0, 0, 0.34), 7.0, true)
	draw_polyline(all, Color(Ink.CREAM, 0.92), 2.6, true)
	if past.size() > 1:
		draw_polyline(past, Ink.YELLOW, 4.6, true)
	for gap in _road.gaps:
		var a := Vector2(box.position.x + gap.x / _road.length * box.size.x, box.end.y - (_road.height(gap.x) - _low) * scale_y)
		var b := Vector2(box.position.x + gap.y / _road.length * box.size.x, box.end.y - (_road.height(gap.y) - _low) * scale_y)
		for k in 4:
			var t := a.lerp(b, k / 3.0)
			draw_line(t, t + Vector2(0, 9), Color(Ink.CREAM, 0.8), 1.6, true)
	for hole in _road.holes:
		var a := Vector2(box.position.x + hole.x / _road.length * box.size.x - 1.5, box.end.y - (_road.height(hole.x) - _low) * scale_y)
		var b := Vector2(box.position.x + hole.y / _road.length * box.size.x + 1.5, box.end.y - (_road.height(hole.y) - _low) * scale_y)
		draw_line(a, b, Ink.RED, 5.0, true)
	# The market gate at the end.
	var goal := haul.goal_x / _road.length
	var g := Vector2(box.position.x + goal * box.size.x, box.end.y - (_road.height(haul.goal_x) - _low) * scale_y)
	draw_line(g, g - Vector2(0, 25), Color(0, 0, 0, 0.4), 5.0, true)
	draw_line(g, g - Vector2(0, 25), Ink.CREAM, 2.2, true)
	draw_colored_polygon(PackedVector2Array([g - Vector2(0, 25), g + Vector2(17, -19), g - Vector2(0, 13)]), Ink.RED)
	if haul.rival and haul.running:
		var there := clampf(haul.rival.pose(haul.time)[0] / _road.length, 0.0, 1.0)
		var c := Vector2(box.position.x + there * box.size.x, box.end.y - (_road.height(there * _road.length) - _low) * scale_y - 1.0)
		draw_circle(c + Vector2(0, 1), 9.0, Color(0, 0, 0, 0.35), true, -1, true)
		draw_circle(c, 7.5, GHOST, true, -1, true)
		draw_circle(c, 4.6, Color(0.20, 0.27, 0.33), true, -1, true)
	var at := Vector2(box.position.x + done * box.size.x, box.end.y - (_road.height(done * _road.length) - _low) * scale_y - 1.0)
	draw_circle(at + Vector2(0, 1), 10.5, Color(0, 0, 0, 0.4), true, -1, true)
	draw_circle(at, 9.0, Ink.CREAM, true, -1, true)
	draw_circle(at, 6.4, Ink.RED, true, -1, true)


func _hints(seen: float) -> void:
	var rows := [["RT" if pad else "→", "Drive"], ["LT" if pad else "←", "Brake, reverse"], ["Stick" if pad else "↑ ↓", "Lean the truck"], ["Y" if pad else "C", "Camera"], ["X" if pad else "R", "Start again"]]
	if best:
		rows.append(["LB" if pad else "G", "Ghost"])
	var total := 0.0
	for r: Array in rows:
		total += Ink.key_width(r[0]) + 12.0 + Ink.semi.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 34.0
	var x := (size.x - total + 34.0) * 0.5
	var y := size.y - 168.0
	for r: Array in rows:
		x += Ink.key(self, Vector2(x, y), r[0], seen) + 12.0
		x += Ink.write(self, Ink.semi, Vector2(x, y), r[1], 25, Color(Ink.CREAM, seen), seen) + 34.0
