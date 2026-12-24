extends SceneTree
## Cows on the road, and the horn that asks them to leave.

## What `Hauls.mark` has always made of the plain road below.
const MARK := 4175539025

var _t := Check.new()


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	for i in int(seconds * 120.0):
		await physics_frame


func _run() -> void:
	_places()
	await _patience()
	await _horn()
	await _bump()
	await _again()
	_t.finish(self)


## Every cow stands where a truck can stop in front of her.
func _places() -> void:
	var met := 0
	for info: Dictionary in Hauls.ALL:
		var road := RouteProfile.of(info)
		for x: float in info.get("cows", []):
			met += 1
			_t.that(absf(road.slope(x)) < 0.16 and absf(road.slope(x - 6.0)) < 0.3, "%s: the cow at %.0f stands on even ground, slope %.2f" % [info.name, x, road.slope(x)])
			for bad in road.gaps + road.ice:
				_t.that(x < bad.x - 5.0 or x > bad.y + 14.0, "%s: the cow at %.0f keeps clear of bridges and ice" % [info.name, x])
			_t.that(road.dangers.any(func(d: Dictionary) -> bool: return d.kind == "cow" and d.sign < x - 14.0 and d.at >= x - 14.0), "%s: a sign warns of the cow at %.0f" % [info.name, x])
	_t.that(met >= 4, "there are cows, %d" % met)
	for name: String in ["Hayloft Run", "Sawmill Cut", "Scree Pass"]:
		_t.that(not Hauls.ALL[Hauls.index_of(name)].has("cows"), name + " stays as it was")
	# Roads may change, but the way they are marked may not, or every best run would be forgotten.
	var plain := {"sections": [{"kind": "run", "len": 26.0, "rise": -3.0}], "seed": 11, "rough": 0.16, "par": 46.0}
	_t.that(Hauls.mark(plain) == MARK, "best runs of a road that stayed the same still count, mark %d" % Hauls.mark(plain))


## A level road with one cow on it.
func _farm(cows: Array) -> Haul:
	var haul := Haul.new()
	root.add_child(haul)
	haul.build_from({"name": "Test", "place": "", "seed": 4, "rough": 0.05, "par": 60.0, "look": "pasture", "hour": "day", "load": "goats" if cows.size() > 1 else "dairy",
		"cows": cows, "sections": [{"kind": "run", "len": 120.0, "rise": 0.0}]}, 0)
	await _wait(0.8)
	haul.start()
	return haul


## Drives until something happens, or the time is up. Returns the seconds it took.
func _drive(haul: Haul, speed: float, limit: float, until: Callable) -> float:
	var clock := 0.0
	while clock < limit and not until.call():
		haul.steer(clampf((speed - haul.truck.speed) * 0.6, -1.0, 0.8), 0.0)
		await physics_frame
		clock += 1.0 / 120.0
	haul.steer(0.0, 0.0)
	return clock


func _patience() -> void:
	var haul: Haul = await _farm([42.0])
	var cow: Cow = haul.herd.cows[0]
	var told := [0]
	haul.herd.mooed.connect(func(_i: int, _f: float) -> void: told[0] += 1)
	await _drive(haul, 5.0, 20.0, func() -> bool: return haul.herd.ahead(haul.truck.global_position.x) < 6.0)
	_t.that(not cow.gone(), "she stays where she is as the truck comes")
	await _drive(haul, 0.0, 1.5, func() -> bool: return false)
	_t.that(not cow.gone() and cow.position.is_equal_approx(Vector3(42.0, cow.position.y, cow.spot.y)), "and for a while after it stopped")
	var took := await _drive(haul, 0.0, 9.0, func() -> bool: return not cow.blocks())
	_t.that(took < 6.5 and told[0] == 1, "then she walks off, after %.1f s, and says so" % took)
	_t.that(haul.herd.ahead(haul.truck.global_position.x) == INF, "the road is free")
	await _drive(haul, 5.0, 12.0, func() -> bool: return haul.truck.global_position.x > 50.0)
	_t.that(haul.truck.global_position.x > 50.0 and haul.cargo.manifest.aboard() == 14, "and the truck drives on with everything aboard")
	haul.queue_free()


func _horn() -> void:
	var haul: Haul = await _farm([60.0, 63.5])
	var fear: float = haul.cargo.herd[0].fear
	haul.honk()
	_t.that(not haul.herd.cows[0].gone(), "a horn too far away is not heard")
	await _drive(haul, 7.0, 20.0, func() -> bool: return haul.truck.global_position.x > 32.0)
	fear = haul.cargo.herd[0].fear
	haul.honk()
	_t.that(haul.herd.cows[0].gone() and haul.herd.cows[1].gone() and haul.herd.cows[1].went > haul.herd.cows[0].went, "both set out at the horn, one after the other")
	_t.that(haul.cargo.herd[0].fear > fear + 0.05, "goats aboard do not like it, %.2f after %.2f" % [haul.cargo.herd[0].fear, fear])
	var before: float = haul.cargo.herd[0].fear
	haul.honk()
	_t.that(haul.cargo.herd[0].fear == before, "nobody can lean on the horn")
	await _drive(haul, 7.0, 9.0, func() -> bool: return haul.truck.global_position.x > 66.0)
	_t.that(haul.truck.global_position.x > 66.0, "the truck needs not stop, it is at %.0f" % haul.truck.global_position.x)
	haul.queue_free()


func _bump() -> void:
	var haul: Haul = await _farm([60.0])
	var cow: Cow = haul.herd.cows[0]
	await _drive(haul, 12.0, 20.0, func() -> bool: return haul.herd.ahead(haul.truck.global_position.x) < 0.1)
	var speed := haul.truck.speed
	var at := cow.position
	await _wait(0.3)
	_t.that(speed > 6.0 and haul.truck.speed < 2.0, "she stops a truck that comes at %.0f km/h" % (speed * 3.6))
	_t.that(cow.position.distance_to(at) < 0.3, "without moving an inch")
	_t.that(cow.gone(), "but then she has had enough")
	haul.queue_free()


## The same in every try, and in the film of it.
func _again() -> void:
	var haul: Haul = await _farm([42.0])
	var cow: Cow = haul.herd.cows[0]
	var start := cow.transform
	await _drive(haul, 5.0, 20.0, func() -> bool: return haul.truck.global_position.x > 26.0)
	haul.honk()
	await _wait(2.0)
	var then := haul.herd.clock
	var there := cow.transform
	await _wait(1.5)
	haul.herd.show_at(then)
	_t.that(cow.position.distance_to(there.origin) < 0.02, "the film shows her where she was")
	haul.herd.show_at(0)
	_t.that(cow.transform.is_equal_approx(start), "at first on the road")
	_t.that(absi(haul.reel.ticks() - haul.herd.clock) <= 2, "film and cows have the same clock, %d and %d" % [haul.reel.ticks(), haul.herd.clock])
	haul.reset()
	_t.that(cow.transform.is_equal_approx(start) and not cow.gone(), "a new try finds her back on the road")
	haul.queue_free()
