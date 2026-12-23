extends SceneTree
## Lets a simple driver take every haul, to prove that each one can be finished.
## Pass haul numbers to pick some, and "reckless" to see what flat-out driving costs.

const LIMIT := 170.0

var reckless := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var t := Check.new()
	await process_frame
	var wanted := OS.get_cmdline_user_args()
	reckless = "reckless" in wanted
	wanted.erase("reckless")
	for i in Hauls.ALL.size():
		if wanted.is_empty() or str(i) in wanted:
			await _drive(t, Hauls.ALL[i])
	t.finish(self)


func _drive(t: Check, haul: Dictionary) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var road := RouteProfile.new(haul.sections, haul.seed, haul.rough)
	var land := RouteTerrain.new()
	world.add_child(land)
	land.build(RouteGround.new(road, haul.seed, haul.look), null)
	Bridge.span_all(world, road, func(_kind: String) -> Node3D: return null)
	var truck := Truck.new()
	world.add_child(truck)
	truck.hold(Vector3(8.0, road.height(8.0) + 0.06, 0.0))
	var cargo := Cargo.new()
	world.add_child(cargo)
	cargo.stow(truck, func(_kind: String, _i: int) -> Node3D: return null)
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
	while clock < LIMIT and truck.global_position.x < road.length - 26.0 and stuck < 12.0:
		var x := truck.global_position.x
		var tilt := truck.global_rotation.z
		var ahead := road.slope(x + 3.0 + truck.speed * 0.5)
		var bend := absf(road.slope(x + 2.0 + truck.speed * 0.7) - road.slope(x + truck.speed * 0.3))
		var pace := clampf(9.5 - bend * 9.0 + maxf(ahead, 0.0) * 9.0, 4.2, 10.5)
		if reckless:
			pace = 40.0
		truck.pedal = clampf((pace - truck.speed) * 0.6, -0.6, 1.0)
		truck.lean = clampf((atan(road.slope(x + truck.speed * 0.25)) - tilt) * 2.4 - truck.angular_velocity.z * 0.5, -1.0, 1.0)
		await physics_frame
		clock += 1.0 / 120.0
		top = maxf(top, truck.speed)
		stuck = stuck + 1.0 / 120.0 if absf(truck.speed) < 0.4 else 0.0
	if stuck >= 12.0:
		print("stuck: y %.2f road %.2f tilt %.2f slope %.2f gear %d rpm %.0f pedal %.2f lean %.2f %s" % [truck.global_position.y, road.height(truck.global_position.x),
			truck.global_rotation.z, road.slope(truck.global_position.x), truck.drive.gear, truck.drive.rpm, truck.pedal, truck.lean,
			truck.wheels.map(func(w: Dictionary) -> String: return "%.2f/%.0f/%.1f" % [w.drop, w.load, w.slip])])
	print("%s: %.0f of %.0f m in %.1f s, top %.0f km/h, %d of %d aboard %s" % [haul.name, truck.global_position.x,
		road.length, clock, top * 3.6, cargo.manifest.aboard(), cargo.manifest.total, fell])
	t.that(truck.global_position.x >= road.length - 26.5, haul.name + ": can be finished")
	if reckless:
		t.that(cargo.manifest.lost() >= 3, haul.name + ": speed costs cargo")
	else:
		t.that(cargo.manifest.aboard() >= 10, haul.name + ": a careful driver earns silver")
	world.queue_free()
	await process_frame
