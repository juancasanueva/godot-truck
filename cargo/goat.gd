class_name Goat
extends RigidBody3D
## A passenger with a will of its own. It wanders about the bed, takes fright at jolts, and jumps out
## when it has had enough. Drive smoothly for a while and it calms down again.

signal bleated(how: float)
signal leapt

const SIZE := Vector3(0.74, 0.66, 0.26)
const WEIGHT := 48.0
## How well hooves hold, as an acceleration in m/s2.
const GRIP := 7.5
## How fast it goes up and out, and how high its middle is over the bed when the hooves clear the side.
const UP := 4.6
const OUT := 2.7
const CLEAR := 0.78
## Knocks below this many m/s are only the road.
const CALM := 1.0
## How much fear a knock of 1 m/s more than that brings in a second.
const JUMPY := 3.3

enum {RIDING, CROUCHING, LEAPING, FREE}

var state := RIDING
## From 0 to 1; at 1 it jumps.
var fear := 0.0
## How much this one can take.
var nerve := 1.0
## Metres walked, for the gait, and how fast it walks now.
var stride := 0.0
var pace := 0.0
var standing := false
var truck: Truck
var herd: Array[Goat]

var _luck := RandomNumberGenerator.new()
var _spot := Vector2.ZERO
var _turn := 0.0
var _wait := 0.0
var _since := 0.0
var _side := 1.0
var _over := false


func _init(truck_: Truck, herd_: Array[Goat]) -> void:
	truck = truck_
	herd = herd_
	_luck.seed = 11 + herd.size() * 7
	nerve = _luck.randf_range(0.8, 1.3)
	_wait = _luck.randf_range(0.5, 3.0)
	herd.append(self)
	mass = WEIGHT
	inertia = Vector3(4.0, 4.0, 4.0)
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	continuous_cd = true
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	# The hooves hold by the force of the legs, not by friction.
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.1
	var shape := BoxShape3D.new()
	shape.size = SIZE
	shape.margin = 0.03
	var holder := CollisionShape3D.new()
	holder.shape = shape
	add_child(holder)


func _ready() -> void:
	_stay.call_deferred()


## Keeps to where it stands.
func _stay() -> void:
	var at := truck.global_transform.affine_inverse() * global_transform
	_spot = Vector2(at.origin.x, at.origin.z)
	_turn = atan2(-at.basis.x.z, at.basis.x.x)


## Every knock adds to its fear, and quiet driving takes it away.
func startle(knock: float, dt: float) -> void:
	if state != RIDING:
		return
	var was := fear
	fear += maxf(knock - CALM, 0.0) * JUMPY / nerve * dt
	fear = maxf(fear - (0.16 if absf(truck.speed) < 1.5 else 0.10) * dt, 0.0)
	if int(fear * 3.0) > int(was * 3.0):
		bleated.emit(fear)
	if fear >= 1.0:
		fear = 1.0
		state = CROUCHING
		_since = 0.0
		bleated.emit(1.0)


## A loud noise frightens it, but never enough to make it jump.
func hear(noise: float) -> void:
	if state == RIDING:
		fear = maxf(fear, minf(fear + noise / nerve, 0.95))


func _physics_process(dt: float) -> void:
	_since += dt
	standing = get_contact_count() > 0
	var home := truck.global_transform
	var at := home.affine_inverse() * global_position
	var aboard := state <= CROUCHING and Truck.BED.grow(0.2).has_point(at)
	if state == RIDING and not aboard and _since > 1.0 and not Truck.BED.grow(0.8).has_point(at):
		_go_free()
	var up := home.basis.y.lerp(Vector3.UP, 0.4).normalized() if aboard else Vector3.UP
	var under := truck.linear_velocity + truck.angular_velocity.cross(global_position - truck.to_global(truck.center_of_mass)) if aboard else Vector3.ZERO
	var want := Vector3.ZERO
	match state:
		RIDING:
			want = home.basis * _wander(Vector2(at.x, at.z), dt)
		CROUCHING:
			_side = signf(at.z) if absf(at.z) > 0.05 else 1.0
			_turn = -_side * PI / 2.0
			if _since > 0.4 and standing:
				_leap(home, under)
		LEAPING:
			# Straight up along the boards first, then out over them.
			if not _over and home.basis.y.dot(global_position - home * Truck.BED.position) > CLEAR:
				_over = true
				linear_velocity.z = _side * OUT
			if _since > 0.25 and standing:
				collision_layer = 4
				collision_mask = 1 | 2 | 4 | 8
				if Truck.BED.grow(0.1).has_point(at):
					# It fell back into the bed, and has to pluck up its courage again.
					state = RIDING
					fear = 0.6
					_spot = Vector2(at.x, at.z)
				else:
					_go_free()
		FREE:
			want = _flee()
	_balance(up, home.basis if aboard else Basis.IDENTITY, truck.angular_velocity if aboard else Vector3.ZERO)
	_walk(want, under, up, aboard, dt)


## Picks a place in the bed now and then, more often when it is nervous, and walks there.
func _wander(at: Vector2, dt: float) -> Vector3:
	var way := _spot - at
	if way.length() < 0.10:
		_wait -= dt * (1.0 + fear * 4.0)
		if _wait < 0.0:
			_wait = _luck.randf_range(1.5, 6.0)
			_spot = _choose(at)
		return Vector3.ZERO
	# Something is in the way: settle for this place.
	if standing and pace < 0.05:
		_wait -= dt * 3.0
		if _wait < 0.0:
			_spot = at
			_wait = _luck.randf_range(1.0, 3.0)
	if way.length() > 0.25:
		_turn = atan2(-way.y, way.x)
	return Vector3(way.x, 0.0, way.y).normalized() * minf(way.length() * 3.0, 0.55 + fear * 0.9)


## The freest of a few places.
func _choose(at: Vector2) -> Vector2:
	var best := at
	var most := 0.0
	for i in 5:
		var spot := Vector2(_luck.randf_range(-2.1, 0.25), _luck.randf_range(-0.72, 0.72))
		var free := 9.0
		for other in herd:
			if other != self and other.state <= CROUCHING:
				free = minf(free, spot.distance_to(other._spot))
		if free > most:
			most = free
			best = spot
	return best


func _leap(home: Transform3D, under: Vector3) -> void:
	state = LEAPING
	_since = 0.0
	# Over the backs of the others, not into them.
	collision_layer = 0
	collision_mask = 1 | 2
	_over = false
	linear_velocity = under + home.basis.y * UP
	leapt.emit()
	for other in herd:
		if other != self and other.state == RIDING:
			other.fear = minf(other.fear + 0.12 / other.nerve, 0.98)


func _go_free() -> void:
	state = FREE
	_since = 0.0
	_side = signf(global_position.z) if global_position.z != 0.0 else 1.0
	_turn = -_side * _luck.randf_range(0.7, 1.5)


## Away from the road for a few seconds, then it looks for grass.
func _flee() -> Vector3:
	var haste := clampf(4.5 - _since, 0.0, 1.0) * 3.2
	return Basis(Vector3.UP, _turn) * Vector3.RIGHT * haste


## Turns the feet down and the nose to where it wants to look.
func _balance(up: Vector3, base: Basis, spin: Vector3) -> void:
	var nose := (base * (Basis(Vector3.UP, _turn) * Vector3.RIGHT)).slide(up).normalized()
	var goal := Basis(nose, up, nose.cross(up))
	var off := Quaternion((goal * global_basis.orthonormalized().inverse()).orthonormalized())
	if off.w < 0.0:
		off = -off
	var strength := 1.0 if standing else 0.35
	var turn := off.get_axis() * off.get_angle() if off.get_angle() > 0.001 else Vector3.ZERO
	apply_torque((turn * 170.0 * strength - (angular_velocity - spin) * 22.0 * strength).limit_length(260.0) * inertia.x)


## Pushes itself along with its legs, and pushes the truck the other way.
func _walk(want: Vector3, under: Vector3, up: Vector3, aboard: bool, dt: float) -> void:
	var going := (linear_velocity - under).slide(up)
	pace = going.length() if standing else 0.0
	stride += pace * dt
	if not standing or state == LEAPING:
		return
	var push := ((want.slide(up) - going) * 14.0 - (Vector3.DOWN * 9.8).slide(up)).limit_length(GRIP) * mass
	apply_central_force(push)
	if aboard:
		truck.apply_force(-push, global_position - truck.global_position)
