extends SceneTree
## Long logs: they lie loose over the open tailgate, slide out for as long as the truck hangs on a
## steep climb, and come forward again when it brakes.

var _t := Check.new()
var _place: Node3D
var _truck: Truck
var _cargo: Cargo


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await _lying()
	await _climbing()
	await _braking()
	await _closed()
	_t.finish(self)


func _wait(seconds: float) -> void:
	for i in int(seconds * 120.0):
		await physics_frame


## A loaded truck at rest at x on a road of its own.
func _load_up(kind: String, sections: Array, x: float) -> void:
	if _place:
		_place.queue_free()
		await process_frame
	_place = Node3D.new()
	root.add_child(_place)
	var road := RouteProfile.new(sections, 3, 0.0)
	var land := RouteTerrain.new()
	_place.add_child(land)
	land.build(RouteGround.new(road, 3, "pasture"), null)
	_truck = Truck.new()
	_place.add_child(_truck)
	_truck.road = road
	_truck.hold(Vector3(x, road.height(x) + 0.06, 0.0))
	_cargo = Cargo.new()
	_place.add_child(_cargo)
	_cargo.stow(_truck, func(_kind: String, _i: int) -> Node3D: return null, kind)
	await _wait(1.5)
	_cargo.counting = true
	_truck.parked = false


## How far the logs have slid on average, from where they were loaded.
func _slid() -> float:
	var sum := 0.0
	for i in _cargo.items.size():
		sum += _cargo.slid(i)
	return sum / _cargo.items.size()


func _front() -> float:
	return _truck.wheels.reduce(func(sum: float, w: Dictionary) -> float: return sum + (w.load if w.at.x > 0.0 else 0.0), 0.0)


func _lying() -> void:
	await _load_up("dairy", [{"kind": "run", "len": 80.0}], 20.0)
	var usual := _front()
	await _load_up("timber", [{"kind": "run", "len": 80.0}], 20.0)
	var home := _truck.global_transform.affine_inverse()
	_t.that(_cargo.items.size() >= 9 and _cargo.items.all(func(b: RigidBody3D) -> bool: return b.get_meta("kind") == "log"), "a load of timber is %d logs" % _cargo.items.size())
	_t.that(_cargo.items.all(func(b: RigidBody3D) -> bool: return absf((home.basis * b.global_basis.x).x) > 0.98), "they lie along the truck")
	var out := _cargo.items.map(func(b: RigidBody3D) -> float: return Truck.BED.position.x - (home * b.to_global(Vector3.LEFT * Cargo.KINDS.log.size.x * 0.5)).x)
	_t.that(out.min() > 1.4, "every one sticks out over the back, by %.1f m and more" % out.min())
	_t.that(_slid() < 0.05, "at rest they stay where they were loaded, slid %.2f m" % _slid())
	_t.that(_truck.open, "the tailgate is down")
	_t.that(_front() < usual * 0.97, "they take weight off the front wheels, %.0f N and not %.0f" % [_front(), usual])


## Climbs a steep hill at this speed, and stops for a while in the middle of it if told to.
func _climb(haste: float, rest := 0.0) -> float:
	await _load_up("timber", [{"kind": "run", "len": 50.0}, {"kind": "run", "len": 40.0, "rise": 10.0}, {"kind": "run", "len": 60.0}], 12.0)
	for i in 2400:
		var x := _truck.global_position.x
		if rest > 0.0 and x > 69.0:
			_truck.parked = true
			rest -= 1.0 / 120.0
		else:
			_truck.parked = false
		_truck.pedal = clampf((haste - _truck.speed) * 0.8, 0.0, 1.0)
		await physics_frame
		if x > 84.0:
			break
	return _slid()


func _climbing() -> void:
	var quick := await _climb(9.0)
	_t.that(_truck.global_position.x > 84.0, "a run-up carries them over a steep hill, to %.0f m" % _truck.global_position.x)
	_t.that(_cargo.manifest.lost() == 0, "with every log, %d lost" % _cargo.manifest.lost())
	var slow := await _climb(9.0, 3.0)
	_t.that(slow > quick + 0.15, "whoever stops on it and starts again sees them slide out, by %.2f m and not %.2f" % [slow, quick])


func _braking() -> void:
	await _load_up("timber", [{"kind": "run", "len": 160.0}], 12.0)
	for body in _cargo.items:
		body.global_position.x -= 0.45
	await _wait(0.5)
	var before := _slid()
	_t.that(before > 0.4, "logs that have slid are told apart, %.2f m" % before)
	while _truck.speed < 9.0 and _truck.global_position.x < 120.0:
		_truck.pedal = 0.45
		await physics_frame
	var rolling := _slid()
	for i in 240:
		_truck.pedal = -1.0 if _truck.speed > 0.3 else 0.0
		await physics_frame
	_t.that(_slid() < rolling - 0.15, "braking sends them forward again, from %.2f to %.2f m" % [rolling, _slid()])


func _closed() -> void:
	await _load_up("dairy", [{"kind": "run", "len": 80.0}], 20.0)
	_t.that(not _truck.open, "other loads keep the tailgate up")
	_t.that(_cargo.slid(0) == 0.0, "and only logs are said to slide")
