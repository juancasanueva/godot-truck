extends SceneTree
## The village at the end of every road: where it stands, how it looks by season and hour, and how its people
## take a delivery. Pass haul numbers to look at some of them only.

var _t := Check.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var asked: Array = Array(OS.get_cmdline_user_args()).map(func(a: String) -> int: return int(a))
	for info: Dictionary in Hauls.ALL:
		_ground(info)
	for i: int in asked if asked else [0, 5, 7, 14]:
		await _place(i)
	await _welcome()
	_t.finish(self)


## The square is level, and the road is what it was.
func _ground(info: Dictionary) -> void:
	var road := RouteProfile.of(info)
	var land := RouteGround.new(road, info.seed, info.look)
	var least := INF
	var most := -INF
	for x in range(-42, 28, 3):
		for z in range(-26, -6, 2):
			var y := land.height(road.length + x, z) - road.height(road.length)
			least = minf(least, y)
			most = maxf(most, y)
	_t.that(least > -0.9 and most < 0.9, "%s: the village stands on level ground, from %.2f to %.2f" % [info.name, least, most])


func _place(i: int) -> void:
	var info: Dictionary = Hauls.ALL[i]
	var haul := Haul.new()
	root.add_child(haul)
	haul.build(i, 0)
	await process_frame
	var village := haul.world.village
	var end := haul.world.road.length
	_t.that(village.homes.size() >= 6, "%s ends at a village, with %d buildings" % [info.name, village.homes.size()])
	_t.that(village.homes.any(func(home: Node3D) -> bool: return home.name.begins_with("Church")), info.name + ": it has a church")
	_t.that(village.folk.size() >= 10, "%s: %d people came to see" % [info.name, village.folk.size()])
	for home in village.homes:
		for part: MeshInstance3D in home.find_children("*", "MeshInstance3D", true, false):
			var room := part.global_transform * part.get_aabb()
			_t.that(room.end.z < -3.4 or room.position.z > 3.4, "%s: %s keeps off the road, it reaches %.1f" % [info.name, home.name, room.end.z]) if room.end.z > -3.4 else null
			if room.position.x < end - 61.0:
				_t.that(false, "%s: %s stands too far out, at %.0f of %.0f" % [info.name, home.name, room.position.x, end])
	for spot in village.folk:
		if spot.z > -3.0:
			_t.that(false, "%s: somebody stands on the road, at %s" % [info.name, spot])
	_t.that(village.lit == haul.world.look.lamps, "%s: the windows are %s" % [info.name, "lit" if haul.world.look.lamps else "dark"])
	_t.that(village.white == (info.look == "winter"), "%s: there is %s on the roofs" % [info.name, "snow" if info.look == "winter" else "no snow"])
	haul.free()


## They wave when the truck comes near, and only a good delivery is cheered.
func _welcome() -> void:
	for good: bool in [true, false]:
		var haul := Haul.new()
		root.add_child(haul)
		haul.build(0, 0)
		var village := haul.world.village
		var tolls := [0]
		village.tolled.connect(func() -> void: tolls[0] += 1)
		for i in 30:
			await physics_frame
		_t.that(village.joy == 0.0, "nobody waves at an empty road")
		haul.start()
		if not good:
			for i in haul.cargo.items.size() - 1:
				haul.cargo.manifest.drop(i)
		haul.truck.hold(Vector3(haul.goal_x - 3.0, haul.world.road.height(haul.goal_x - 3.0) + 0.1, 0.0))
		for i in 40:
			await physics_frame
		_t.that(village.joy > 0.5, "they wave as the truck comes in")
		_t.that(village.cheer == 0.0, "and wait to see what is left")
		haul.truck.global_position.x = haul.goal_x + 0.5
		for i in 260:
			await physics_frame
		_t.that(haul.over and haul.delivered, "it is delivered")
		_t.that((village.cheer > 0.5) == good, "%s delivery is %s" % ["a good" if good else "a poor", "cheered" if good else "not cheered"])
		_t.that((tolls[0] >= 2) == good, "the bell rang %d times" % tolls[0])
		haul.reset()
		await physics_frame
		_t.that(village.cheer == 0.0, "a new try finds them quiet")
		haul.free()
