extends SceneTree
## Cows beside the road and on the pastures. They are there to be looked at, and never in the way.

## What `Hauls.mark` has always made of the plain road below.
const MARK := 4175539025
## Half the width of the truck and what may stick out of it, and as much again.
const ROOM := 2.4

var _t := Check.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_places()
	await _passing()
	await _horn()
	_t.finish(self)


## No cow of any haul stands on the road, on a bridge, in the village or on a steep bank.
func _places() -> void:
	var beside := 0
	for info: Dictionary in Hauls.ALL:
		var road := RouteProfile.of(info)
		var ground := RouteGround.new(road, info.seed, info.look)
		var herd := Herd.new()
		herd.build(info, ground)
		_t.that(herd.watchers.size() == info.get("cows", []).size(), "%s: %d cows stand by the road" % [info.name, herd.watchers.size()])
		_t.that(herd.grazers.size() >= 5 if info.look == "pasture" else herd.grazers.is_empty(), "%s: %d cows graze" % [info.name, herd.grazers.size()])
		beside += herd.watchers.size()
		for cow in herd.watchers + herd.grazers:
			var at := cow.position
			# Her nose and her tail, a little over a metre from her middle.
			var near := maxf((cow.transform * Vector3(1.25, 0.0, 0.0)).z, (cow.transform * Vector3(-1.05, 0.0, 0.0)).z)
			if near > -ROOM:
				_t.that(false, "%s: the cow at %.0f stands on the road, %.1f m from its middle" % [info.name, at.x, -near])
			if road.height(at.x) - road.bed(at.x) > 0.1:
				_t.that(false, "%s: the cow at %.0f stands under a bridge" % [info.name, at.x])
			if at.x > road.length - 60.0:
				_t.that(false, "%s: the cow at %.0f stands in the village" % [info.name, at.x])
		for cow in herd.watchers:
			_t.that(cow.basis.y.normalized().y > 0.95 and absf(cow.position.y - road.height(cow.position.x)) < 1.2, "%s: the cow at %.0f stands on even ground, level with the road" % [info.name, cow.position.x])
			_t.that(herd.taken.any(func(r: Rect2) -> bool: return r.has_point(Vector2(cow.position.x, cow.position.z))), "%s: nothing grows through the cow at %.0f" % [info.name, cow.position.x])
		for danger in road.dangers:
			if danger.kind == "cow":
				_t.that(false, info.name + ": a sign still warns of cows")
		herd.free()
	_t.that(beside >= 9, "there are cows by the road, %d" % beside)
	# Cows are no part of the road, so moving one must not make a best run count for nothing.
	var plain := {"sections": [{"kind": "run", "len": 26.0, "rise": -3.0}], "seed": 11, "rough": 0.16, "par": 46.0}
	_t.that(Hauls.mark(plain) == MARK, "best runs of a road that stayed the same still count, mark %d" % Hauls.mark(plain))
	_t.that(Hauls.mark(plain.merged({"cows": [9.0]})) == MARK, "whether or not a cow looks on")


## A level road with cows beside it, for goats to pass.
func _farm(cows: Array) -> Haul:
	var haul := Haul.new()
	root.add_child(haul)
	haul.build_from({"name": "Test", "place": "", "seed": 4, "rough": 0.05, "par": 60.0, "look": "pasture", "hour": "day", "load": "goats",
		"cows": cows, "sections": [{"kind": "run", "len": 140.0, "rise": 0.0}]}, 0)
	for i in 96:
		await physics_frame
	haul.start()
	return haul


func _to(haul: Haul, speed: float, x: float) -> void:
	for i in 2400:
		if haul.truck.global_position.x > x:
			break
		haul.steer(clampf((speed - haul.truck.speed) * 0.6, -1.0, 0.8), 0.0)
		await physics_frame


func _passing() -> void:
	var haul: Haul = await _farm([60.0, 63.5])
	var cow := haul.world.herd.watchers[0]
	var at := cow.transform
	await _to(haul, 10.0, 50.0)
	var before := haul.truck.speed
	_t.that(cow.truck == haul.truck, "she watches the truck")
	await _to(haul, 10.0, 74.0)
	_t.that(before > 9.0 and haul.truck.speed > 9.0, "the truck passes at full speed, %.1f and then %.1f m/s" % [before, haul.truck.speed])
	_t.that(haul.cargo.manifest.lost() == 0, "and loses nothing")
	_t.that(cow.transform.is_equal_approx(at), "she does not move")
	haul.reset()
	_t.that(cow.truck == haul.truck, "and watches the next truck too")
	haul.queue_free()


func _horn() -> void:
	var haul: Haul = await _farm([70.0, 73.5])
	var told := []
	haul.world.herd.mooed.connect(func(cow: int) -> void: told.append(cow))
	haul.honk()
	_t.that(told.is_empty(), "a horn too far away is not heard")
	await _to(haul, 7.0, 42.0)
	var fear: float = haul.cargo.herd[0].fear
	haul.honk()
	_t.that(told == [0], "the nearest cow answers the horn, %s" % [told])
	_t.that(haul.cargo.herd[0].fear > fear + 0.05, "goats aboard do not like it, %.2f after %.2f" % [haul.cargo.herd[0].fear, fear])
	fear = haul.cargo.herd[0].fear
	haul.honk()
	_t.that(haul.cargo.herd[0].fear == fear and told.size() == 1, "nobody can lean on the horn")
	var most: float = haul.cargo.herd.map(func(g: Goat) -> float: return g.fear).max()
	for i in 120:
		await physics_frame
	_t.that(haul.cargo.herd.all(func(g: Goat) -> bool: return g.fear < most) and haul.account().fright >= most - 0.01, "goats calm down, but the fright is remembered, %.2f" % haul.account().fright)
	haul.reset()
	_t.that(haul.account().fright == 0.0, "until the next run")
	haul.queue_free()
