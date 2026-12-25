class_name Haul
extends Node3D
## One delivery: the land, the truck, its load, and the rules for finishing or losing it.

signal ended(delivered: bool, why: String)
signal spilled(item: int)
signal honked

const START_X := 6.0

var index := 0
var info: Dictionary
var world: World
var truck: Truck
var cargo: Cargo
var eye: Eye
var view: TruckView
var time := 0.0
var running := false
var over := false
var delivered := false
var goal_x := 0.0
## This run as it is being driven, and the best one, if there is any to race.
var track := Track.new()
var rival: Track
var ghost: Ghost
## The film of this run, and what shows it.
var reel := Reel.new()
var replay := Replay.new(self)
## Every crate that broke, as [tick, body].
var breaks := []
var why := ""
## Pieces that have to go at once for a delivered haul to be worth seeing again.
const SPILL := 3
## The same for milk, as a share of all of it, and the litres that have to go within SLOP seconds to be
## felt as a loss.
const SPLASH := 0.12
const GULP := 30
const SLOP := 1.5
## Seconds between two calls of the horn.
const HORN := 0.9
## Seconds filmed after the end.
const OUTRO := 4.0
## Seconds without getting any further along the road.
var stuck := 0.0
## Shorter than this, in seconds, it is a hop and not a flight.
const HOP := 0.4
## The latest flight as (seconds, metres), and the longest one of this run in metres.
var flight := Vector2.ZERO
var farthest := 0.0
## How many flights there were in this run, and how long they took together.
var flights := 0
var aloft := 0.0
## The most that any goat was frightened.
var fright := 0.0
## Whether this run is in the logbook.
var booked := false

var _dust: Dust
var spray: Spray
var _puddles: Puddles
var birds: Birds
var gusts: Gusts
var _breath := 0.0
var _tipped := 0.0
var _furthest := 0.0
var _lift_off := 0.0
var _flying := false
var _crash := -1.0
var _since := 0.0
## When milk ran over, as far as it is not yet counted as a loss.
var _slops: Array[float] = []


func build(index_: int, quality: int) -> void:
	index = index_
	build_from(Hauls.ALL[index], quality)


func build_from(info_: Dictionary, quality: int) -> void:
	info = info_
	world = World.new()
	add_child(world)
	world.build(info, quality)
	goal_x = world.road.length - 24.0
	birds = Birds.new()
	add_child(birds)
	birds.build(info, world.ground)
	gusts = Gusts.new()
	add_child(gusts)
	gusts.build(world.road, world.ground, world.look, world.timber)
	eye = Eye.new()
	eye.ground = world.ground
	add_child(eye)
	add_child(replay)
	spilled.connect(func(_item: int) -> void: cue(1.0, "lost"))
	reset()


func progress() -> float:
	return clampf((truck.global_position.x - START_X) / (goal_x - START_X), 0.0, 1.0)


## Puts a fresh truck with a full load at the start.
func reset() -> void:
	replay.stop()
	if truck:
		truck.queue_free()
		cargo.queue_free()
		_dust.queue_free()
		_puddles.queue_free()
	birds.reset()
	gusts.reset()
	world.village.reset()
	_breath = 0.0
	time = 0.0
	running = false
	over = false
	stuck = 0.0
	flight = Vector2.ZERO
	farthest = 0.0
	flights = 0
	aloft = 0.0
	fright = 0.0
	booked = false
	_flying = false
	_tipped = 0.0
	track = Track.new()
	reel = Reel.new()
	breaks.clear()
	why = ""
	_crash = -1.0
	_since = 0.0
	_slops.clear()
	if ghost:
		ghost.shown = 0.0
		ghost.hide()
	truck = Truck.new()
	add_child(truck)
	truck.road = world.road
	truck.hold(Vector3(START_X, world.road.height(START_X) + 0.05, 0.0))
	_furthest = START_X
	view = TruckView.new()
	truck.add_child(view)
	view.dress(truck, world.look)
	var dust := Dust.new()
	add_child(dust)
	dust.raise(truck, Spray.MIST if world.pools else world.look.dust, 0.45 if world.pools else world.look.wet)
	_dust = dust
	spray = null
	if world.pools:
		spray = Spray.new()
		dust.add_child(spray)
		spray.begin(truck, world.pools)
	truck.thumped.connect(cue.bind("thump"))
	_puddles = Puddles.new()
	add_child(_puddles)
	cargo = Cargo.new()
	add_child(cargo)
	cargo.stow(truck, _freight, info.get("load", "dairy"))
	cargo.dropped.connect(func(item: int, _body: RigidBody3D) -> void:
		reel.lose(item, Cargo.GRACE)
		spilled.emit(item))
	cargo.broke.connect(func(item: int, body: RigidBody3D) -> void:
		reel.lose(item, 0.0)
		breaks.append([reel.ticks(), body])
		shell(body, true, true)
		spilled.emit(item))
	cargo.poured.connect(_on_poured)
	view.let_down(truck.open)
	world.herd.look_at_truck(truck)
	eye.truck = truck
	eye.snap()


## A few drops go unnoticed; much at once is a loss like any other.
func _on_poured(unit: int) -> void:
	reel.lose(unit, 0.0)
	_wet_road()
	_slops = _slops.filter(func(at: float) -> bool: return time - at < SLOP)
	_slops.append(time)
	if _slops.size() * cargo.manifest.unit >= GULP:
		_slops.clear()
		spilled.emit(unit)


## Leaves what ran over on the road below the end of the vat where it did.
func _wet_road() -> void:
	var ahead := cargo.milk.over.y > cargo.milk.over.x
	var at := truck.global_transform * (Milk.SPOT + Vector3(1.0 if ahead else -1.0, 0.0, (_slops.size() % 3 - 1) * 0.3))
	at.y = world.road.height(at.x)
	_puddles.add(at, atan(world.road.slope(at.x)), birds.clock)


## Sends the best run along, or nobody.
func race(rival_: Track) -> void:
	rival = rival_
	if rival and ghost == null:
		ghost = Ghost.new(world.look)
		add_child(ghost)


## Seconds behind the best run at this point of the road, less than nothing when ahead of it.
func gap() -> float:
	return time - rival.time_at(truck.global_position.x) if rival else NAN


func _freight(kind: String, number: int) -> Node3D:
	if kind == "goat":
		return GoatView.new(number)
	if kind == "log":
		return LogView.new(number)
	if kind == "milk":
		return MilkView.new()
	var node := MeshInstance3D.new()
	var name := kind.capitalize()
	node.mesh = Materials.meshes("res://cargo/eggs.glb" if kind == "crate" else "res://cargo/cargo.glb")[name]
	node.material_override = Materials.skin("res://cargo/skin/" + name)
	if kind == "cheese":
		node.scale = Vector3(Cargo.KINDS.cheese.r / 0.30, Cargo.KINDS.cheese.tall / 0.17, Cargo.KINDS.cheese.r / 0.30)
	return node


## A ruined crate looks the part, and splashes as it breaks.
func shell(body: RigidBody3D, broken: bool, splash := false) -> void:
	for node in body.get_children():
		if node is MeshInstance3D:
			var name := "Broken" if broken else "Crate"
			node.mesh = Materials.meshes("res://cargo/eggs.glb")[name]
			node.material_override = Materials.skin("res://cargo/skin/" + name)
			node.rotation.y = PI * (body.get_index() % 2) if broken else 0.0
			if splash:
				body.add_child(Splash.new())


## Whether this tick goes on the film: all of the run, and what still rolls about after it.
func filming() -> bool:
	return running or (over and _since < OUTRO and not replay.rolling)


## Those who live by the road, and the milk on it, as they were at a tick of the run.
func show_neighbours(at: float) -> void:
	birds.show_at(at)
	gusts.show_at(at)
	_puddles.show_at(at)


## Something that is felt in the cab: now, and again when the film is shown.
func cue(force: float, what: String) -> void:
	if filming():
		reel.cue(what, force)
	act(what, force)


func act(what: String, force: float) -> void:
	if what == "thump":
		eye.thump(force * (0.45 if replay.rolling else 1.0))
	view.driver.react(what, force)


## What the driver thinks of how it ended.
func mood() -> String:
	return "glad" if delivered and cargo.manifest.medal(time, info.par) > 0 else "sorry"


## What to show again, if anything was lost.
func moment() -> Dictionary:
	return reel.moment(_crash)


## Whether it is worth showing unasked.
func worth() -> bool:
	var seen := moment()
	var many := cargo.manifest.total * SPLASH if cargo.milk else float(SPILL)
	return not seen.is_empty() and (not delivered or seen.items.size() >= many)


## What this run adds to the logbook, as far as it has come.
func account() -> Dictionary:
	var m := cargo.manifest
	var lost := {}
	var carried := {}
	if cargo.milk:
		carried.milk = m.total * m.unit
		if m.lost() > 0:
			lost.milk = m.lost() * m.unit
	for i in cargo.items.size():
		var kind: String = cargo.items[i].get_meta("kind")
		carried[kind] = carried.get(kind, 0) + 1
		if m.fell(i):
			lost[kind] = lost.get(kind, 0) + 1
	return {"name": info.name, "over": over, "delivered": delivered, "metres": _furthest - START_X, "seconds": time,
		"aloft": aloft, "flights": flights, "farthest": farthest, "lost": lost,
		"carried": carried, "aboard": m.aboard(), "total": m.total, "windy": not gusts.spans.is_empty(), "fright": fright}


func start() -> void:
	running = true
	truck.parked = false
	cargo.counting = true


## Sounds the horn. It needs a moment before it sounds again.
func honk() -> void:
	if _breath > 0.0 or over:
		return
	_breath = HORN
	honked.emit()
	if running:
		world.herd.honk(truck.global_position.x)
		birds.honk(truck.global_position.x)
		for goat in cargo.herd:
			goat.hear(0.10)


func steer(pedal: float, lean: float) -> void:
	truck.pedal = pedal if running else 0.0
	truck.lean = lean if running else 0.0


func _physics_process(dt: float) -> void:
	if truck == null:
		return
	world.follow(truck)
	if ghost:
		ghost.follow(rival, time, running, truck, dt)
	_breath = maxf(_breath - dt, 0.0)
	if (running or over) and not replay.rolling:
		birds.tick(truck)
		gusts.tick(cargo)
	if filming():
		reel.note(truck, cargo)
		if over:
			_since += dt
	if not running or over:
		return
	time += dt
	for goat in cargo.herd:
		fright = maxf(fright, goat.fear)
	var x := truck.global_position.x
	track.note(time, [x, truck.global_position.y, truck.global_rotation.z] + truck.wheels.map(func(w: Dictionary) -> float: return w.drop))
	if truck.on_ground():
		_lift_off = x
		_flying = false
	elif truck.airborne > HOP:
		# The start of it only counts once it is known to be no hop.
		aloft += dt if _flying else truck.airborne
		flights += int(not _flying)
		_flying = true
		flight = Vector2(truck.airborne, x - _lift_off)
		farthest = maxf(farthest, flight.y)
	_tipped = _tipped + dt if truck.global_basis.y.y < 0.25 and truck.linear_velocity.length() < 1.5 else 0.0
	if x > _furthest + 0.5:
		_furthest = x
		stuck = 0.0
	else:
		stuck += dt
	if x >= goal_x:
		_finish(true, "")
	elif cargo.manifest.aboard() == 0:
		_finish(false, "Nothing left to deliver")
	elif _tipped > 1.6:
		# The end of the tumble, a little before it lay still.
		_crash = reel.ticks() - (_tipped + Reel.MARGIN) * Reel.RATE
		_finish(false, "Wheels up")
	elif truck.global_position.y < world.road.height(x) - 2.0:
		_crash = reel.ticks()
		_finish(false, "Through the bridge")


func _finish(delivered_: bool, why_: String) -> void:
	delivered = delivered_
	why = why_
	over = true
	running = false
	track.close(time, cargo.manifest.score(time, info.par), cargo.manifest.aboard(), cargo.manifest.total)
	cargo.counting = false
	truck.parked = true
	truck.lean = 0.0
	cue(1.0, mood())
	if mood() == "glad":
		world.village.greet()
	ended.emit(delivered, why)
