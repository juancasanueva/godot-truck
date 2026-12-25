class_name Truck
extends RigidBody3D
## The hauler. It rides on four cast wheels, and only moves in the plane of the road.

signal landed(force: float)
## A knock, from 0 for one that is only just felt to 1 for a crash.
signal thumped(force: float)

## Without a load, in kg and metres.
const WEIGHT := 2700.0
const MIDDLE := Vector3(0.12, 0.82, 0.0)
const INERTIA := Vector3(2600.0, 8200.0, 8200.0)
const AXLES := [1.55, -1.55]
const TRACK := 0.92
const RADIUS := 0.48
const TREAD := 0.3
const HUB := 0.48
const TRAVEL_UP := 0.24
const TRAVEL_DOWN := 0.26
## Casts start this much higher, so a wheel pushed into the ground still finds the surface.
const HEADROOM := 0.55
const SPRING := 66000.0
const DAMP_IN := 4600.0
const DAMP_OUT := 7200.0
## The rubber stops at the end of the springs, and the share of a hit that they give back. If that is
## much, the foot of a hill throws up the nose and the truck rides on its back wheels.
const RUBBER := 420000.0
const GIVE_BACK := 0.4
const WHEEL_INERTIA := 9.0
const GRIP := 1.12
const BRAKE := 5200.0
## What mud takes, as a share of the weight, and how much more for every m/s.
const MUD := 0.09
const MUD_FAST := 0.013
const LEAN := 32000.0
const LEAN_GROUNDED := 9000.0
## In the air the spinning wheels turn the truck the other way: gas lifts the nose, the brake lowers it.
const KICK := 8000.0
const KICK_BRAKE := 12000.0
## As long as the driver does not lean, the truck follows the curve of its jump like an arrow. The nose has
## this many degrees of room to either side. Another 15 degrees out, all of HOLD brings it back, and CALM
## (N·m for every rad/s) keeps it from swinging past.
const ROOM := 8.0
const HOLD := 40000.0
const CALM := 20000.0
## A knock is the speed the truck loses or gains within this many seconds. In m/s, a careful driver
## stays below the first of these, and the second is a crash.
const BLINK := 0.04
const FELT := 1.0
const CRASH := 3.8

## The steps in which a flight is thought ahead, in seconds.
const GLANCE := 0.05

## Inside of the bed, in the truck's own space.
const BED := AABB(Vector3(-2.52, 1.22, -0.98), Vector3(3.2, 1.5, 1.96))
## How far the tailgate reaches out behind when it is down.
const FLAP := 0.42

var pedal := 0.0
var lean := 0.0
var parked := true
## Tells how much hold the ground gives; without it everything is dry gravel.
var road: RouteProfile
var drive := Drivetrain.new()
var wheels: Array[Dictionary] = []
var speed := 0.0
var airborne := 0.0
var knock := 0.0
## How hard the last knock was, in m/s.
var hit := 0.0
## Whether the tailgate is down.
var open := false

var _before := Vector3.ZERO
var _peak := 0.0
var _tyre := CylinderShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _tailgate: CollisionShape3D


func _init() -> void:
	mass = WEIGHT
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = MIDDLE
	inertia = INERTIA
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	can_sleep = false
	continuous_cd = true
	collision_layer = 2
	collision_mask = 1 | 4
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.02
	angular_damp = 0.35
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.62
	_tyre.radius = RADIUS
	_tyre.height = TREAD
	_query.shape = _tyre
	_query.collision_mask = 1
	_query.margin = 0.0
	for axle: float in AXLES:
		for side: float in [-TRACK, TRACK]:
			wheels.append({"at": Vector3(axle, HUB, side), "drop": 0.0, "spin": 0.0, "angle": 0.0,
				"slip": 0.0, "load": 0.0, "touch": false, "point": Vector3.ZERO, "last": 0.0})
	_solids()


func _solids() -> void:
	var bed_y := BED.position.y
	var mid := BED.get_center().x
	var walls := [
		# Cab, split so the windscreen leans back.
		[Vector3(1.62, 1.44, 0.0), Vector3(1.66, 0.83, 2.0)],
		[Vector3(1.52, 2.1, 0.0), Vector3(1.36, 0.62, 1.86)],
		# Chassis, deck, headboard, sides and tailgate.
		[Vector3(-0.3, 0.84, 0.0), Vector3(4.5, 0.24, 0.9)],
		[Vector3(mid, bed_y - 0.09, 0.0), Vector3(3.36, 0.18, 2.12)],
		[Vector3(0.74, bed_y + 0.5, 0.0), Vector3(0.12, 1.0, 2.1)],
		[Vector3(mid, bed_y + 0.2, 1.03), Vector3(3.36, 0.4, 0.1)],
		[Vector3(mid, bed_y + 0.2, -1.03), Vector3(3.36, 0.4, 0.1)],
		[Vector3(-2.58, bed_y + 0.21, 0.0), Vector3(0.1, 0.42, 2.1)],
	]
	# The nose is cut away underneath, so that it rides up a bump instead of digging into it.
	var nose := ConvexPolygonShape3D.new()
	var corners := PackedVector3Array()
	for z: float in [-1.0, 1.0]:
		for at: Vector2 in [Vector2(0.79, 0.72), Vector2(1.95, 0.72), Vector2(2.45, 1.03), Vector2(0.79, 1.03)]:
			corners.append(Vector3(at.x, at.y, z))
	nose.points = corners
	nose.margin = 0.01
	var front := CollisionShape3D.new()
	front.shape = nose
	add_child(front)
	for wall: Array in walls:
		var box := BoxShape3D.new()
		box.size = wall[1]
		box.margin = 0.01
		var holder := CollisionShape3D.new()
		holder.shape = box
		holder.position = wall[0]
		add_child(holder)
		_tailgate = holder


## Lets the tailgate down, level with the deck.
func open_back() -> void:
	open = true
	_tailgate.shape = BoxShape3D.new()
	(_tailgate.shape as BoxShape3D).size = Vector3(FLAP, 0.05, 2.0)
	_tailgate.shape.margin = 0.01
	_tailgate.position = Vector3(BED.position.x - FLAP * 0.5, BED.position.y - 0.025, 0.0)


func _physics_process(dt: float) -> void:
	var up := global_basis.y
	var along := global_basis.x
	speed = linear_velocity.dot(along)
	var spin := 0.0
	for w in wheels:
		spin += w.spin / 4.0
	var gas := 0.0 if parked else pedal
	drive.step(gas, spin, dt)
	var torque := drive.wheel_torque(gas) / 4.0
	var brake := 0.0
	if parked:
		brake = BRAKE
	elif gas < -0.05 and drive.gear > 0:
		brake = -gas * BRAKE
	elif gas > 0.05 and drive.gear < 0:
		brake = gas * BRAKE
	elif absf(gas) <= 0.05:
		brake = 130.0
	_query.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	var touching := 0
	for w in wheels:
		if _roll(w, space, up, torque, brake, dt):
			touching += 1
	if touching == 0:
		airborne += dt
	else:
		if airborne > 0.25:
			landed.emit(clampf(-linear_velocity.y * 0.16 + airborne * 0.4, 0.0, 1.0))
		airborne = 0.0
	_feel(dt)
	if not parked:
		var turn := lean * LEAN_GROUNDED
		if touching == 0:
			turn = lean * LEAN + gas * (KICK * clampf((ROOM - tilt()) / ROOM, 0.0, 1.0) if gas > 0.0 else KICK_BRAKE)
		if absf(lean) <= 0.05 and not wheels[0].touch and not wheels[1].touch:
			turn += _follow(gas)
		apply_torque(Vector3(0.0, 0.0, turn))


func _roll(w: Dictionary, space: PhysicsDirectSpaceState3D, up: Vector3, torque: float, brake: float, dt: float) -> bool:
	var reach := HEADROOM + TRAVEL_UP + TRAVEL_DOWN
	var top: Vector3 = global_transform * (w.at + Vector3.UP * (TRAVEL_UP + HEADROOM))
	_query.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), top)
	_query.motion = -up * reach
	var hit := space.cast_motion(_query)
	var free := reach * hit[0]
	w.touch = hit[1] < 1.0
	w.drop = TRAVEL_UP + HEADROOM - free
	w.load = 0.0
	w.slip = 0.0
	if not w.touch:
		w.last = -TRAVEL_DOWN
		w.spin += (torque - signf(w.spin) * minf(brake, absf(w.spin) * WHEEL_INERTIA / dt)) / WHEEL_INERTIA * dt
		w.spin = clampf(w.spin, -45.0, 60.0)
		w.angle += w.spin * dt
		return false
	var normal := up
	_query.transform.origin = top - up * (free + 0.012)
	var rest := space.get_rest_info(_query)
	var hub := top - up * free
	if not rest.is_empty():
		normal = rest.normal
		normal.z = 0.0
		normal = normal.normalized() if normal.length() > 0.1 and normal.dot(up) > 0.1 else up
	w.point = hub - normal * RADIUS
	var squeeze: float = w.drop + TRAVEL_DOWN
	var rate: float = (w.drop - w.last) / dt
	w.last = w.drop
	var push := SPRING * squeeze * 0.5 + (DAMP_IN if rate > 0.0 else DAMP_OUT) * clampf(rate, -4.0, 4.0)
	# Rubber stops over the last few centimetres.
	push += RUBBER * maxf(w.drop - TRAVEL_UP + 0.07, 0.0) * (1.0 if rate > 0.0 else GIVE_BACK)
	push = clampf(push, 0.0, 95000.0)
	w.load = push
	var arm := hub - global_position
	apply_force(normal * push, arm)
	# Friction, solved so that it can stop the slip in one step but never reverse it.
	var tangent := Vector3(normal.y, -normal.x, 0.0)
	var over := linear_velocity + angular_velocity.cross(w.point - to_global(center_of_mass))
	w.spin += torque / WHEEL_INERTIA * dt
	w.spin -= signf(w.spin) * minf(brake / WHEEL_INERTIA * dt, absf(w.spin))
	var slip: float = w.spin * RADIUS - over.dot(tangent)
	var locked: bool = w.spin == 0.0 and brake > 200.0
	var give := 0.0 if locked else RADIUS * RADIUS / WHEEL_INERTIA
	var pull: float = slip / (dt * (give + 4.0 / mass))
	var hold := GRIP * push * (road.grip(w.point.x) if road else 1.0)
	pull = clampf(pull, -hold, hold)
	if locked:
		# The brake holds the wheel for as long as it is stronger than the ground.
		pull = clampf(pull, -minf(brake / RADIUS, hold), minf(brake / RADIUS, hold))
	else:
		w.spin -= pull * RADIUS / WHEEL_INERTIA * dt
	w.slip = slip
	w.angle += w.spin * dt
	apply_force(tangent * pull, w.point - global_position)
	var mire := road.mire(w.point.x) if road else 0.0
	if mire > 0.0:
		# Mud closes round the wheel and drags at it, more the faster it goes.
		var going := over.dot(tangent)
		apply_force(-tangent * push * mire * clampf(going * 1.5, -1.0, 1.0) * (MUD + MUD_FAST * absf(going)), w.point - global_position)
	return true


## What turns the nose back to the way the truck goes. The brake may lower it as far as it can.
func _follow(gas: float) -> float:
	var off := tilt()
	var turn := -CALM * (angular_velocity.z - _bend())
	if off > ROOM:
		turn -= HOLD * minf((off - ROOM) / 15.0, 1.0)
	elif off < -ROOM and gas >= -0.05:
		turn += HOLD * minf((-ROOM - off) / 15.0, 1.0)
	return turn


## Tells of a knock when it is at its hardest, once.
func _feel(dt: float) -> void:
	_before += (linear_velocity - _before) * (1.0 - exp(-dt / BLINK))
	knock = linear_velocity.distance_to(_before)
	if knock > maxf(_peak, FELT):
		_peak = knock
	elif _peak > 0.0 and knock < _peak * 0.93:
		hit = _peak
		thumped.emit(sqrt(clampf((_peak - FELT) / (CRASH - FELT), 0.0, 1.0)))
		# Not again before this one has died down.
		_peak = -1.0
	elif _peak < 0.0 and knock < FELT * 0.7:
		_peak = 0.0


## How far the nose is above the way the truck goes, in degrees. In a jump that is the curve of its flight,
## or the road below where that is less steep.
func tilt() -> float:
	return rad_to_deg(wrapf(atan2(global_basis.x.y, global_basis.x.x) - _way(), -PI, PI))


func on_ground() -> bool:
	return airborne == 0.0


## Seconds until a truck in the air comes down.
func falls() -> float:
	var at := global_position
	var going := linear_velocity
	for i in 80:
		at += going * GLANCE
		going.y -= 9.8 * GLANCE
		if at.y < road.height(at.x) + 0.1:
			return (i + 1) * GLANCE
	return 80 * GLANCE


## Where along the road that will be.
func landing() -> float:
	return global_position.x + linear_velocity.x * falls()


func hold(where: Vector3) -> void:
	global_transform = Transform3D(Basis.IDENTITY, where)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_before = Vector3.ZERO
	_peak = 0.0
	reset_physics_interpolation()


func _way() -> float:
	var way := atan2(linear_velocity.y, maxf(linear_velocity.x, 2.0))
	return maxf(way, atan(road.slope(global_position.x))) if road else way


## How fast that way turns, in radians a second.
func _bend() -> float:
	var going := linear_velocity
	if going.x < 3.0:
		return 0.0
	if road:
		var here := atan(road.slope(global_position.x))
		if here > atan2(going.y, going.x):
			return clampf((atan(road.slope(global_position.x + going.x * 0.05)) - here) / 0.05, -2.0, 2.0)
	return -9.8 * going.x / going.length_squared()
