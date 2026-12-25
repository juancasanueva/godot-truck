extends SceneTree
## The springs hold the truck up and soak up a hit. They must not throw it back.

const STEP := 1.0 / 120.0
## The first hills of Owl Hollow as they were in December 2026, taken with the gas held down.
const HILLS := [
	{"kind": "run", "len": 26.0, "rise": 0.0},
	{"kind": "run", "len": 24.0, "rise": -4.0},
	{"kind": "hollow", "len": 24.0, "amp": 3.0},
	{"kind": "hill", "len": 22.0, "amp": 2.9, "top": 0.52},
	{"kind": "hill", "len": 24.0, "amp": 3.5, "top": 0.52},
	{"kind": "logs", "len": 18.0, "n": 6, "up": 0.22},
	{"kind": "mud", "len": 24.0, "rise": 0.8},
	{"kind": "hill", "len": 24.0, "amp": 3.5, "top": 0.52, "rise": 1.0},
	{"kind": "run", "len": 40.0, "rise": 0.0},
]
const FLAT := [{"kind": "run", "len": 80.0, "rise": 0.0}]
## Starts, in metres apart. One run alone is luck.
const STARTS := [0.0, 0.17, 0.41, 0.8]

var _t := Check.new()
var _world: Node3D
var _truck: Truck
var _road: RouteProfile


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _rest()
	await _bounce()
	await _nose()
	_t.finish(self)


func _place(sections: Array, at: float) -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_road = RouteProfile.new(sections, 3, 0.0)
	var land := RouteTerrain.new()
	_world.add_child(land)
	land.build(RouteGround.new(_road, 3, "pasture"), null)
	_truck = Truck.new()
	_world.add_child(_truck)
	_truck.road = _road
	_truck.hold(Vector3(at, _road.height(at) + 0.05, 0.0))
	for i in 120:
		await physics_frame


func _clear() -> void:
	_world.queue_free()
	await process_frame


func _rest() -> void:
	await _place(FLAT, 30.0)
	_t.that(_truck.linear_velocity.length() < 0.02, "a parked truck stands still")
	_t.near(_truck.global_position.y, _road.height(30.0), 0.12, "at its usual height")
	await _clear()


## How far a truck that falls from a height comes up again.
func _bounce() -> void:
	for height: float in [1.0, 2.0, 3.5]:
		await _place(FLAT, 30.0)
		var still := _truck.global_position.y
		_truck.global_position.y += height
		var low := INF
		var again := 0.0
		for i in 360:
			await physics_frame
			low = minf(low, _truck.global_position.y)
			if low < still:
				again = maxf(again, _truck.global_position.y - still)
		_t.that(again < height * 0.12, "a fall of %.1f m is soaked up, the truck comes up %.2f m" % [height, again])
		_t.near(_truck.global_position.y, still, 0.02, "and stands as before")
		await _clear()


## The truck follows the curve of its jump like an arrow, with the gas held down and without. The nose may be
## neither up nor down for long. Whoever leans is stronger than that.
func _nose() -> void:
	for held: bool in [true, false]:
		var how := "with the gas held" if held else "without gas in the air"
		var run := await _hills(0.0, held)
		print("%s: nose up %.2f s, down %.2f s, from %.0f to %.0f degrees, %d over" % [how, run.up, run.down, run.low, run.high, run.over])
		_t.that(run.over == 0, "%s: %d of %d runs over the hills end upside down" % [how, run.over, STARTS.size()])
		_t.that(run.up < 0.3, "%s: the nose is not up for long, %.1f s" % [how, run.up])
		_t.that(run.down < 0.15, "%s: nor down, %.1f s" % [how, run.down])
		_t.that(run.low > -25.0 and run.high < 28.0, "%s: nor far, from %.0f to %.0f degrees" % [how, run.low, run.high])
	var back := await _hills(1.0, true)
	_t.that(back.high > 50.0, "leaning back lifts it all the same, %.0f degrees" % back.high)
	var front := await _hills(-1.0, false)
	_t.that(front.low < -40.0, "leaning forward lowers it, %.0f degrees" % front.low)


## Drives over the hills from each start. Tells how long the nose was up and down at most with the front wheels
## off the road, how far it went, and how many trucks ended upside down.
func _hills(lean: float, held: bool) -> Dictionary:
	var most := {"up": 0.0, "down": 0.0, "high": 0.0, "low": 0.0, "over": 0}
	for start: float in STARTS:
		await _place(HILLS, 8.0 + start)
		_truck.parked = false
		_truck.lean = lean
		var up := 0.0
		var down := 0.0
		for i in 4800:
			_truck.pedal = 1.0 if held or _truck.airborne < 0.1 and _truck.speed < 13.0 else 0.0
			await physics_frame
			var front: bool = _truck.wheels[0].touch or _truck.wheels[1].touch
			var tilt := 0.0 if front else _truck.tilt()
			up = up + STEP if tilt > 15.0 else 0.0
			down = down + STEP if tilt < -15.0 else 0.0
			most.up = maxf(most.up, up)
			most.down = maxf(most.down, down)
			most.high = maxf(most.high, tilt)
			most.low = minf(most.low, tilt)
			if _truck.global_basis.y.y < 0.25:
				most.over += 1
				break
			if _truck.global_position.x > _road.length - 20.0:
				break
		await _clear()
	return most
