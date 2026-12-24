extends SceneTree
## Lets a simple driver take every haul, to prove that each one can be finished.
## Pass haul numbers to pick some. "reckless" shows what flat-out driving costs, and "hasty" drives
## like someone after gold, which is how the hauls are put in order of difficulty. "x1.1" sets the haste.

const LIMIT := 260.0
## How fast an open vat goes at most, in m/s.
const SMOOTH := 7.0

var reckless := false
var haste := 1.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var t := Check.new()
	await process_frame
	var wanted := OS.get_cmdline_user_args()
	reckless = "reckless" in wanted
	wanted.erase("reckless")
	if "hasty" in wanted:
		haste = 1.4
		wanted.erase("hasty")
	for word in wanted.duplicate():
		if word.begins_with("x"):
			haste = float(word.substr(1))
			wanted.erase(word)
	for i in Hauls.ALL.size():
		if wanted.is_empty() or str(i) in wanted or Hauls.ALL[i].name in wanted:
			await _drive(t, Hauls.ALL[i])
	t.finish(self)


func _drive(t: Check, haul: Dictionary) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var road := RouteProfile.of(haul)
	var land := RouteTerrain.new()
	world.add_child(land)
	var ground := RouteGround.new(road, haul.seed, haul.look)
	land.build(ground, null)
	var herd := Herd.new()
	world.add_child(herd)
	herd.build(haul.get("cows", []), ground, false)
	Bridge.span_all(world, road, func(_kind: String) -> Node3D: return null)
	var gusts := Gusts.new()
	world.add_child(gusts)
	gusts.build(road)
	var truck := Truck.new()
	world.add_child(truck)
	truck.road = road
	truck.contact_monitor = true
	truck.max_contacts_reported = 24
	truck.hold(Vector3(8.0, road.height(8.0) + 0.06, 0.0))
	var cargo := Cargo.new()
	world.add_child(cargo)
	cargo.stow(truck, func(_kind: String, _i: int) -> Node3D: return null, haul.get("load", "dairy"))
	for i in 180:
		await physics_frame
	t.near(truck.global_position.y, road.height(8.0), 0.16, haul.name + ": settles on its wheels")
	t.that(truck.linear_velocity.length() < 0.05, "%s: stands still, moves %s" % [haul.name, truck.linear_velocity])
	cargo.counting = true
	truck.parked = false
	var clock := 0.0
	var top := 0.0
	var stuck := 0.0
	var fell := []
	cargo.dropped.connect(func(i: int, _b: RigidBody3D) -> void: fell.append("%d@%.0f" % [i, truck.global_position.x]))
	cargo.poured.connect(func(_unit: int) -> void:
		var at := "%.0f" % snappedf(truck.global_position.x, 10.0)
		var more := cargo.manifest.unit
		if not fell.is_empty() and fell[-1].get_slice("@", 1) == at:
			more += fell.pop_back().get_slice(" ", 0).to_int()
		fell.append("%d l@%s" % [more, at]))
	cargo.broke.connect(func(i: int, _b: RigidBody3D) -> void: fell.append("%d broke@%.0f" % [i, truck.global_position.x]))
	while clock < LIMIT and truck.global_position.x < road.length - 26.0 and stuck < 12.0 and truck.global_position.y > road.height(truck.global_position.x) - 2.0:
		var x := truck.global_position.x
		var tilt := truck.global_rotation.z
		var pace := _pace(road, x, truck.speed)
		herd.tick(truck, 1.0 / 120.0)
		gusts.tick(cargo)
		var free := herd.ahead(x)
		if free < 26.0:
			herd.honk(x)
			pace = minf(pace, sqrt(maxf(free - 3.0, 0.0) * 3.0))
		pace = minf(pace, _lull(gusts, x, truck.speed))
		if haul.get("load", "") == "timber" and not reckless:
			pace = _charge(road, x, pace)
		if cargo.milk and not reckless:
			truck.pedal = _soft(truck, minf(pace, SMOOTH * haste))
		else:
			truck.pedal = clampf((pace - truck.speed) * 0.6, -0.6, 1.0)
		truck.lean = _lean(road, truck, tilt)
		await physics_frame
		clock += 1.0 / 120.0
		top = maxf(top, truck.speed)
		stuck = stuck + 1.0 / 120.0 if absf(truck.speed) < 0.4 else 0.0
	if stuck >= 12.0:
		_touching(truck)
		print("stuck: y %.2f road %.2f tilt %.2f slope %.2f gear %d rpm %.0f pedal %.2f lean %.2f %s" % [truck.global_position.y, road.height(truck.global_position.x),
			truck.global_rotation.z, road.slope(truck.global_position.x), truck.drive.gear, truck.drive.rpm, truck.pedal, truck.lean,
			truck.wheels.map(func(w: Dictionary) -> String: return "%.2f/%.0f/%.1f" % [w.drop, w.load, w.slip])])
	print("%s: %.0f of %.0f m in %.1f s, top %.0f km/h, %d of %d aboard %s" % [haul.name, truck.global_position.x,
		road.length, clock, top * 3.6, cargo.manifest.aboard(), cargo.manifest.total, fell])
	t.that(truck.global_position.x >= road.length - 26.5, haul.name + ": can be finished")
	if reckless:
		t.that(cargo.manifest.lost() >= 3, haul.name + ": speed costs cargo")
	elif haste == 1.0:
		t.that(cargo.manifest.aboard() >= cargo.manifest.total * 0.7, haul.name + ": a careful driver earns silver")
	world.queue_free()
	await process_frame


## Stops before a windy bridge until there is time to cross it in a lull. Haste makes the driver ignore the wind.
func _lull(gusts: Gusts, x: float, speed: float) -> float:
	for i in gusts.spans.size():
		var left := gusts.spans[i].x - 3.6 - x
		if left < -0.4 or left > 16.0 or haste > 1.0 or reckless:
			continue
		# From here to the far side.
		var there := left / maxf(speed, 3.5)
		var across := (gusts.spans[i].y - gusts.spans[i].x + 6.0) / maxf(speed, 4.6)
		for k in 24:
			if Gusts.blow(gusts.clock / 120.0 + there + across * k / 23.0, i) > 0.1:
				return sqrt(maxf(left - 0.4, 0.0) * 3.0)
	return INF


## Gentle feet for a load that slops over: the pedals move slowly and never far, unless a climb asks for it.
func _soft(truck: Truck, pace: float) -> float:
	var need := maxf(truck.global_basis.x.y, 0.0) * 2.2
	var wish := clampf((pace - truck.speed) * 0.35 * haste, -0.22 * haste * haste, 0.38 * haste + need)
	return move_toward(truck.pedal, clampf(wish, -1.0, 1.0), haste * 1.2 / 120.0)


## Slows down for logs and for ice that runs downhill.
func _heed(road: RouteProfile, x: float, pace: float) -> float:
	for lie in road.logs:
		if lie.x > x - 3.0 and lie.x < x + 7.0:
			return minf(pace, 3.4)
	for run in road.ice:
		if x > run.x - 14.0 and x < run.y and road.height(run.y) < road.height(run.x):
			return minf(pace, 5.0)
	return pace


## Logs slide out while a truck crawls up a hill, so it wants to be fast at the foot of it.
func _charge(road: RouteProfile, x: float, pace: float) -> float:
	for far in [6.0, 12.0, 18.0]:
		if road.height(x + far + 14.0) - road.height(x + far) > 3.6:
			return maxf(pace, 10.0)
	return pace


## The speed that carries the truck over a hole, needed from some way before it.
func _run_up(road: RouteProfile, x: float) -> float:
	for hole in road.holes:
		if x > hole.x - 34.0 and x < hole.x + 1.0:
			return RouteProfile.leap(hole) + 0.4
	return 0.0


## How fast the driver wants to go here.
func _pace(road: RouteProfile, x: float, speed: float) -> float:
	if reckless:
		return 40.0
	var ahead := road.slope(x + 3.0 + speed * 0.5)
	var bend := absf(road.slope(x + 2.0 + speed * 0.7) - road.slope(x + speed * 0.3))
	var pace := clampf(9.5 - bend * 9.0 + maxf(ahead, 0.0) * 9.0, 4.2, 10.5)
	return maxf(_heed(road, x, pace) * haste, _run_up(road, x))


## Keeps the truck level with the road ahead, in the air too.
func _lean(road: RouteProfile, truck: Truck, tilt: float) -> float:
	return clampf((atan(road.slope(truck.global_position.x + truck.speed * 0.25)) - tilt) * 2.4 - truck.angular_velocity.z * 0.5, -1.0, 1.0)


## Says what holds a truck that cannot get on: where on the truck, how hard, and against what.
func _touching(truck: Truck) -> void:
	var state := PhysicsServer3D.body_get_direct_state(truck.get_rid())
	var home := truck.global_transform.affine_inverse()
	for c in state.get_contact_count():
		var other := state.get_contact_collider_object(c)
		if other is StaticBody3D:
			print("held at %s, push %s" % [(home * state.get_contact_collider_position(c)).snapped(Vector3.ONE * 0.01),
				(state.get_contact_impulse(c) * 120.0).snapped(Vector3.ONE)])
