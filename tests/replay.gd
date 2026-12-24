extends SceneTree
## Playing a run back: what is shown is what happened, and afterwards everything is as it was.

var _t := Check.new()
var _haul: Haul
## Every tick as it really was: the truck and all pieces.
var _real := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_haul = Haul.new()
	root.add_child(_haul)
	var info: Dictionary = Hauls.ALL[0].duplicate()
	info.load = "farm"
	_haul.build_from(info, 0)
	await _drive()
	_t.that(_haul.moment().is_empty() and _haul.worth() == false, "nothing lost, nothing to show")
	await _spill()
	await _play()
	await _again()
	await _crash()
	_t.finish(self)


func _all() -> Array:
	return [_haul.truck] + _haul.cargo.items


func _look() -> Array:
	return _all().map(func(b: Node3D) -> Transform3D: return b.global_transform)


## Lets time pass, and remembers what it looked like at each tick.
func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
		if _haul.filming():
			_real[_haul.reel.ticks()] = _look()


func _drive() -> void:
	_haul.reset()
	_real.clear()
	await physics_frame
	_haul.start()
	_haul.steer(0.6, 0.0)
	await _wait(300)


## Four pieces fly off, among them eggs, one breaks where it stands, and the truck reaches the gate.
func _spill() -> void:
	for i: int in [0, 1, 9, 10]:
		_haul.cargo.items[i].linear_velocity += Vector3(-1.0, 5.5, 5.0 + i * 0.1)
	_haul.cargo.items[4].linear_velocity.y += 14.0
	_haul.reel.hear("crack1", 0.5, 1.0)
	await _wait(170)
	_t.that(_haul.cargo.manifest.lost() >= 5, "the test loses something, %d" % _haul.cargo.manifest.lost())
	_haul._finish(true, "")
	await _wait(100)


func _whole(item: int) -> bool:
	for node in _haul.cargo.items[item].get_children():
		if node is MeshInstance3D:
			return node.mesh == Materials.meshes("res://cargo/eggs.glb").Crate
	return false


func _play() -> void:
	_t.that(_haul.worth(), "a big spill is worth seeing again")
	var moment := _haul.moment()
	var broken := range(_haul.cargo.items.size()).filter(func(i: int) -> bool: return _haul.cargo.manifest.broken(i))
	var aboard := _haul.cargo.manifest.aboard()
	var track := _haul.track.size()
	var ticks := _haul.reel.ticks()
	var before := _look()
	var speeds := _all().map(func(b: RigidBody3D) -> Vector3: return b.linear_velocity)
	_t.that(not broken.is_empty() and broken.all(func(i: int) -> bool: return not _whole(i)), "broken crates look broken")
	var heard := []
	_haul.replay.heard.connect(func(name: String, _level: float, _pitch: float) -> void: heard.append(name))
	var ended := [0]
	var let_go := []
	_haul.replay.done.connect(func() -> void:
		ended[0] += 1
		let_go.assign(_all().map(func(b: RigidBody3D) -> Vector3: return b.linear_velocity)))
	_haul.replay.roll(moment)
	_t.that(_haul.replay.rolling, "the film rolls")
	_t.that(broken.all(func(i: int) -> bool: return _whole(i)), "at its beginning nothing is broken yet")
	var off := 0.0
	var slowest := 1.0
	var frames := 0
	while _haul.replay.rolling and frames < 4000:
		await physics_frame
		if not _haul.replay.rolling:
			break
		frames += 1
		slowest = minf(slowest, Engine.time_scale)
		var at := _haul.replay.head
		var i := mini(int(at), ticks - 2)
		var now := _look()
		for k in now.size():
			off = maxf(off, now[k].origin.distance_to(_real[i][k].origin.lerp(_real[i + 1][k].origin, at - i)))
	_t.that(off < 0.02, "every piece is where it was, off by %.3f m" % off)
	_t.that(slowest < 0.45, "slow motion, %.2f" % slowest)
	var seconds := frames / 120.0
	_t.that(seconds > 4.0 and seconds < 11.0, "long enough to see and short enough to bear, %.1f s" % seconds)
	_t.that("crack1" in heard, "it sounds as it did")
	_t.that(ended[0] == 1, "it says once that it is over")
	_t.that(broken.all(func(i: int) -> bool: return not _whole(i)), "the crates are broken again")
	_t.that(Engine.time_scale == 1.0 and AudioServer.playback_speed_scale == 1.0, "time runs as always")
	var after := _look()
	var moved := 0.0
	for k in after.size():
		moved = maxf(moved, after[k].origin.distance_to(before[k].origin))
	_t.that(moved < 0.1, "everything lies where it lay, off by %.3f m" % moved)
	_t.that(_all().all(func(b: RigidBody3D) -> bool: return not b.freeze and b.is_physics_processing() == (b is Truck or b is Goat)), "and is free to move again")
	_t.that(let_go == speeds, "with the speed it had")
	_t.that(_haul.cargo.manifest.aboard() == aboard and _haul.track.size() == track and _haul.reel.ticks() - ticks < 3, "nothing is counted twice")
	_t.that(_haul.truck.parked and _haul.over and not _haul.running, "the haul is still over")


## It can be stopped at any time, and a new run starts clean.
func _again() -> void:
	_haul.replay.roll(_haul.moment())
	for i in 30:
		await physics_frame
	_haul.replay.stop()
	_t.that(not _haul.replay.rolling and Engine.time_scale == 1.0, "it can be stopped")
	_haul.replay.stop()
	_haul.replay.roll(_haul.moment())
	for i in 30:
		await physics_frame
	_haul.reset()
	_t.that(not _haul.replay.rolling and Engine.time_scale == 1.0 and AudioServer.playback_speed_scale == 1.0, "a new run stops the film")
	_t.that(_haul.reel.ticks() == 0 and _haul.moment().is_empty(), "and begins a new one")
	for i in 60:
		await physics_frame
	_t.that(_haul.cargo.items.all(func(b: RigidBody3D) -> bool: return not b.freeze), "with a load that moves")


## A lost haul is always worth seeing: here the truck lies on its roof with most of the load still under it.
func _crash() -> void:
	await _drive()
	_haul.truck.global_transform = Transform3D(Basis(Vector3.BACK, PI), _haul.truck.global_position + Vector3(0, 2.6, 0))
	_haul.truck.axis_lock_angular_z = true
	for i in 900:
		if _haul.over:
			break
		await physics_frame
	_t.that(_haul.over and _haul.why == "Wheels up", "the test ends on its roof, " + _haul.why)
	var crash := _haul.moment()
	var end := _haul.reel.ticks()
	_t.that(_haul.worth() and crash.stop < end - 100 and crash.stop > end - 500, "the crash is shown, not the waiting after it")
	# However long the player looks at the note, the film keeps the crash.
	for i in 900:
		await physics_frame
	_t.that(_haul.reel.ticks() < end + 500, "the film stops some time after the end")
