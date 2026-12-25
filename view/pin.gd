class_name Pin
extends RefCounted
## The badges as enamel pins. Those that are not won yet are only printed on the paper.

const INK := Color(0.13, 0.14, 0.20)
## The radius all shapes are drawn at, before they are scaled.
const R := 50.0
const FACES := {
	"full": Color(0.17, 0.38, 0.25), "jump": Color(0.15, 0.42, 0.63), "calm": Color(0.36, 0.50, 0.20), "eggs": Color(0.72, 0.40, 0.14),
	"milk": Color(0.14, 0.31, 0.58), "wind": Color(0.10, 0.43, 0.46), "night": Color(0.10, 0.13, 0.30), "winter": Color(0.32, 0.56, 0.72),
	"gold": Color(0.66, 0.13, 0.10), "flyer": Color(0.33, 0.24, 0.50), "one": Color(0.40, 0.25, 0.17), "goats": Color(0.46, 0.17, 0.24),
}

var _on: CanvasItem
## The three colours of a picture: its shape, a second one for contrast, and what is cut out of it.
var _main: Color
var _spot: Color
var _cut: Color


static func draw(on: CanvasItem, at: Vector2, radius: float, key: String, won: bool, base := Transform2D()) -> void:
	on.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE * radius / R, 0.0, at))
	Pin.new()._draw(on, key, won)
	on.draw_set_transform_matrix(base)


func _draw(on: CanvasItem, key: String, won: bool) -> void:
	_on = on
	if won:
		var metal: Color = Ink.MEDALS[3]
		for i in 4:
			_disc(Vector2(1.0, 3.0 + i), R + 1.0 + i, Color(0, 0, 0, 0.09))
		_disc(Vector2.ZERO, R, metal.darkened(0.45))
		_disc(Vector2(-0.6, -0.8), R - 1.4, metal.lightened(0.28))
		_disc(Vector2(0.6, 0.8), R - 3.0, metal)
		_disc(Vector2.ZERO, R - 6.0, metal.darkened(0.5))
		_disc(Vector2(0, 0.6), R - 7.0, FACES[key])
		_main = Ink.CREAM
		_spot = Ink.MEDALS[3].lightened(0.15)
		_cut = FACES[key]
	else:
		_disc(Vector2.ZERO, R - 1.0, Color(INK, 0.06))
		on.draw_arc(Vector2.ZERO, R - 1.0, 0, TAU, 72, Color(INK, 0.30), 1.8, true)
		on.draw_arc(Vector2.ZERO, R - 6.5, 0, TAU, 72, Color(INK, 0.18), 1.2, true)
		_main = INK.lerp(Ink.CREAM, 0.60)
		_spot = INK.lerp(Ink.CREAM, 0.72)
		_cut = INK.lerp(Ink.CREAM, 0.94)
	call("_" + key)
	if won:
		# Light on the enamel, from the upper left.
		on.draw_arc(Vector2.ZERO, R - 11.0, PI * 1.04, PI * 1.46, 24, Color(1, 1, 1, 0.42), 3.2, true)


func _disc(at: Vector2, r: float, tone: Color) -> void:
	_on.draw_circle(at, r, tone, true, -1, true)


func _shape(points: PackedVector2Array, tone: Color) -> void:
	_on.draw_colored_polygon(points, tone)
	points.append(points[0])
	_on.draw_polyline(points, tone, 1.0, true)


func _box(x: float, y: float, wide: float, tall: float, tone: Color) -> void:
	_shape(PackedVector2Array([Vector2(x, y), Vector2(x + wide, y), Vector2(x + wide, y + tall), Vector2(x, y + tall)]), tone)


## Points around an egg, or a circle if `sharp` is nothing.
func _egg(at: Vector2, wide: float, tall: float, sharp := 0.2, turn := 0.0) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in 36:
		var a := i * TAU / 36.0
		shape.append(at + Vector2(cos(a) * wide * (1.0 + sharp * sin(a)), sin(a) * tall).rotated(turn))
	return shape


## Cheese stacked on the bed.
func _full() -> void:
	for column: float in [-24.0, 1.5]:
		for row in 3:
			_box(column, 4.0 - row * 12.5, 22.5, 10.5, _spot if (row + int(column > 0.0)) % 2 == 0 else _main)
	_box(-31, 17, 62, 6, _main)
	for x: float in [-31.0, 27.0]:
		_box(x, 2, 4, 16, _main)
	for x: float in [-17.0, 17.0]:
		_disc(Vector2(x, 27), 6.0, _main)
		_disc(Vector2(x, 27), 2.4, _cut)


## The truck above a hill.
func _jump() -> void:
	var hill := PackedVector2Array()
	for i in 25:
		var x := -34.0 + i * 68.0 / 24.0
		hill.append(Vector2(x, 27.0 - 13.0 * pow(cos(clampf((x + 12.0) / 24.0, -1.0, 1.0) * PI * 0.5), 2.0)))
	for x: float in [24.0, -24.0]:
		hill.append(Vector2(x, 34.0))
	_shape(hill, _spot)
	var tilt := Transform2D(-0.30, Vector2(3, -8))
	for part: Array in [[[-24, -5], [3, -5], [3, 5], [-24, 5]], [[5, -15], [14, -15], [20, -5], [20, 5], [5, 5]]]:
		var shape := PackedVector2Array()
		for p: Array in part:
			shape.append(tilt * Vector2(p[0], p[1]))
		_shape(shape, _main)
	var pane := PackedVector2Array()
	for p: Array in [[8, -12], [12.6, -12], [16, -5], [8, -5]]:
		pane.append(tilt * Vector2(p[0], p[1]))
	_shape(pane, _cut)
	for x: float in [-15.0, 11.0]:
		_disc(tilt * Vector2(x, 8), 6.8, _cut)
		_disc(tilt * Vector2(x, 8), 5.2, _main)
		_disc(tilt * Vector2(x, 8), 1.9, _cut)


func _head(at: Vector2, big: float) -> void:
	for s: float in [-1.0, 1.0]:
		var horn := PackedVector2Array()
		for k in 14:
			var a := -PI * 0.5 + k / 13.0 * 1.9
			horn.append(at + Vector2(s * (2.4 + 6.5 * (1.0 + sin(a))), -4.0 - 10.5 * cos(a)) * big)
		_on.draw_polyline(horn, _spot, 3.2 * big, true)
		_shape(PackedVector2Array([at + Vector2(s * 4.0, -3.4) * big, at + Vector2(s * 14.0, 0.0) * big, at + Vector2(s * 12.0, 2.6) * big, at + Vector2(s * 4.0, 2.0) * big]), _main)
	var face := PackedVector2Array()
	for p: Array in [[-5.8, -4.5], [5.8, -4.5], [5.2, 3], [3.4, 11.5], [1.6, 13], [-1.6, 13], [-3.4, 11.5], [-5.2, 3]]:
		face.append(at + Vector2(p[0], p[1]) * big)
	_shape(face, _main)


## A goat with its eyes closed.
func _calm() -> void:
	_head(Vector2(0, -1), 1.9)
	for s: float in [-1.0, 1.0]:
		_on.draw_arc(Vector2(s * 5.8, -0.5), 3.3, 0.25, PI - 0.25, 12, _cut, 2.0, true)
	_on.draw_arc(Vector2(0, 15.6), 3.1, 0.35, PI - 0.35, 10, _cut, 1.7, true)


func _eggs() -> void:
	for e: Array in [[Vector2(-15, 3), -0.25, _spot], [Vector2(15, 3), 0.25, _spot], [Vector2(0, 1), 0.0, _main]]:
		_shape(_egg(e[0], 15.5, 21.0, 0.16, 0.0), _cut)
		_shape(_egg(e[0], 13.0, 18.5, 0.16, 0.0), e[2])
	_on.draw_arc(Vector2(0, 1), 9.0, PI * 1.05, PI * 1.45, 10, _cut, 2.0, true)


func _milk() -> void:
	var drop := PackedVector2Array()
	for i in 40:
		var a := i * TAU / 40.0
		# Round below and pointed above.
		var up := pow(maxf(-sin(a), 0.0), 1.0)
		drop.append(Vector2(cos(a) * 20.0 * (1.0 - up * 0.62), 10.0 + sin(a) * (20.0 if sin(a) > 0.0 else 42.0)))
	_shape(drop, _main)
	_on.draw_arc(Vector2(0, 10), 13.0, PI * 0.62, PI * 1.02, 14, _cut, 3.4, true)


## A windsock that stands out.
func _wind() -> void:
	_on.draw_line(Vector2(-23, -26), Vector2(-23, 31), _main, 4.0, true)
	var from := Vector2(-20, -13)
	var to := Vector2(33, -8)
	for k in 5:
		var a := from.lerp(to, k / 5.0)
		var b := from.lerp(to, (k + 1) / 5.0)
		var ha := lerpf(12.0, 5.5, k / 5.0)
		var hb := lerpf(12.0, 5.5, (k + 1) / 5.0)
		_shape(PackedVector2Array([a - Vector2(0, ha), b - Vector2(0, hb), b + Vector2(0, hb), a + Vector2(0, ha)]), _spot if k % 2 == 0 else _main)
	for line: Array in [[-12.0, 26.0, 13.0], [-4.0, 18.0, 22.0]]:
		_on.draw_line(Vector2(line[0], line[2]), Vector2(line[1], line[2]), Color(_main, _main.a * 0.8), 3.0, true)


## A crescent: the edge of one circle, and back along the edge of another that bites into it.
func _night() -> void:
	var r := 27.0
	var bite := 22.0
	var from := Vector2(-3, 0)
	var way := Vector2.from_angle(-0.35)
	var far := 13.0
	var along := (far * far + r * r - bite * bite) / (2.0 * far)
	var outer := acos(along / r)
	var inner := atan2(r * sin(outer), along - far)
	var moon := PackedVector2Array()
	for i in 33:
		moon.append(from + way.rotated(lerpf(outer, TAU - outer, i / 32.0)) * r)
	for i in range(1, 24):
		moon.append(from + way * far + way.rotated(lerpf(TAU - inner, inner, i / 24.0)) * bite)
	_shape(moon, _main)
	for star: Array in [[Vector2(13, -9), 9.5], [Vector2(26, 7), 6.0], [Vector2(12, 7), 4.4]]:
		_star(star[0], star[1], 4, 0.30, _spot)


func _star(at: Vector2, r: float, points: int, waist: float, tone: Color) -> void:
	var shape := PackedVector2Array()
	for i in points * 2:
		shape.append(at + Vector2.from_angle(-PI * 0.5 + i * PI / points) * r * (1.0 if i % 2 == 0 else waist))
	_shape(shape, tone)


func _winter() -> void:
	for i in 6:
		var out := Vector2.from_angle(i * TAU / 6.0 + PI / 6.0)
		_on.draw_line(Vector2.ZERO, out * 31.0, _main, 4.0, true)
		for far: float in [14.0, 22.5]:
			for s: float in [-1.0, 1.0]:
				_on.draw_line(out * far, out * far + out.rotated(s * PI / 3.4) * (30.0 - far) * 0.72, _main, 3.2, true)
	_disc(Vector2.ZERO, 4.5, _main)


func _gold() -> void:
	_star(Vector2(0, 1.5), 32.0, 5, 0.42, _spot)
	_star(Vector2(0, 1.5), 19.0, 5, 0.42, _main)


## A wheel with wings.
func _flyer() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var y := -9.0 + k * 9.5
			var tip := Vector2(s * (38.0 - k * 7.5), y - 10.0 + k * 3.0)
			_shape(PackedVector2Array([Vector2(s * 9.0, y - 3.5), tip.lerp(Vector2(s * 9.0, y - 3.5), 0.35) + Vector2(0, -3.5), tip,
				tip.lerp(Vector2(s * 9.0, y + 4.0), 0.30) + Vector2(0, 3.5), Vector2(s * 9.0, y + 4.0)]), _main)
	_disc(Vector2.ZERO, 16.5, _cut)
	_disc(Vector2.ZERO, 14.0, _spot)
	_disc(Vector2.ZERO, 8.0, _cut)
	for i in 5:
		_disc(Vector2.from_angle(i * TAU / 5.0 - PI * 0.5) * 5.0, 1.5, _main)


## One cheese, and a slice is missing.
func _one() -> void:
	var wheel := PackedVector2Array([Vector2(1, 1)])
	for i in 37:
		wheel.append(Vector2(0, 2) + Vector2.from_angle(lerpf(0.05, TAU - 0.85, i / 36.0)) * 25.0)
	_shape(wheel, _spot)
	for hole: Vector3 in [Vector3(-10, -7, 4.6), Vector3(-5, 11, 5.6), Vector3(9, 13, 3.4), Vector3(3, -13, 3.2), Vector3(-17, 7, 2.6)]:
		_disc(Vector2(hole.x, hole.y), hole.z, _cut)


## The prints of two hooves on their way, and of a third one that is nearly gone.
func _goats() -> void:
	for print_: Array in [[Vector2(-20, 20), 0.80, 0.42], [Vector2(-10, -7), 1.0, 0.42], [Vector2(17, 1), 1.0, 0.42], [Vector2(19, -23), 0.70, 0.42]]:
		var turn := Transform2D(print_[2], Vector2.ONE * print_[1], 0.0, print_[0])
		for s: float in [-1.0, 1.0]:
			var toe := PackedVector2Array()
			for p: Array in [[2.6, -14], [6.5, -10.5], [9.6, -3], [10.2, 4], [8.4, 9.5], [5.0, 11], [2.4, 8.5], [1.8, 0]]:
				toe.append(turn * Vector2(p[0] * s, p[1]))
			_shape(toe, _main)
