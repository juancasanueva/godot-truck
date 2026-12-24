class_name Cow
extends AnimatableBody3D
## A cow on the road. She stands there until she has a reason to go, and then takes her time.
## Where she is depends only on how long ago she set out, so that a replay finds her in the right place.

## A layer of her own: the wheels of the truck never roll over it, but truck and load bump into it.
const LAYER := 8
const PACE := 1.35
## Seconds before she lifts her head, and before she has turned to where she goes.
const WAKE := 0.4
const TURN := 1.5
const STEP := 1.0 / 30.0
## As far from the middle of the road as this, she is out of the way.
const CLEAR := 2.3

## The tick at which she set out, or INF.
var went := INF
var spot := Vector2.ZERO
var view: CowView

var _path: Array[Vector4] = []
var _strides := PackedFloat32Array()
var _ground: RouteGround
var _heading := 0.0


func _init(number: int, at: float, ground: RouteGround, dressed: bool) -> void:
	_ground = ground
	var luck := RandomNumberGenerator.new()
	luck.seed = 400 + number * 31 + int(at)
	spot = Vector2(at, luck.randf_range(-0.35, 0.35))
	# Most look at what comes along the road.
	_heading = PI + luck.randf_range(-0.55, 0.55) if luck.randf() < 0.7 else luck.randf_range(-0.6, 0.6)
	sync_to_physics = false
	collision_layer = LAYER
	collision_mask = 2 | 4
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.0, 0.6)
	var holder := CollisionShape3D.new()
	holder.shape = box
	holder.position = Vector3(0.1, 0.92, 0.0)
	add_child(holder)
	_plan(luck)
	if dressed:
		view = CowView.new(number)
		add_child(view)
	place(0.0)


## Works out her way off the road beforehand: (x, z, heading, pace) for every thirtieth of a second.
func _plan(luck: RandomNumberGenerator) -> void:
	var x := spot.x
	var z := spot.y
	var goal := -luck.randf_range(6.0, 9.0)
	var drift := luck.randf_range(-0.35, 0.35)
	var walked := 0.0
	var way := PI / 2.0 - drift
	for i in int(14.0 / STEP):
		var t := i * STEP
		var pace := PACE * smoothstep(WAKE + 0.7, WAKE + 1.3, t) * smoothstep(goal, goal + 1.2, z)
		var heading := lerp_angle(_heading, way, smoothstep(WAKE, WAKE + TURN, t))
		x += cos(way) * pace * STEP
		z -= sin(way) * pace * STEP
		var steps := maxf(pace, 0.7 * smoothstep(WAKE, WAKE + 0.3, t) * smoothstep(WAKE + TURN, WAKE + TURN - 0.3, t))
		walked += steps * STEP
		_path.append(Vector4(x, z, heading, steps))
		_strides.append(walked)


## Stands or walks where she is at this tick.
func place(tick: float) -> void:
	var t := maxf(tick - went, 0.0) / Reel.RATE if went < INF else 0.0
	var f := clampf(t / STEP, 0.0, _path.size() - 1.001)
	var i := int(f)
	var a := _path[i]
	var b := _path[i + 1]
	var x := lerpf(a.x, b.x, f - i)
	var z := lerpf(a.y, b.y, f - i)
	var turn := lerp_angle(a.z, b.z, f - i)
	var nose := Vector3(cos(turn), 0.0, -sin(turn))
	var rise := _ground.height(x + nose.x * 0.7, z + nose.z * 0.7) - _ground.height(x - nose.x * 0.7, z - nose.z * 0.7)
	var basis_ := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, atan2(rise, 1.4))
	transform = Transform3D(basis_, Vector3(x, minf(_ground.height(x, z) + 0.01, (_ground.height(x + nose.x * 0.6, z + nose.z * 0.6) + _ground.height(x - nose.x * 0.6, z - nose.z * 0.6)) * 0.5 + 0.02), z))
	if view:
		view.stride = lerpf(_strides[i], _strides[i + 1], f - i)
		view.pace = a.w if t > 0.0 else 0.0
		view.grazing = smoothstep(7.5, 9.0, t)


func blocks() -> bool:
	return position.z > -CLEAR


func gone() -> bool:
	return went < INF
