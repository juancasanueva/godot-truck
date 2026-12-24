extends SceneTree
## Birds by the road that take off as the truck comes near, and cows on the pastures.

var _t := Check.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_places()
	await _flush()
	_t.finish(self)


func _places() -> void:
	for info: Dictionary in Hauls.ALL:
		var road := RouteProfile.of(info)
		var birds := Birds.new()
		birds.build(info, RouteGround.new(road, info.seed, info.look))
		if info.hour == "night" or info.get("snowfall", 0.0) > 0.0 or info.get("rain", 0.0) > 0.0:
			_t.that(birds.flocks.is_empty(), info.name + ": birds sleep at night and hide from snow and rain")
		else:
			_t.that(birds.flocks.size() >= 3, "%s: there are birds, %d flocks" % [info.name, birds.flocks.size()])
		for flock in birds.flocks:
			if road.height(flock.x) - road.bed(flock.x) > 0.1:
				_t.that(false, "%s: birds sit on a bridge at %.0f" % [info.name, flock.x])
		birds.free()


func _flush() -> void:
	var haul := Haul.new()
	root.add_child(haul)
	haul.build(0, 0)
	for i in 60:
		await physics_frame
	var first: Flock = haul.birds.flocks[0]
	var second: Flock = haul.birds.flocks[1]
	var heard := [0]
	haul.birds.flushed.connect(func(_near: float) -> void: heard[0] += 1)
	haul.start()
	var least := INF
	for i in 4000:
		haul.steer(clampf((6.0 - haul.truck.speed) * 0.5, -0.3, 0.8), 0.0)
		await physics_frame
		if first.went == INF:
			least = first.x - haul.truck.global_position.x
		elif haul.birds.clock > first.went + 60:
			break
	_t.that(first.went < INF and least > 6.0 and least < 16.0, "the first flock takes off with the truck %.1f m away" % least)
	_t.that(second.went == INF and heard[0] == 1, "the next one sits still")
	_t.that(first.since > 0.4, "they are on the wing for %.2f s" % first.since)
	haul.birds.show_at(first.went - 10.0)
	_t.that(first.since < 0.0, "in the film they sit first")
	haul.birds.show_at(haul.birds.clock)
	_t.that(first.since > 0.4, "and fly after that")
	haul.reset()
	_t.that(first.went == INF and first.since < 0.0, "a new try finds them back on the ground")
	haul.start()
	haul.truck.global_position.x = second.x - 24.0
	haul.honk()
	_t.that(second.went < INF, "the horn scares them from further away")
	_t.that(haul.world.grazers.size() >= 5, "cows graze on the pasture, %d" % haul.world.grazers.size())
	for cow: Node3D in haul.world.grazers:
		if cow.position.z > -6.0:
			_t.that(false, "a cow grazes on the road, at %s" % cow.position)
