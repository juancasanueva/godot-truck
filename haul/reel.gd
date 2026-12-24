class_name Reel
extends RefCounted
## A film of the run: where everything was at every tick, what was heard, and when something was lost.
## A place on the film is a tick, counted from the start of the run.

const RATE := 120.0
## Ticks on the film before the older half of it is thrown away.
const LONGEST := 24000
## What is lost within this many ticks of each other goes together.
const TOGETHER := 2.0 * RATE
## Seconds shown slowly around the losses, and more briskly before and after that.
const MARGIN := 0.3
const BEFORE := 0.8
const AFTER := 0.8
## A crash is shown from this long before it.
const CRASH := 1.8

## The truck's place, tilt, pedal, engine, gear and time in the air; then for each wheel how far
## it is pushed up and turned, its slip, and whether it touches.
const TRUCK := 7
const WHEEL := 4
## Place and turn.
const PIECE := 7
## State, gait, fear, and whether it stands.
const GOAT := 5
## The litres in the vat, what runs over at both ends, and the level in every column.
const MILK := 3 + Milk.CELLS

## What was lost, as [tick, item], what was heard, as [tick, name, level, pitch], and what was felt, as
## [tick, name, force].
var losses := []
var sounds := []
var cues := []

var _rows := PackedFloat32Array()
var _row := PackedFloat32Array()
var _wide := 0
var _cut := 0


func ticks() -> int:
	return _cut + (_rows.size() / _wide if _wide else 0)


## The first tick that is still on the film.
func first() -> int:
	return _cut


## Adds a tick.
func note(truck: Truck, cargo: Cargo) -> void:
	if _wide == 0:
		_wide = TRUCK + WHEEL * truck.wheels.size() + PIECE * cargo.items.size() + GOAT * cargo.herd.size() + (MILK if cargo.milk else 0)
		_row.resize(_wide)
	elif _rows.size() >= LONGEST * _wide:
		_rows = _rows.slice(LONGEST / 2 * _wide)
		_cut += LONGEST / 2
	var at := truck.global_position
	var r := _row
	r[0] = at.x
	r[1] = at.y
	r[2] = truck.global_rotation.z
	r[3] = truck.pedal
	r[4] = truck.drive.rpm
	r[5] = truck.drive.gear
	r[6] = truck.airborne
	var k := TRUCK
	for w in truck.wheels:
		r[k] = w.drop
		r[k + 1] = w.angle
		r[k + 2] = w.slip
		r[k + 3] = 1.0 if w.touch else 0.0
		k += WHEEL
	for body in cargo.items:
		var to := body.global_transform
		var q := to.basis.get_rotation_quaternion()
		r[k] = to.origin.x
		r[k + 1] = to.origin.y
		r[k + 2] = to.origin.z
		r[k + 3] = q.x
		r[k + 4] = q.y
		r[k + 5] = q.z
		r[k + 6] = q.w
		k += PIECE
	for goat in cargo.herd:
		r[k] = goat.state
		r[k + 1] = goat.stride
		r[k + 2] = goat.pace
		r[k + 3] = goat.fear
		r[k + 4] = 1.0 if goat.standing else 0.0
		k += GOAT
	if cargo.milk:
		r[k] = cargo.milk.litres
		r[k + 1] = cargo.milk.over.x
		r[k + 2] = cargo.milk.over.y
		for i in Milk.CELLS:
			r[k + 3 + i] = cargo.milk.levels[i]
	_rows.append_array(r)


## A piece went this many seconds ago.
func lose(item: int, ago: float) -> void:
	losses.append([ticks() - ago * RATE, item])


func hear(name: String, level: float, pitch: float) -> void:
	sounds.append([ticks(), name, level, pitch])


func cue(name: String, force: float) -> void:
	cues.append([ticks(), name, force])


## The sounds after one place on the film, up to another one.
func heard(from: float, to: float) -> Array:
	return _between(sounds, from, to)


func felt(from: float, to: float) -> Array:
	return _between(cues, from, to)


static func _between(events: Array, from: float, to: float) -> Array:
	return events.filter(func(s: Array) -> bool: return s[0] > from and s[0] <= to).map(func(s: Array) -> Array: return s.slice(1))


## Puts the truck and its load where they were. They must be frozen, or physics will have its own opinion.
func put(tick: float, truck: Truck, cargo: Cargo) -> void:
	var last := _rows.size() / _wide - 1
	var at := clampf(tick - _cut, 0.0, last)
	var i := mini(int(at), maxi(last - 1, 0))
	var part := at - i
	var a := i * _wide
	var b := mini(i + 1, last) * _wide
	var mix := func(k: int) -> float: return lerpf(_rows[a + k], _rows[b + k], part)
	var near := a if part < 0.5 else b
	truck.global_transform = Transform3D(Basis(Vector3.BACK, lerp_angle(_rows[a + 2], _rows[b + 2], part)), Vector3(mix.call(0), mix.call(1), 0.0))
	truck.linear_velocity = Vector3(_rows[b] - _rows[a], _rows[b + 1] - _rows[a + 1], 0.0) * RATE
	truck.speed = truck.linear_velocity.dot(truck.global_basis.x)
	truck.pedal = mix.call(3)
	truck.drive.rpm = mix.call(4)
	truck.drive.gear = int(_rows[near + 5])
	truck.airborne = mix.call(6)
	var k := TRUCK
	for w in truck.wheels:
		w.drop = mix.call(k)
		w.angle = mix.call(k + 1)
		w.slip = mix.call(k + 2)
		w.touch = _rows[near + k + 3] > 0.5
		w.point = truck.global_transform * (w.at + Vector3.UP * (w.drop - Truck.RADIUS))
		k += WHEEL
	for body in cargo.items:
		var from := Vector3(_rows[a + k], _rows[a + k + 1], _rows[a + k + 2])
		var to := Vector3(_rows[b + k], _rows[b + k + 1], _rows[b + k + 2])
		var turn := Quaternion(_rows[a + k + 3], _rows[a + k + 4], _rows[a + k + 5], _rows[a + k + 6]).normalized()
		turn = turn.slerp(Quaternion(_rows[b + k + 3], _rows[b + k + 4], _rows[b + k + 5], _rows[b + k + 6]).normalized(), part)
		body.global_transform = Transform3D(Basis(turn), from.lerp(to, part))
		body.linear_velocity = (to - from) * RATE
		k += PIECE
	for goat in cargo.herd:
		goat.state = int(_rows[near + k])
		goat.stride = mix.call(k + 1)
		goat.pace = mix.call(k + 2)
		goat.fear = mix.call(k + 3)
		goat.standing = _rows[near + k + 4] > 0.5
		k += GOAT
	if cargo.milk:
		cargo.milk.litres = mix.call(k)
		cargo.milk.over = Vector2(mix.call(k + 1), mix.call(k + 2))
		for c in Milk.CELLS:
			cargo.milk.levels[c] = lerpf(_rows[a + k + 3 + c], _rows[b + k + 3 + c], part)


## What is worth seeing again: the crash at this tick, or else the two seconds in which most was lost.
## The film runs from "from" to "to", slowly between "start" and "stop"; "items" went in that time.
## Empty if there is nothing to show.
func moment(crash := -1.0) -> Dictionary:
	var gone := losses.filter(func(l: Array) -> bool: return l[0] >= _cut)
	gone.sort_custom(func(l: Array, m: Array) -> bool: return l[0] < m[0])
	var start := crash - CRASH * RATE
	var stop := crash + MARGIN * RATE
	var items := []
	if crash >= 0.0:
		items = gone.filter(func(l: Array) -> bool: return l[0] >= start and l[0] <= stop)
	else:
		for one: Array in gone:
			var with := gone.filter(func(l: Array) -> bool: return l[0] >= one[0] and l[0] <= one[0] + TOGETHER)
			# Of two equal ones the later is fresher in mind.
			if with.size() >= items.size():
				items = with
		if items.is_empty():
			return {}
		start = items[0][0] - MARGIN * RATE
		stop = items[-1][0] + MARGIN * RATE
	var end := ticks() - 1.0
	return {"from": clampf(start - BEFORE * RATE, _cut, end), "start": clampf(start, _cut, end), "stop": clampf(stop, _cut, end),
		"to": clampf(stop + AFTER * RATE, _cut, end), "items": items.map(func(l: Array) -> int: return l[1])}
