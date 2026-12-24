extends SceneTree
## Rain and mud.

var _t := Check.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_places()
	await _rolling()
	_puddles()
	await _starting()
	_t.finish(self)


func _wait(seconds: float) -> void:
	for i in int(seconds * 120.0):
		await physics_frame


func _places() -> void:
	var road := RouteProfile.new([{"kind": "run", "len": 40.0}, {"kind": "mud", "len": 24.0, "rise": 1.0}, {"kind": "run", "len": 40.0}], 3, 0.0)
	_t.near(road.height(100.0), 1.0, 0.01, "mud leads up like any other road")
	_t.that(road.mire(52.0) == 1.0 and road.mire(30.0) == 0.0 and road.mire(70.0) == 0.0, "mud lies where it should")
	_t.that(road.grip(52.0) < 0.6 and road.grip(30.0) == 1.0, "it gives little grip, %.2f" % road.grip(52.0))
	_t.that(road.dangers.size() == 1 and road.dangers[0].kind == "mud" and road.dangers[0].sign < 26.0, "a sign warns of it")
	var wet := 0
	var muddy := 0
	for info: Dictionary in Hauls.ALL:
		var look := Looks.of(info)
		var mud := RouteProfile.of(info).mud
		muddy += mud.size()
		if info.get("rain", 0.0) > 0.0:
			wet += 1
			_t.that(look.rain > 0.0 and look.snowfall == 0.0 and look.snowed == 0.0, info.name + ": it rains, and does not snow")
			_t.that(not mud.is_empty(), info.name + ": rain makes mud")
			_t.that(look.sun_energy < Looks.of(info.merged({"rain": 0.0}, true)).sun_energy, info.name + ": clouds hide the sun")
	_t.that(wet >= 2 and muddy >= 5, "%d hauls in the rain, %d stretches of mud" % [wet, muddy])


## Only a road and an empty truck on it, at rest at x.
func _truck(road: RouteProfile, info: Dictionary, x: float) -> Truck:
	var place := Node3D.new()
	root.add_child(place)
	var land := RouteTerrain.new()
	place.add_child(land)
	land.build(RouteGround.new(road, info.seed, info.look), null)
	var truck := Truck.new()
	place.add_child(truck)
	truck.road = road
	truck.hold(Vector3(x, road.height(x) + 0.06, 0.0))
	return truck


## How fast a truck is that came into 40 m of something at 8 m/s, 6 m further on.
func _cross(kind: String, pedal: float) -> float:
	var road := RouteProfile.new([{"kind": "run", "len": 44.0}, {"kind": kind, "len": 40.0}, {"kind": "run", "len": 30.0}], 4, 0.0)
	var truck := _truck(road, {"seed": 4, "look": "pasture"}, 10.0)
	await _wait(0.5)
	truck.parked = false
	while truck.global_position.x < 48.0:
		truck.pedal = clampf((8.0 - truck.speed) * 0.8, -1.0, 1.0)
		await physics_frame
	for i in 600:
		truck.pedal = pedal
		await physics_frame
		if truck.global_position.x > 54.0:
			break
	var speed := truck.speed
	truck.get_parent().queue_free()
	await physics_frame
	return speed


func _rolling() -> void:
	var dry := await _cross("run", 0.0)
	var mud := await _cross("mud", 0.0)
	_t.that(dry > 5.0 and mud < dry - 1.0, "mud holds a rolling truck back, %.1f m/s after 6 m and not %.1f" % [mud, dry])
	var driven := await _cross("mud", 1.0)
	_t.that(driven > 5.5, "a driver who keeps his foot down gets through, at %.1f m/s" % driven)
	var haul := Haul.new()
	root.add_child(haul)
	haul.build_from({"name": "Test", "place": "", "seed": 4, "rough": 0.0, "par": 60.0, "look": "forest", "hour": "day", "rain": 1.0,
		"sections": [{"kind": "run", "len": 60.0}]}, 0)
	await _wait(0.1)
	_t.that(haul.world.rain != null, "rain falls")
	var spots := haul.world.rain.find_children("*", "MultiMeshInstance3D", true, false)
	_t.that(spots.size() == 1 and not spots[0].is_physics_interpolated(), "splashes jump from spot to spot and do not glide")
	_t.that(haul.birds.flocks.is_empty(), "birds do not like it")
	var pool := haul.world.pools.spots[0]
	var hits := []
	haul.spray.hit.connect(func(force: float) -> void: hits.append([haul.truck.global_position.x, force]))
	haul.start()
	haul.steer(1.0, 0.0)
	for i in 960:
		await physics_frame
		if haul.truck.global_position.x > pool.x + pool.y + 3.0:
			break
	_t.that(hits.size() == 2 and hits.all(func(h: Array) -> bool: return h[1] > 0.12 and h[1] <= 1.0), "each axle throws the puddle aside once, not %d times" % hits.size())
	haul.queue_free()
	await physics_frame


## Puddles lie where water would stay, only where it rains, and take nothing from the road.
func _puddles() -> void:
	for info: Dictionary in Hauls.ALL:
		if info.get("rain", 0.0) == 0.0:
			continue
		var road := RouteProfile.of(info)
		var pools := Pools.new(road, info.seed, Haul.START_X + 8.0)
		var many := pools.spots.size()
		_t.that(many > road.length / 60.0 and many < road.length / 15.0, "%s has %d puddles on %.0f m" % [info.name, many, road.length])
		_t.that(pools.spots.all(func(s: Vector2) -> bool: return Pools.holds(road, s.x) and road.height(s.x) - road.bed(s.x) < 0.06), "and none of them on a slope or a bridge")
		_t.that(pools.depth(pools.spots[0].x) == 1.0 and pools.depth(pools.spots[0].x - 2.3) == 0.0, "they end")
		_t.that(Pools.new(road, info.seed, Haul.START_X + 8.0).spots == pools.spots, "and lie in the same place every time")


## Whoever stops in the middle of it can still get out.
func _starting() -> void:
	for info: Dictionary in Hauls.ALL:
		var road := RouteProfile.of(info)
		if road.mud.is_empty():
			continue
		var truck := _truck(road, info, 8.0)
		for run in road.mud:
			var x := run.y - 7.0
			truck.parked = true
			truck.hold(Vector3(x, road.height(x) + 0.1, 0.0))
			await _wait(0.5)
			truck.parked = false
			var clock := 0.0
			while truck.global_position.x < run.y + 2.5 and clock < 9.0:
				truck.pedal = 0.6
				clock += 1.0 / 120.0
				await physics_frame
			_t.that(clock < 9.0, "%s: the mud at %.0f lets a truck go after %.1f s" % [info.name, run.x, clock])
		truck.get_parent().queue_free()
		await physics_frame
