class_name Milk
extends Node3D
## An open round vat of milk, bolted to the bed. The milk is a row of columns along the truck, each as
## wide as the vat is there. Gravity evens them out, every push of the truck tilts them, and what
## stands above the rim runs over it.

const FULL := 900.0
## Inside of the vat, in metres, and how much it weighs empty.
const RADIUS := 0.80
const RIM := 0.92
const IRON := 90.0
## Middle of its floor, in the truck's own space.
const SPOT := Vector3(-0.92, 1.28, 0.0)
const CELLS := 40
const CELL := RADIUS * 2.0 / CELLS
## How fast the waves die down, per second.
const CALM := 1.6
## A landing harder than this many m/s2 drives the milk outwards, up the walls.
const HARD := 20.0
const THROW := 2.4
## How much of what stands above the rim runs over it.
const OVER := 1.7
## Milk that floats up in the air this far, in metres, is over the rim.
const LEAP := 0.3
## A crash throws out this share of the milk for every m/s it tosses the load, within SPLASH_TIME seconds.
const SPLASH := 0.08
const SPLASH_TIME := 0.25
## The pull is felt over this many seconds, or every rattle of the wheels would raise a wave.
const BLINK := 0.025

## How high the milk stands in every column, from the back of the vat to the front.
var levels := PackedFloat32Array()
var litres := FULL
## Litres that run over the rim every second: at the back, at the front.
var over := Vector2.ZERO

## How fast it flows from each column into the next, and how wide the vat is there and in the middle of a column.
var _flow := PackedFloat32Array()
var _wide := PackedFloat32Array()
var _gate := PackedFloat32Array()
var _edge := PackedFloat32Array()
var _was := Vector3.INF
var _pull := Vector2(0.0, -9.8)
var _drift := 0.0
## How far the milk has floated up from the floor of the vat, and how fast it rises.
var _afloat := 0.0
var _rising := 0.0
var _weighed := 0.0
## The share of the milk that is still to fly out, and what goes every second.
var _splash := 0.0
var _pace := 0.0


func _init() -> void:
	levels.resize(CELLS)
	_flow.resize(CELLS + 1)
	_gate.resize(CELLS + 1)
	_wide.resize(CELLS)
	_edge.resize(CELLS)
	for i in CELLS + 1:
		_gate[i] = _chord(i * CELL - RADIUS)
	var area := 0.0
	for i in CELLS:
		_wide[i] = _chord((i + 0.5) * CELL - RADIUS)
		_edge[i] = 2.0 * sqrt(CELL * CELL + pow((_gate[i + 1] - _gate[i]) * 0.5, 2.0))
		area += _wide[i] * CELL
	levels.fill(FULL / 1000.0 / area)


static func _chord(x: float) -> float:
	return 2.0 * sqrt(maxf(RADIUS * RADIUS - x * x, 0.0))


## Height of the milk at a place from -1 at the back to 1 at the front.
func level(place: float) -> float:
	var at := clampf((place + 1.0) * 0.5 * CELLS - 0.5, 0.0, CELLS - 1.001)
	return lerpf(levels[int(at)], levels[int(at) + 1], at - int(at))


## Litres in the columns.
func held() -> float:
	var sum := 0.0
	for i in CELLS:
		sum += levels[i] * _wide[i]
	return sum * CELL * 1000.0


## How far the middle of the milk is ahead of the middle of the vat.
func lean() -> float:
	var sum := 0.0
	var all := 0.0
	for i in CELLS:
		var part := levels[i] * _wide[i]
		sum += part * ((i + 0.5) * CELL - RADIUS)
		all += part
	return sum / all if all > 0.0 else 0.0


## Moves the milk on. The pull is what it feels in the truck: gravity, less what the truck does.
func step(pull: Vector2, dt: float) -> void:
	var down := clampf(-pull.y, 0.0, 90.0)
	over = Vector2.ZERO
	if pull.y > 1.0:
		_rising += pull.y * dt
		_afloat += _rising * dt
		if _afloat > LEAP:
			_pour_out(dt)
		return
	_afloat = 0.0
	_rising = 0.0
	# Heavy milk makes fast waves, which want small steps.
	var turns := ceili(sqrt(down * RIM) * dt / CELL * 2.0 + dt / 0.0084)
	var tick := dt / turns
	for turn in turns:
		_wave(pull.x, down, tick)
	over /= dt


func _wave(push: float, down: float, dt: float) -> void:
	var most := CELL / dt * 0.45
	var throw := maxf(down - HARD, 0.0) * THROW
	var before := _flow.duplicate()
	for i in range(1, CELLS):
		var u := before[i]
		var bend := u * ((u - before[i - 1]) if u > 0.0 else (before[i + 1] - u)) / CELL
		u += (push - down * (levels[i] - levels[i - 1]) / CELL - bend + throw * (i * CELL / RADIUS - 1.0)) * dt
		_flow[i] = clampf(u * (1.0 - CALM * dt), -most, most)
	for i in range(1, CELLS):
		var u := _flow[i]
		var from := i - 1 if u > 0.0 else i
		# Never more than half of what is there: the other half may go the other way.
		var much := clampf(u * _gate[i] * levels[from] * dt, -levels[from] * _wide[from] * CELL * 0.5, levels[from] * _wide[from] * CELL * 0.5)
		levels[i - 1] -= much / (_wide[i - 1] * CELL)
		levels[i] += much / (_wide[i] * CELL)
	var hurry := OVER * sqrt(down / 9.8) * dt
	for i in CELLS:
		var above := levels[i] - RIM
		if above <= 0.0:
			continue
		var gone := minf(hurry * pow(above, 1.5) * _edge[i], above * _wide[i] * CELL * 0.6)
		levels[i] -= gone / (_wide[i] * CELL)
		_lose(gone * 1000.0, i >= CELLS / 2)


## Upside down, or thrown up out of the vat.
func _pour_out(dt: float) -> void:
	var share := 1.0 - exp(-dt * 5.0)
	for i in CELLS:
		var gone := levels[i] * share
		levels[i] -= gone
		_lose(gone * _wide[i] * CELL * 1000.0, i >= CELLS / 2)
	over /= dt


## The truck has crashed, and tosses its load by this many m/s.
func crash(toss: float) -> void:
	_splash = minf(_splash + toss * SPLASH, 0.8)
	_pace = _splash / SPLASH_TIME


func _fly_out(dt: float) -> void:
	var share := minf(_pace * dt, _splash)
	_splash -= share
	var usual := over
	over = Vector2.ZERO
	for i in CELLS:
		var gone := levels[i] * share
		levels[i] -= gone
		_lose(gone * _wide[i] * CELL * 1000.0, i >= CELLS / 2)
	over = usual + over / dt


func _lose(much: float, front: bool) -> void:
	litres = maxf(litres - much, 0.0)
	if front:
		over.y += much
	else:
		over.x += much


## Feels what the truck does, moves the milk, and lets the truck feel it in turn.
func ride(truck: Truck, dt: float) -> void:
	var middle := truck.global_transform * truck.center_of_mass
	var here := truck.global_transform * (SPOT + Vector3.UP * 0.25)
	var going := truck.linear_velocity + truck.angular_velocity.cross(here - middle)
	if _was == Vector3.INF:
		_was = going
	var feel := truck.global_basis.inverse() * (Vector3.DOWN * 9.8 - (going - _was) / dt)
	_was = going
	_pull += (Vector2(feel.x, feel.y) - _pull) * (1.0 - exp(-dt / BLINK))
	var before := _drift
	step(_pull, dt)
	if _splash > 0.0:
		_fly_out(dt)
	if absf(litres - _weighed) > 8.0:
		_weigh(truck)
	_drift = 0.0
	for i in range(1, CELLS):
		_drift += _flow[i] * _gate[i] * (levels[i - 1] + levels[i]) * 0.5
	_drift *= CELL * 1000.0
	var shove := clampf((before - _drift) / dt, -9000.0, 9000.0)
	truck.apply_force(truck.global_basis.x * shove, here - truck.global_position)
	truck.apply_torque(Vector3(0.0, 0.0, -litres * clampf(-_pull.y, 0.0, 30.0) * lean()))


## Adds the vat and what is left in it to the truck.
func _weigh(truck: Truck) -> void:
	_weighed = litres
	var more := IRON + litres
	var middle := SPOT + Vector3.UP * (0.10 + 0.22 * litres / FULL)
	truck.mass = Truck.WEIGHT + more
	var off := (middle - Truck.MIDDLE) * (more / truck.mass)
	truck.center_of_mass = Truck.MIDDLE + off
	var arm := middle - Truck.MIDDLE
	var turn := more * Truck.WEIGHT / truck.mass * (arm.x * arm.x + arm.y * arm.y)
	truck.inertia = Truck.INERTIA + Vector3(more * 0.3, turn, turn)
