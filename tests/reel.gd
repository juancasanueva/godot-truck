extends SceneTree
## The film of a run: what goes in comes out, the right moment is found, and it never grows for ever.

var _t := Check.new()
var _truck: Truck
var _cargo: Cargo


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_truck = Truck.new()
	root.add_child(_truck)
	_cargo = Cargo.new()
	root.add_child(_cargo)
	_cargo.stow(_truck, func(_kind: String, _number: int) -> Node3D: return null, "ark")
	for body: RigidBody3D in [_truck] + _cargo.items:
		body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		body.freeze = true
		body.set_physics_process(false)
	_cargo.set_physics_process(false)
	_poses()
	_moments()
	_limit()
	_t.finish(self)


## Everything moves in its own way, and every tick is known.
func _place(tick: float) -> void:
	_truck.global_transform = Transform3D(Basis(Vector3.BACK, tick * 0.001), Vector3(tick * 0.05, 3.0, 0.0))
	_truck.drive.rpm = 800.0 + tick
	for i in 4:
		_truck.wheels[i].drop = 0.0005 * tick
		_truck.wheels[i].angle = tick * 0.1
		_truck.wheels[i].touch = tick < 50.0
	for i in _cargo.items.size():
		_cargo.items[i].global_transform = Transform3D(Basis(Vector3(1, i, 2).normalized(), tick * 0.02), Vector3(tick * 0.05, i, tick * 0.01 * i))
	for goat in _cargo.herd:
		goat.state = Goat.RIDING if tick < 50.0 else Goat.FREE
		goat.stride = tick * 0.01
		goat.fear = tick * 0.005


func _poses() -> void:
	var reel := Reel.new()
	for i in 100:
		_place(i)
		reel.note(_truck, _cargo)
	_t.that(reel.ticks() == 100, "every tick is on the film")
	for at: float in [0.0, 30.0, 30.5, 71.25, 99.0]:
		_place(at)
		var want: Array = [_truck.global_transform] + _cargo.items.map(func(b: RigidBody3D) -> Transform3D: return b.global_transform)
		_place(7.0)
		reel.put(at, _truck, _cargo)
		var got: Array = [_truck.global_transform] + _cargo.items.map(func(b: RigidBody3D) -> Transform3D: return b.global_transform)
		var off := 0.0
		for i in want.size():
			off = maxf(off, want[i].origin.distance_to(got[i].origin))
			off = maxf(off, (want[i].basis.x - got[i].basis.x).length() + (want[i].basis.y - got[i].basis.y).length())
		_t.that(off < 0.002, "everything is where it was at tick %.2f, off by %f" % [at, off])
		_t.near(_truck.drive.rpm, 800.0 + at, 0.1, "the engine turns as it did")
		_t.near(_truck.wheels[2].angle, at * 0.1, 0.001, "the wheels too")
		_t.that(_truck.wheels[0].touch == (at < 50.0), "and stand or hang")
		_t.that(_cargo.herd[0].state == (Goat.RIDING if at < 50.0 else Goat.FREE), "the goats do what they did")
		_t.near(_cargo.herd[1].fear, at * 0.005, 0.0001, "and fear what they feared")
	reel.put(40.0, _truck, _cargo)
	_t.near(_truck.linear_velocity.x, 6.0, 0.05, "the truck is as fast as it was")
	_t.near(_cargo.herd[0].linear_velocity.x, 6.0, 0.05, "and so are the goats")
	reel.put(-50.0, _truck, _cargo)
	_t.near(_truck.global_position.x, 0.0, 0.001, "before the first tick is the first tick")
	reel.put(5000.0, _truck, _cargo)
	_t.near(_truck.global_position.x, 99 * 0.05, 0.001, "after the last one is the last one")


func _film(ticks: int) -> Reel:
	var reel := Reel.new()
	for i in ticks:
		reel.note(_truck, _cargo)
	return reel


func _moments() -> void:
	_t.that(_film(600).moment().is_empty(), "nothing lost, nothing to show")
	var reel := Reel.new()
	# One piece early, four within a second, two later on.
	var lost := {300: [0], 1200: [1, 2], 1290: [3], 1320: [4], 2400: [5], 2430: [6]}
	for i in 3000:
		reel.note(_truck, _cargo)
		for item: int in lost.get(i, []):
			reel.lose(item, 0.0)
	var worst := reel.moment()
	_t.that(worst.items == [1, 2, 3, 4], "the worst moment has the most losses, got %s" % [worst.items])
	_t.that(worst.start <= 1200.0 and worst.stop >= 1320.0, "and all of them are in slow motion")
	_t.that(worst.from < worst.start and worst.to > worst.stop and worst.from > 1200.0 - 240.0 and worst.to < 1320.0 + 240.0, "with a little before and after")
	var crash := reel.moment(2100.0)
	_t.that(crash.start < 2000.0 and crash.stop >= 2100.0 and crash.items == [], "a crash comes first, whatever was lost before it")
	_t.that(reel.moment(2420.0).items == [5, 6], "what falls out in a crash belongs to it")

	reel = _film(1000)
	reel.lose(3, 0.5)
	_t.near(reel.moment().start + 0.3 * Reel.RATE, 939.0, 1.0, "a piece is gone when it leaves, not when it is missed")
	_t.that(reel.moment().to <= 999.0, "the film does not run past its end")
	reel = _film(60)
	reel.lose(3, 0.0)
	_t.that(reel.moment().from >= 0.0, "nor does it begin before it starts")

	reel = _film(200)
	reel.hear("wood1", 0.5, 1.1)
	reel.note(_truck, _cargo)
	_t.that(reel.heard(199.0, 200.0) == [["wood1", 0.5, 1.1]] and reel.heard(200.0, 230.0).is_empty(), "every sound is heard once, at its time")


## However long a haul takes, the film stays short enough to keep.
func _limit() -> void:
	var reel := Reel.new()
	for i in Reel.LONGEST + 500:
		if i % 1000 == 0 or i > Reel.LONGEST:
			_place(i)
		reel.note(_truck, _cargo)
		if i == 100 or i == Reel.LONGEST - 200:
			reel.lose(i % 10, 0.0)
	_t.that(reel.ticks() == Reel.LONGEST + 500, "a long run is counted to the end")
	_t.that(reel.first() > 0 and reel.first() <= Reel.LONGEST / 2 + 1, "only its beginning is thrown away")
	reel.put(Reel.LONGEST + 400.0, _truck, _cargo)
	_t.near(_truck.global_position.x, (Reel.LONGEST + 400) * 0.05, 0.01, "the rest is still in its place")
	_t.that(reel.moment().items == [(Reel.LONGEST - 200) % 10], "what is no longer on the film cannot be shown")
