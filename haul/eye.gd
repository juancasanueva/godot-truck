class_name Eye
extends Camera3D
## The camera: from the side like a cross-section of the hill, behind the truck, or a slow look at it
## for the menu and the end of a haul. For the film of a spill it stands where it is told to.

enum {SIDE, CHASE, SHOW, END, FILM}

const FOVS := [37.0, 52.0, 36.0, 36.0]
## The shape of screen that the pictures are made for.
const USUAL := 16.0 / 9.0

var truck: Truck
var ground: RouteGround
var mode := SIDE
## Whether the picture stays still, whatever the truck goes through.
var steady := false
## Whether a screen that is less wide than most still shows as much of the road, and more sky and grass instead.
var generous := false
## How much further up the road is on the screen than usual, as a share of its height, while driving.
var raised := 0.0
## For the film: where to stand and look, seen from the truck, and the field of view.
var shot := [Vector3(-6.0, 2.1, 7.2), Vector3.ZERO, 46.0]

var _at := Vector3.ZERO
var _look := Vector3.ZERO
## The field of view on a screen of the usual shape.
var _angle := 37.0
var _from := [Vector3.ZERO, Vector3.ZERO, 37.0]
var _up := 0.0
var _last := SIDE
var _mix := 1.0
var _time := 0.0
## A knock throws the camera down like a weight on a spring, and makes it tremble.
var _throw := 0.0
var _throw_speed := 0.0
var _shake := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.12
	far = 9000.0


## Jumps to where the camera belongs, without gliding there.
func snap() -> void:
	_mix = 1.0
	_last = mode
	_throw = 0.0
	_throw_speed = 0.0
	_shake = 0.0
	var at := truck.global_position
	var goal := _pose(mode, truck.linear_velocity)
	_at = at + goal[0]
	_look = at + goal[1]
	_angle = goal[2]
	_up = _rise()
	_aim()


func _rise() -> float:
	return raised if mode == SIDE else 0.0


func _process(dt: float) -> void:
	if truck == null:
		return
	_time += dt
	_shake = maxf(_shake - dt * 2.0, 0.0)
	# In steps, so that a slow picture does not make the spring fly apart.
	for i in ceili(dt * 120.0):
		var step := dt / ceilf(dt * 120.0)
		_throw_speed -= (_throw * 420.0 + _throw_speed * 15.0) * step
		_throw += _throw_speed * step
	var at := truck.get_global_transform_interpolated().origin
	if mode != _last:
		_last = mode
		_from = [_at - at, _look - at, _angle]
		_mix = 0.0
	_mix = minf(_mix + dt / 1.1, 1.0)
	var goal := _pose(mode, truck.linear_velocity)
	if _mix < 1.0:
		var k := _mix * _mix * (3.0 - 2.0 * _mix)
		# Swing round the truck rather than through it.
		_at = at + (_from[0] as Vector3).lerp(goal[0], k) + Vector3(0.0, 0.5, 2.4) * sin(k * PI)
		_look = at + (_from[1] as Vector3).lerp(goal[1], k)
		_angle = lerpf(_from[2], goal[2], k)
	else:
		_at = _at.lerp(at + goal[0], 1.0 - exp(-dt * 7.0))
		_look = _look.lerp(at + goal[1], 1.0 - exp(-dt * 9.0))
		_angle = goal[2]
	_up = lerpf(_up, _rise(), 1.0 - exp(-dt * 4.0))
	_aim()


## Where the camera stands and looks, both seen from the truck, and its field of view.
func _pose(which: int, going: Vector3) -> Array:
	var pace := clampf(going.x, -6.0, 16.0)
	var fast := maxf(pace, 0.0) * maxf(pace, 0.0)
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
	# Further off the faster it goes, to see where a flight will end, and a little ahead of the ups and
	# downs, because the camera comes after the truck.
	var lead := clampf(going.y, -8.0, 6.0) * 0.09
	return [Vector3(0.2 + pace * 0.16 + fast * 0.008, 2.7 + fast * 0.006 + lead, 12.6 + fast * 0.038), Vector3(1.0 + pace * 0.24 + fast * 0.012, 2.05 + lead, 0.0), FOVS[SIDE]]


func _aim() -> void:
	var size := get_viewport().get_visible_rect().size
	var narrow := maxf(USUAL * size.y / size.x, 1.0) if generous else 1.0
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_angle) * 0.5) * narrow))
	var at := Vector3(_at.x, maxf(_at.y, ground.height(_at.x, _at.z) + 0.9), _at.z)
	var tremble := _shake * _shake
	at += Vector3(sin(_time * 47.0) * 0.6, sin(_time * 61.0 + 1.0), 0.0) * tremble * 0.10
	# The eye gives way more than the gaze, so the picture also nods.
	look_at_from_position(at + Vector3.UP * _throw, _look + Vector3.UP * _throw * 0.45)
	if _up > 0.0:
		rotate_object_local(Vector3.RIGHT, -atan(2.0 * _up * tan(deg_to_rad(fov) * 0.5)))
	rotate_object_local(Vector3.BACK, sin(_time * 39.0) * tremble * 0.016)


## Force from 0 to 1. Even the lightest knock that counts can be seen.
func thump(force: float) -> void:
	if steady:
		return
	_throw_speed -= 0.7 + 6.5 * force
	_shake = maxf(_shake, 0.15 + 0.85 * force)
