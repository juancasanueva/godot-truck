class_name Haul
extends Node3D
## One delivery: the land, the truck, its load, and the rules for finishing or losing it.

signal ended(delivered: bool, why: String)
signal spilled(item: int)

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
var goal_x := 0.0
## This run as it is being driven, and the best one, if there is any to race.
var track := Track.new()
var rival: Track
var ghost: Ghost
## Seconds without getting any further along the road.
var stuck := 0.0

var _dust: Dust
var _tipped := 0.0
var _furthest := 0.0


func build(index_: int, quality: int) -> void:
	index = index_
	build_from(Hauls.ALL[index], quality)


func build_from(info_: Dictionary, quality: int) -> void:
	info = info_
	world = World.new()
	add_child(world)
	world.build(info, quality)
	goal_x = world.road.length - 24.0
	eye = Eye.new()
	eye.ground = world.ground
	add_child(eye)
	reset()


func progress() -> float:
	return clampf((truck.global_position.x - START_X) / (goal_x - START_X), 0.0, 1.0)


## Puts a fresh truck with a full load at the start.
func reset() -> void:
	if truck:
		truck.queue_free()
		cargo.queue_free()
		_dust.queue_free()
	time = 0.0
	running = false
	over = false
	stuck = 0.0
	_tipped = 0.0
	track = Track.new()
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
	dust.raise(truck, world.look.dust, world.look.wet)
	_dust = dust
	truck.landed.connect(eye.jolt)
	cargo = Cargo.new()
	add_child(cargo)
	cargo.stow(truck, _freight, info.get("load", "dairy"))
	cargo.dropped.connect(func(item: int, _body: RigidBody3D) -> void: spilled.emit(item))
	cargo.broke.connect(func(item: int, body: RigidBody3D) -> void:
		_spoil(body)
		spilled.emit(item))
	eye.truck = truck
	eye.snap()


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
	var node := MeshInstance3D.new()
	var name := kind.capitalize()
	node.mesh = Materials.meshes("res://cargo/eggs.glb" if kind == "crate" else "res://cargo/cargo.glb")[name]
	node.material_override = Materials.skin("res://cargo/skin/" + name)
	if kind == "cheese":
		node.scale = Vector3(Cargo.KINDS.cheese.r / 0.30, Cargo.KINDS.cheese.tall / 0.17, Cargo.KINDS.cheese.r / 0.30)
	return node


## A ruined crate looks the part, and splashes.
func _spoil(body: RigidBody3D) -> void:
	for node in body.get_children():
		if node is MeshInstance3D:
			node.mesh = Materials.meshes("res://cargo/eggs.glb").Broken
			node.material_override = Materials.skin("res://cargo/skin/Broken")
			node.rotation.y = PI * (body.get_index() % 2)
			body.add_child(Splash.new())


func start() -> void:
	running = true
	truck.parked = false
	cargo.counting = true


func steer(pedal: float, lean: float) -> void:
	truck.pedal = pedal if running else 0.0
	truck.lean = lean if running else 0.0


func _physics_process(dt: float) -> void:
	if truck == null:
		return
	world.follow(truck)
	if ghost:
		ghost.follow(rival, time, running, truck, dt)
	if not running or over:
		return
	time += dt
	var x := truck.global_position.x
	track.note(time, [x, truck.global_position.y, truck.global_rotation.z] + truck.wheels.map(func(w: Dictionary) -> float: return w.drop))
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
		_finish(false, "Wheels up")
	elif truck.global_position.y < world.road.height(x) - 2.0:
		_finish(false, "Through the bridge")


func _finish(delivered: bool, why: String) -> void:
	over = true
	running = false
	track.close(time, cargo.manifest.score(time, info.par), cargo.manifest.aboard(), cargo.manifest.total)
	cargo.counting = false
	truck.parked = true
	truck.lean = 0.0
	ended.emit(delivered, why)
