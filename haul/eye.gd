class_name Eye
extends Camera3D
## The camera: from the side like a cross-section of the hill, or behind the truck.

enum {SIDE, CHASE}

var truck: Truck
var ground: RouteGround
var mode := SIDE
var shake := 0.0

var _at := Vector3.ZERO
var _look := Vector3.ZERO
var _turn := 0.0
var _time := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.12
	far = 9000.0
	attributes = CameraAttributesPractical.new()


func snap() -> void:
	_turn = float(mode)
	var goal := _goal(truck.global_transform, truck.linear_velocity)
	_at = goal[0]
	_look = goal[1]
	_aim()


func _process(dt: float) -> void:
	if truck == null:
		return
	_time += dt
	shake = maxf(shake - dt * 2.2, 0.0)
	_turn = move_toward(_turn, float(mode), dt * 1.6)
	var goal := _goal(truck.get_global_transform_interpolated(), truck.linear_velocity)
	_at = _at.lerp(goal[0], 1.0 - exp(-dt * 7.0))
	_look = _look.lerp(goal[1], 1.0 - exp(-dt * 9.0))
	_aim()


func _goal(body: Transform3D, going: Vector3) -> Array:
	var at := body.origin
	var pace := clampf(going.x, -6.0, 14.0)
	var side_at := at + Vector3(0.2 + pace * 0.16, 2.7 + pace * 0.03, 12.6 + maxf(pace, 0.0) * 0.18)
	var side_look := at + Vector3(1.0 + pace * 0.24, 2.05, 0.0)
	var chase_at := at + Vector3(-9.2, 3.9, 2.6)
	var chase_look := at + Vector3(5.0, 1.0 + clampf(going.y * 0.12, -0.8, 0.8), -0.2)
	chase_at.y = maxf(chase_at.y, ground.road.soft(chase_at.x) + 1.7)
	var k := smoothstep(0.0, 1.0, _turn)
	var from := side_at.lerp(chase_at, k)
	# Swing round the truck rather than through it.
	from += Vector3(-2.0, 0.6, 3.0) * sin(k * PI)
	return [from, side_look.lerp(chase_look, k)]


func _aim() -> void:
	var floor_ := ground.height(_at.x, _at.z) + 0.9
	var at := Vector3(_at.x, maxf(_at.y, floor_), _at.z)
	var jolt := shake * shake
	at += Vector3(sin(_time * 47.0), sin(_time * 61.0 + 1.0), 0.0) * jolt * 0.10
	fov = lerpf(37.0, 52.0, smoothstep(0.0, 1.0, _turn))
	look_at_from_position(at, _look)
	rotate_object_local(Vector3.BACK, sin(_time * 39.0) * jolt * 0.010)


func jolt(force: float) -> void:
	shake = maxf(shake, force)
