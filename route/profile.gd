class_name RouteProfile
extends RefCounted
## The road seen from the side: its height for every metre of a haul.
## A haul is a list of sections. Each one starts and ends level, so any order joins smoothly.

const STEP := 0.1

var length := 0.0
## Spans crossed by a bridge, as (from, to).
var gaps: Array[Vector2] = []

var _road := PackedFloat32Array()
var _bed := PackedFloat32Array()
var _soft := PackedFloat32Array()


func _init(sections: Array, seed_: int, rough: float) -> void:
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
		if s.kind == "gap":
			gaps.append(Vector2(from, to))
		while i < count and i * STEP <= to + 0.0001:
			var x := i * STEP
			var t := clampf((x - from) / s.len, 0.0, 1.0)
			var grit := noise.get_noise_1d(x) * rough * smoothstep(14.0, 24.0, x) * smoothstep(0.0, 18.0, length - x)
			var y := base + _shape(s, t)
			if s.kind == "gap":
				_road[i] = y
				_bed[i] = y - s.depth * smoothstep(0.0, 0.3, t) * smoothstep(0.0, 0.3, 1.0 - t)
			else:
				_road[i] = y + grit
				_bed[i] = y + grit
			i += 1
		base += _shape(s, 1.0)
		from = to
	_soften()


static func _ease(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func _shape(s: Dictionary, t: float) -> float:
	match s.kind:
		"run", "gap":
			return s.get("rise", 0.0) * _ease(t)
		"whoops":
			# Even bumps, faded in and out by a slight taper.
			return s.amp * 0.5 * (1.0 - cos(TAU * s.n * t)) + s.get("rise", 0.0) * _ease(t)
		"hollow":
			return -s.amp * 0.5 * (1.0 - cos(TAU * t)) + s.get("rise", 0.0) * _ease(t)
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


func slope(x: float) -> float:
	return (height(x + 0.4) - height(x - 0.4)) / 0.8


func peak(from: float, to: float) -> float:
	var best := -INF
	for i in range(int(from / STEP), int(to / STEP)):
		best = maxf(best, _road[i])
	return best
