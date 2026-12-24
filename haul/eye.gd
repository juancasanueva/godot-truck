class_name Eye
extends Camera3D
## The camera: from the side like a cross-section of the hill, behind the truck, or a slow look at it
## for the menu and the end of a haul. For the film of a spill it stands where it is told to.

enum {SIDE, CHASE, SHOW, END, FILM}

const FOVS := [37.0, 52.0, 36.0, 36.0]

var truck: Truck
var ground: RouteGround
var mode := SIDE
var shake := 0.0
## For the film: where to stand and look, seen from the truck, and the field of view.
var shot := [Vector3(-6.0, 2.1, 7.2), Vector3.ZERO, 46.0]

var _at := Vector3.ZERO
var _look := Vector3.ZERO
var _from := [Vector3.ZERO, Vector3.ZERO, 37.0]
var _last := SIDE
var _mix := 1.0
var _time := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.12
	far = 9000.0


## Jumps to where the camera belongs, without gliding there.
func snap() -> void:
	_mix = 1.0
	_last = mode
	var at := truck.global_position
	var goal := _pose(mode, truck.linear_velocity)
	_at = at + goal[0]
	_look = at + goal[1]
	fov = goal[2]
	_aim()


func _process(dt: float) -> void:
	if truck == null:
		return
	_time += dt
	shake = maxf(shake - dt * 2.2, 0.0)
	var at := truck.get_global_transform_interpolated().origin
	if mode != _last:
		_last = mode
		_from = [_at - at, _look - at, fov]
		_mix = 0.0
	_mix = minf(_mix + dt / 1.1, 1.0)
	var goal := _pose(mode, truck.linear_velocity)
	if _mix < 1.0:
		var k := _mix * _mix * (3.0 - 2.0 * _mix)
		# Swing round the truck rather than through it.
		_at = at + (_from[0] as Vector3).lerp(goal[0], k) + Vector3(0.0, 0.5, 2.4) * sin(k * PI)
		_look = at + (_from[1] as Vector3).lerp(goal[1], k)
		fov = lerpf(_from[2], goal[2], k)
	else:
		_at = _at.lerp(at + goal[0], 1.0 - exp(-dt * 7.0))
		_look = _look.lerp(at + goal[1], 1.0 - exp(-dt * 9.0))
		fov = goal[2]
	_aim()


## Where the camera stands and looks, both seen from the truck, and its field of view.
func _pose(which: int, going: Vector3) -> Array:
	var pace := clampf(going.x, -6.0, 14.0)
	match which:
		FILM:
			return shot
		CHASE:
			return [Vector3(-9.2, 3.9, 2.6), Vector3(5.0, 1.0 + clampf(going.y * 0.12, -0.8, 0.8), -0.2), FOVS[CHASE]]
		SHOW:
			var a := sin(_time * 0.11) * 0.16
			return [Vector3(5.6, 0.0, 9.3).rotated(Vector3.UP, a) + Vector3(0.0, 1.75 + sin(_time * 0.07) * 0.2, 0.0), Vector3(-2.35, 1.75, 0.0), FOVS[SHOW]]
		END:
			var b := sin(_time * 0.09) * 0.10
			return [Vector3(4.6, 0.0, 14.4).rotated(Vector3.UP, b) + Vector3(0.0, 2.5, 0.0), Vector3(0.45, 1.95, 0.0), FOVS[END]]
	return [Vector3(0.2 + pace * 0.16, 2.7 + pace * 0.03, 12.6 + maxf(pace, 0.0) * 0.18), Vector3(1.0 + pace * 0.24, 2.05, 0.0), FOVS[SIDE]]


func _aim() -> void:
	var at := Vector3(_at.x, maxf(_at.y, ground.height(_at.x, _at.z) + 0.9), _at.z)
	var jolt_ := shake * shake
	at += Vector3(sin(_time * 47.0), sin(_time * 61.0 + 1.0), 0.0) * jolt_ * 0.10
	look_at_from_position(at, _look)
	rotate_object_local(Vector3.BACK, sin(_time * 39.0) * jolt_ * 0.010)


func jolt(force: float) -> void:
	shake = maxf(shake, force)
