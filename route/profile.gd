class_name RouteProfile
extends RefCounted
## The road seen from the side: its height for every metre of a haul.
## A haul is a list of sections. Each one starts and ends level, so any order joins smoothly.

const STEP := 0.1
const ICE_GRIP := 0.30
const MUD_GRIP := 0.52
## How far ahead of a danger its sign stands.
const WARNING := 16.0

var length := 0.0
## Spans crossed by a bridge, as (from, to).
var gaps: Array[Vector2] = []
## Where the deck of a bridge is missing.
var holes: Array[Vector2] = []
var ice: Array[Vector2] = []
var mud: Array[Vector2] = []
## Bridges on which the wind comes in gusts, as (from, to, how strong).
var winds: Array[Vector3] = []
## Where a log lies across the road, as (x, how far it stands above the ground).
var logs := PackedVector2Array()
## What a driver should be told about, as {kind, at, sign, and for a jump the least speed in km/h}.
var dangers: Array[Dictionary] = []

var _road := PackedFloat32Array()
var _bed := PackedFloat32Array()
var _soft := PackedFloat32Array()
var _grip := 1.0


static func of(haul: Dictionary) -> RouteProfile:
	var road := RouteProfile.new(haul.sections, haul.seed, haul.rough, haul.get("grip", 1.0))
	road._meet(haul.get("cows", []))
	return road


func _init(sections: Array, seed_: int, rough: float, grip_ := 1.0) -> void:
	_grip = grip_
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.16
	noise.fractal_octaves = 3
	for s: Dictionary in sections:
		length += s.len
	var count := int(ceilf(length / STEP)) + 1
	_road.resize(count)
	_bed.resize(count)
	var from := 0.0
	var base := 0.0
	var i := 0
	for s: Dictionary in sections:
		var to: float = from + s.len
		var bridge: bool = s.kind == "gap" or s.kind == "jump"
		if bridge:
			gaps.append(Vector2(from, to))
		_note(s, from)
		while i < count and i * STEP <= to + 0.0001:
			var x := i * STEP
			var t := clampf((x - from) / s.len, 0.0, 1.0)
			var grit := noise.get_noise_1d(x) * rough * smoothstep(14.0, 24.0, x) * smoothstep(0.0, 18.0, length - x)
			var y := base + _shape(s, t)
			if bridge:
				_road[i] = y
				_bed[i] = y - s.depth * smoothstep(0.0, 0.3, t) * smoothstep(0.0, 0.3, 1.0 - t)
			else:
				_road[i] = y + grit
				_bed[i] = y + grit
			i += 1
		base += _shape(s, 1.0)
		from = to
	_soften()


## Remembers the dangers of a section, and which of them deserve a sign.
func _note(s: Dictionary, from: float) -> void:
	var kind: String = s.kind
	var at := from
	var speed := 0
	match kind:
		"jump":
			holes.append(Vector2(from + _brink(s), from + _brink(s) + s.hole))
			at = holes[-1].x
			speed = ceili(leap(holes[-1]) * 3.6 / 5.0) * 5
		"ice":
			ice.append(Vector2(from, from + s.len))
		"mud":
			mud.append(Vector2(from, from + s.len))
		"logs":
			for i: int in s.n:
				logs.append(Vector2(from + s.len * (i + 0.5) / s.n, s.get("up", 0.15)))
		"gap":
			if s.has("wind"):
				winds.append(Vector3(from, from + s.len, s.wind))
				dangers.append({"kind": "wind", "at": from, "speed": 0, "sign": maxf(from - WARNING - (9.0 if s.has("sag") else 0.0), 4.0)})
			if not s.has("sag"):
				return
			kind = "sag"
		_:
			return
	dangers.append({"kind": kind, "at": at, "speed": speed, "sign": maxf(at - WARNING - (_brink(s) * 0.5 if kind == "jump" else 0.0), 4.0)})


## One sign for cows that stand together.
func _meet(cows: Array) -> void:
	var last := -INF
	for x: float in cows:
		if x - last > 20.0:
			dangers.append({"kind": "cow", "at": x, "speed": 0, "sign": maxf(x - WARNING - 6.0, 4.0)})
		else:
			dangers[-1].at = x
		last = x
	dangers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sign < b.sign)


## Metres from the start of a broken bridge to its hole.
static func _brink(s: Dictionary) -> float:
	return (s.len - s.hole) * 0.5


static func _ease(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func _shape(s: Dictionary, t: float) -> float:
	match s.kind:
		"run", "logs", "ice", "mud":
			return s.get("rise", 0.0) * _ease(t)
		"gap":
			return s.get("rise", 0.0) * _ease(t) - s.get("sag", 0.0) * 0.5 * (1.0 - cos(TAU * t))
		"jump":
			# The near half bends up to a lip, the far half lies level.
			var x: float = t * s.len
			var brink := _brink(s)
			if x <= brink:
				return s.lip * pow(x / brink, 2.0)
			return lerpf(s.lip, s.get("rise", 0.0), clampf((x - brink) / s.hole, 0.0, 1.0))
		"whoops":
			# Even bumps, faded in and out by a slight taper.
			return s.amp * 0.5 * (1.0 - cos(TAU * s.n * t)) + s.get("rise", 0.0) * _ease(t)
		"hollow":
			return -s.amp * 0.5 * (1.0 - cos(TAU * t)) + s.get("rise", 0.0) * _ease(t)
		"hill":
			# Over a round top, a little steeper on the way up than on the way down.
			var top: float = s.get("top", 0.46)
			if t < top:
				return s.amp * 0.5 * (1.0 - cos(PI * t / top))
			return lerpf(s.get("rise", 0.0), s.amp, 0.5 * (1.0 + cos(PI * (t - top) / (1.0 - top))))
		"kicker":
			# A ramp with a lip at 42 %, then a longer landing slope.
			var up := pow(clampf(t / 0.42, 0.0, 1.0), 1.7)
			return s.amp * up - (s.amp + s.drop) * _ease(clampf((t - 0.38) / 0.62, 0.0, 1.0))
		"steps":
			var at: float = t * s.n
			var tread := floorf(minf(at, s.n - 0.0001))
			return s.rise * (tread + _ease(clampf((at - tread - 0.3) / 0.4, 0.0, 1.0))) / s.n
	push_error("unknown section " + str(s.kind))
	return 0.0


## The lie of the land without the bumps, for the meadows beside the road.
func _soften() -> void:
	_soft = _road.duplicate()
	var reach := int(3.0 / STEP)
	for turn in 3:
		var sums := PackedFloat64Array()
		sums.resize(_soft.size() + 1)
		for i in _soft.size():
			sums[i + 1] = sums[i] + _soft[i]
		for i in _soft.size():
			var a := maxi(i - reach, 0)
			var b := mini(i + reach, _soft.size() - 1)
			_soft[i] = (sums[b + 1] - sums[a]) / (b + 1 - a)


func _at(row: PackedFloat32Array, x: float) -> float:
	var f := clampf(x / STEP, 0.0, row.size() - 1.001)
	var i := int(f)
	return lerpf(row[i], row[i + 1], f - i)


## Height of the driving surface, bridges included.
func height(x: float) -> float:
	return _at(_road, x)


## Height of the ground, which drops away under bridges.
func bed(x: float) -> float:
	return _at(_bed, x)


func soft(x: float) -> float:
	return _at(_soft, x)


## How much hold the surface gives, where 1 is dry gravel.
func grip(x: float) -> float:
	var hold := _grip
	for run in ice:
		hold = lerpf(hold, ICE_GRIP, smoothstep(run.x, run.x + 2.0, x) * smoothstep(run.y, run.y - 2.0, x))
	return lerpf(hold, MUD_GRIP, mire(x))


## How deep the wheels sink in, from 0 to 1.
func mire(x: float) -> float:
	for run in mud:
		if x > run.x and x < run.y:
			return smoothstep(run.x, run.x + 2.0, x) * smoothstep(run.y, run.y - 2.0, x)
	return 0.0


## The speed that carries a truck over a hole with a little to spare, in metres per second.
static func leap(hole: Vector2) -> float:
	return 5.2 + 0.72 * (hole.y - hole.x)


## Whether the deck is missing here.
func broken(x: float) -> bool:
	for hole in holes:
		if x > hole.x and x < hole.y:
			return true
	return false


func slope(x: float) -> float:
	return (height(x + 0.4) - height(x - 0.4)) / 0.8


func peak(from: float, to: float) -> float:
	var best := -INF
	for i in range(int(from / STEP), int(to / STEP)):
		best = maxf(best, _road[i])
	return best
