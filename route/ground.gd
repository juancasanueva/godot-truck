class_name RouteGround
extends RefCounted
## The land around the road, as a height for any (x, z). The road runs along x at z = 0.
## Positive z is the side the camera looks from, and falls away so it never hides the truck.

const HALF := 1.95
const RUT := 0.86
const REACH := 74.0

var road: RouteProfile
var look: String

var _fine := FastNoiseLite.new()
var _mid := FastNoiseLite.new()
var _broad := FastNoiseLite.new()


func _init(profile: RouteProfile, seed_: int, look_: String) -> void:
	road = profile
	look = look_
	for setup: Array in [[_fine, 1.7, 3], [_mid, 0.21, 3], [_broad, 0.024, 2]]:
		var noise: FastNoiseLite = setup[0]
		noise.seed = seed_ + int(setup[1] * 100.0)
		noise.frequency = setup[1]
		noise.fractal_octaves = setup[2]


func height(x: float, z: float) -> float:
	var a := absf(z)
	var bed := road.bed(x)
	var cut := road.height(x) - bed
	var ruts := exp(-pow((a - RUT) / 0.24, 2.0))
	var way := bed + 0.03 - ruts * 0.075 - 0.03 * a * a / (HALF * HALF)
	way += _fine.get_noise_2d(x, z) * (0.028 + 0.05 * smoothstep(1.2, HALF, a))
	if a < HALF:
		return way
	# A loose berm, or a bank left by the snow plough, then the shoulder blends into the meadow.
	way += (0.34 if look == "winter" else 0.13) * exp(-pow((a - HALF - 0.35) / 0.33, 2.0)) * (0.6 + _mid.get_noise_2d(x * 3.0, z))
	var off := smoothstep(HALF + 0.3, HALF + (4.4 if z > 0.0 else 5.6), a)
	var land := road.soft(x) - cut * smoothstep(60.0, 14.0, a) + _land(x, z, a)
	if z < 0.0 and x > road.length - 60.0:
		land = lerpf(land, road.soft(x) - 0.08 + 0.012 * a, _square(x, a))
	# The outer edge sinks to the apron of the mountains.
	land = lerpf(land, road.soft(x) - 1.6, smoothstep(44.0, REACH - 3.0, a))
	return lerpf(way, land, off) + _fine.get_noise_2d(x, z) * 0.05


## The village behind the end of the road stands on level ground.
func _square(x: float, a: float) -> float:
	return smoothstep(road.length - 60.0, road.length - 48.0, x) * smoothstep(road.length + 62.0, road.length + 44.0, x) * smoothstep(3.6, 6.0, a) * smoothstep(48.0, 36.0, a)


func _land(x: float, z: float, a: float) -> float:
	var d := a - HALF
	var bumps := _mid.get_noise_2d(x, z) * 0.55 * smoothstep(0.0, 6.0, d)
	var swell := _broad.get_noise_2d(x, z)
	if z > 0.0:
		return -0.13 * d + bumps * 0.7 + swell * 2.0 * smoothstep(6.0, 40.0, d) - 0.05 * maxf(d - 14.0, 0.0)
	match look:
		"forest":
			return 0.02 * d + 0.0022 * d * d + bumps * 1.3 + swell * 3.4 * smoothstep(3.0, 30.0, d)
		"scree":
			return 0.06 * d + 0.0032 * d * d + bumps * 2.0 + swell * 4.2 * smoothstep(3.0, 26.0, d)
	return -0.015 * d + bumps + swell * 3.2 * smoothstep(5.0, 34.0, d)


func normal(x: float, z: float, reach := 0.35) -> Vector3:
	return Vector3(height(x - reach, z) - height(x + reach, z), 2.0 * reach,
		height(x, z - reach) - height(x, z + reach)).normalized()


## How bare the ground is: 1 on the road, 0 in the meadow.
func bare(x: float, z: float) -> float:
	var a := absf(z) + _mid.get_noise_2d(x * 2.0, z * 2.0) * 0.8
	var crown := 0.35 * exp(-pow(z / 0.3, 2.0))
	return clampf(1.0 - smoothstep(HALF - 0.1, HALF + 1.0, a) - crown * (0.5 + _mid.get_noise_2d(x, 9.0)), 0.0, 1.0)


## Old snow lies in patches towards the top of the pass, never on the road itself. In winter it covers everything.
func snow(x: float, z: float) -> float:
	if look == "winter":
		# Deep everywhere, pressed thin on the road and worn through in the ruts.
		var a := absf(z)
		var worn := 0.34 + 0.30 * exp(-pow((a - RUT) / 0.30, 2.0)) - 0.34 * _mid.get_noise_2d(x * 0.9 + 12.0, z * 1.6)
		return clampf(1.0 - worn * smoothstep(HALF + 0.25, HALF - 0.35, a), 0.0, 1.0)
	if look != "scree":
		return 0.0
	var climb := smoothstep(0.12, 0.75, x / road.length)
	var lie := _mid.get_noise_2d(x * 0.42 - 31.0, z * 0.62) + _broad.get_noise_2d(x * 1.7, z * 1.7 + 80.0) * 0.8
	return smoothstep(0.34, 0.44, lie + climb * 0.42) * smoothstep(HALF + 0.35, HALF + 1.3, absf(z))


func patch(x: float, z: float) -> float:
	return _mid.get_noise_2d(x * 0.6 + 70.0, z * 0.6)
