extends SceneTree
## An open vat of milk: it sloshes with every push of the truck, and what stands above the rim is lost.

const G := Vector2(0.0, -9.8)

var _t := Check.new()
var _place: Node3D
var _truck: Truck
var _cargo: Cargo


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_still()
	_pushed()
	_swinging()
	_thrown()
	await _weighing()
	await _counting()
	await _crashing()
	await _filming()
	_t.finish(self)


## A vat on its own, felt by hand: how it is after so many seconds of this pull.
func _feel(milk: Milk, pull: Vector2, seconds: float) -> void:
	for i in int(seconds * 120.0):
		milk.step(pull, 1.0 / 120.0)


func _still() -> void:
	var milk := Milk.new()
	_feel(milk, G, 3.0)
	_t.near(milk.litres, Milk.FULL, 0.01, "milk at rest stays where it is")
	_t.near(milk.level(-1.0), milk.level(1.0), 0.002, "and lies flat")
	_t.near(milk.held(), milk.litres, 0.5, "the levels hold as many litres as are said to be there")
	_t.that(milk.level(0.0) < Milk.RIM - 0.3, "there is room up to the rim, %.2f m" % (Milk.RIM - milk.level(0.0)))
	milk.free()


## Pushes a full vat for a second, as a truck does that speeds up (less than nothing: brakes).
func _push(pull: float) -> Array:
	var milk := Milk.new()
	_feel(milk, Vector2(-pull, -9.8), 1.0)
	var tilt := milk.level(-1.0) - milk.level(1.0)
	_feel(milk, G, 4.0)
	var lost := Milk.FULL - milk.litres
	var same := absf(milk.held() - milk.litres) < 0.5
	milk.free()
	return [tilt, lost, same]


func _pushed() -> void:
	var soft := _push(1.5)
	_t.that(soft[0] > 0.1, "speeding up sends the milk to the back, %.2f m higher there" % soft[0])
	_t.that(soft[1] == 0.0, "a gentle start spills nothing, %.1f l" % soft[1])
	var brake := _push(-1.5)
	_t.that(brake[0] < -0.1 and brake[1] == 0.0, "braking sends it to the front, and gentle braking spills nothing")
	var hard := _push(-6.0)
	_t.that(hard[1] > 20.0 and hard[1] < Milk.FULL * 0.5, "hard braking spills some of it, %.0f l" % hard[1])
	_t.that(hard[2], "no milk is made or lost in the waves")


func _swinging() -> void:
	var milk := Milk.new()
	_feel(milk, Vector2(3.0, -9.8), 0.5)
	var turns := 0
	var was := 0.0
	var high := 0.0
	for i in 480:
		milk.step(G, 1.0 / 120.0)
		var now := milk.level(1.0) - milk.level(-1.0)
		if now * was < 0.0:
			turns += 1
		if i > 360:
			high = maxf(high, absf(now))
		if now != 0.0:
			was = now
	_t.that(turns >= 4 and turns <= 12, "it swings to and fro after a push, %d times in 4 s" % turns)
	_t.that(high < 0.25, "and calms down, %.2f m after 3 s" % high)
	milk.free()


func _thrown() -> void:
	var milk := Milk.new()
	_feel(milk, Vector2(0.0, 1.5), 0.2)
	_feel(milk, G, 3.0)
	_t.that(milk.litres > Milk.FULL - 5.0, "a truck that drops away over a crest leaves the milk in the vat, %.0f l left" % milk.litres)
	_feel(milk, Vector2.ZERO, 0.5)
	_feel(milk, Vector2(0.0, -30.0), 0.08)
	_feel(milk, G, 3.0)
	var soft := Milk.FULL - milk.litres
	_feel(milk, Vector2.ZERO, 0.8)
	_feel(milk, Vector2(0.0, -75.0), 0.10)
	_feel(milk, G, 3.0)
	_t.that(soft < 5.0, "a soft landing spills nothing, %.1f l" % soft)
	_t.that(Milk.FULL - milk.litres > soft + 20.0, "a hard landing throws some out, %.0f l" % (Milk.FULL - milk.litres))
	_feel(milk, Vector2(0.0, 9.8), 1.5)
	_t.that(milk.litres < 20.0, "and upside down it is gone, %.0f l left" % milk.litres)
	milk.free()


func _wait(seconds: float) -> void:
	for i in int(seconds * 120.0):
		await physics_frame


func _load_up(kind: String) -> void:
	if _place:
		_place.queue_free()
		await process_frame
	_place = Node3D.new()
	root.add_child(_place)
	var road := RouteProfile.new([{"kind": "run", "len": 300.0}], 3, 0.0)
	var land := RouteTerrain.new()
	_place.add_child(land)
	land.build(RouteGround.new(road, 3, "pasture"), null)
	_truck = Truck.new()
	_place.add_child(_truck)
	_truck.road = road
	_truck.hold(Vector3(20.0, 0.06, 0.0))
	_cargo = Cargo.new()
	_place.add_child(_cargo)
	_cargo.stow(_truck, func(_kind: String, _i: int) -> Node3D: return null, kind)
	await _wait(1.5)
	_cargo.counting = true
	_truck.parked = false


func _pressed() -> float:
	return _truck.wheels.reduce(func(sum: float, w: Dictionary) -> float: return sum + w.load, 0.0)


func _weighing() -> void:
	await _load_up("dairy")
	_t.that(_cargo.milk == null, "other loads have no vat")
	var light := _truck.mass
	await _load_up("milk")
	_t.that(_cargo.milk != null and _cargo.items.is_empty(), "a load of milk is a vat and nothing loose")
	_t.that(_truck.mass > light + 800.0, "the truck carries its weight, %.0f kg" % (_truck.mass - light))
	_t.near(_pressed(), _truck.mass * 9.8, 900.0, "and so do the wheels")
	_t.near(_truck.global_position.y, 0.0, 0.2, "without sinking to the ground")


## Speeds up and stands on the brake, again and again.
func _counting() -> void:
	var told: Array[float] = []
	_cargo.poured.connect(func(_unit: int) -> void: told.append(Engine.get_physics_frames() / 120.0))
	var full := _cargo.manifest.aboard()
	_t.that(full * _cargo.manifest.unit == int(Milk.FULL), "the note counts %d litres" % (full * _cargo.manifest.unit))
	for k in 3:
		while _truck.speed < 8.0:
			_truck.pedal = 1.0
			await physics_frame
		for i in 300:
			_truck.pedal = -1.0 if _truck.speed > 0.3 else 0.0
			await physics_frame
	var lost := _cargo.manifest.lost()
	_t.that(lost > 2, "three hard stops spill %d litres" % (lost * _cargo.manifest.unit))
	_t.near(lost * _cargo.manifest.unit, Milk.FULL - _cargo.milk.litres, 10.0, "as many as are missing from the vat")
	_t.that(told.size() == lost and told[-1] - told[0] > 1.0, "they go little by little, over %.1f s" % (told[-1] - told[0] if told else 0.0))
	_t.near(_truck.mass, 2700.0 + Milk.IRON + _cargo.milk.litres, 30.0, "the truck gets lighter")


func _filming() -> void:
	var reel := Reel.new()
	_cargo.milk.step(Vector2(8.0, -9.8), 0.1)
	reel.note(_truck, _cargo)
	var was := _cargo.milk.levels.duplicate()
	var litres := _cargo.milk.litres
	for i in 200:
		await physics_frame
		reel.note(_truck, _cargo)
	reel.put(0.0, _truck, _cargo)
	var off := 0.0
	for i in was.size():
		off = maxf(off, absf(was[i] - _cargo.milk.levels[i]))
	_t.that(off < 0.001 and absf(litres - _cargo.milk.litres) < 0.1, "the film shows the milk as it was, %.4f m off" % off)


## Litres lost in a fall from a height.
func _fall(height: float) -> float:
	await _load_up("milk")
	_truck.parked = true
	_truck.global_position.y += height
	await _wait(3.0)
	return Milk.FULL - _cargo.milk.litres


func _crashing() -> void:
	var soft := await _fall(1.5)
	var hard := await _fall(9.0)
	print("crashing: %.0f and %.0f litres" % [soft, hard])
	_t.that(soft < 60.0, "a landing keeps most of the milk, %.0f litres gone" % soft)
	_t.that(hard > soft + 150.0, "one as hard as a crash throws it over the rim, %.0f litres gone" % hard)
