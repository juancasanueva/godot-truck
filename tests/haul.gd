extends SceneTree
## The rules that finish or lose a haul, the reset, and the controls.

var _t := Check.new()
var _said := []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Keys.bind()
	for action: String in Keys.KEYS:
		_t.that(InputMap.action_get_events(action).size() >= Keys.KEYS[action].size(), "%s has its keys" % action)
	var haul := Haul.new()
	root.add_child(haul)
	haul.build(0, 0)
	haul.ended.connect(func(delivered: bool, why: String) -> void: _said.append([delivered, why]))
	_t.that(haul.cargo.items.size() == 14, "fourteen pieces are loaded")
	for i in 60:
		await physics_frame
	_t.that(haul.time == 0.0, "the clock waits for the driver")
	_t.that(haul.cargo.manifest.aboard() == 14, "the load rests while waiting")

	haul.start()
	haul.steer(1.0, 0.0)
	for i in 120:
		await physics_frame
	_t.that(absf(haul.time - 1.0) < 0.05, "the clock runs while driving")
	_t.that(haul.truck.speed > 0.5, "the pedal moves the truck")

	haul.truck.global_position.x = haul.goal_x + 0.5
	await physics_frame
	await physics_frame
	_t.that(_said == [[true, ""]], "passing the gate delivers")
	_t.that(haul.truck.parked and not haul.running, "the truck stops after the gate")
	var stopped := haul.time
	for i in 10:
		await physics_frame
	_t.that(haul.time == stopped, "the clock stops at the gate")

	_again(haul)
	_t.that(haul.time == 0.0 and haul.cargo.manifest.aboard() == 14, "a reset brings back time and load")
	_t.that(absf(haul.truck.global_position.x - Haul.START_X) < 0.1, "a reset brings back the truck")
	for i in 14:
		haul.cargo.manifest.drop(i)
	await physics_frame
	await physics_frame
	_t.that(_said == [[false, "Nothing left to deliver"]], "an empty bed loses")

	_again(haul)
	_t.that(haul.stuck < 0.1, "a reset forgets being stuck")
	haul.steer(0.0, 0.0)
	for i in 240:
		await physics_frame
	_t.that(haul.stuck > 1.5, "standing still counts as stuck")
	haul.truck.global_transform = Transform3D(Basis(Vector3.BACK, PI), haul.truck.global_position + Vector3(0, 2.6, 0))
	haul.truck.axis_lock_angular_z = true
	for i in 700:
		if _said.size() > 0:
			break
		await physics_frame
	_t.that(_said.size() == 1 and _said[0][0] == false, "lying on the roof loses")
	await _kick(haul)
	await _flight(haul)
	await _account(haul)
	await _ghost(haul)
	haul.queue_free()
	await _nose()
	await _fall()
	_loads()
	await _dressed()
	_t.finish(self)


## In the air the gas lifts the nose and the brake lowers it, and leaning is stronger than both.
func _kick(haul: Haul) -> void:
	var ends := []
	for feet: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(1.0, -1.0)]:
		_again(haul)
		for body: RigidBody3D in [haul.truck] + haul.cargo.items:
			body.global_position += Vector3(6.0, 6.0, 0.0)
			body.linear_velocity = Vector3(8.0, 0.0, 0.0)
		haul.steer(feet.x, feet.y)
		for i in 72:
			await physics_frame
		ends.append(rad_to_deg(haul.truck.global_rotation.z))
	_t.that(absf(ends[0]) < 4.0, "without gas the truck stays level in the air, %.0f°" % ends[0])
	_t.that(ends[1] > ends[0] + 2.0 and ends[1] < 15.0, "gas lifts the nose, but only a little, %.0f°" % ends[1])
	_t.that(ends[2] < -5.0, "the brake lowers it, %.0f°" % ends[2])
	_t.that(ends[3] < -2.0, "leaning is stronger than the gas, %.0f°" % ends[3])


## Real flights are measured, hops are not.
func _flight(haul: Haul) -> void:
	for high: float in [0.35, 2.6]:
		_again(haul)
		for body: RigidBody3D in [haul.truck] + haul.cargo.items:
			body.global_position += Vector3(6.0, high, 0.0)
			body.linear_velocity = Vector3(8.0, 0.0, 0.0)
		for i in 150:
			await physics_frame
		if high < 1.0:
			_t.that(haul.farthest == 0.0 and haul.flights == 0 and haul.aloft == 0.0, "a hop is not a flight")
		else:
			_t.that(haul.flight.x > 0.5 and haul.flight.x < 0.85, "a flight is timed, %.2f s" % haul.flight.x)
			_t.that(absf(haul.farthest - haul.flight.x * 8.0) < 0.6, "and measured, %.1f m" % haul.farthest)
			_t.that(haul.flights == 1 and absf(haul.aloft - haul.flight.x) < 0.02, "and counted, %d of %.2f s" % [haul.flights, haul.aloft])
	_again(haul)
	_t.that(haul.farthest == 0.0 and haul.flight == Vector2.ZERO and haul.flights == 0 and haul.aloft == 0.0, "a reset forgets it")


## What a run adds to the logbook.
func _account(haul: Haul) -> void:
	_again(haul)
	var kind: String = haul.cargo.items[0].get_meta("kind")
	var same := haul.cargo.items.filter(func(b: RigidBody3D) -> bool: return b.get_meta("kind") == kind).size()
	haul.steer(1.0, 0.0)
	for i in 240:
		await physics_frame
	for i in haul.cargo.items.size():
		if haul.cargo.items[i].get_meta("kind") == kind:
			haul.cargo.manifest.drop(i)
	var run := haul.account()
	_t.that(run.name == haul.info.name and not run.over and not run.delivered, "it names the haul, and that it is not over")
	_t.that(run.lost == {kind: same}, "what fell off is told by its kind, %s" % run.lost)
	_t.that(absf(run.metres - (haul.truck.global_position.x - Haul.START_X)) < 0.6 and run.metres > 3.0, "the way is that of the truck, %.1f m" % run.metres)
	_t.that(run.seconds == haul.time, "and the time that of the note")
	_t.that(run.aboard == 14 - same and run.total == 14 and run.carried[kind] == same and run.carried.size() == 2, "it knows what was loaded, %s" % run.carried)
	_t.that(not run.windy and run.fright == 0.0, "and that there was neither wind nor a goat")
	haul.truck.global_position.x = haul.goal_x + 0.5
	await physics_frame
	await physics_frame
	run = haul.account()
	_t.that(run.over and run.delivered, "past the gate it is delivered")


## The tailgate, the logs and the milk as they are seen.
func _dressed() -> void:
	var road := [{"kind": "run", "len": 60.0, "rise": 0.0}, {"kind": "run", "len": 60.0, "rise": 0.0}]
	for load_: String in ["dairy", "timber", "milk"]:
		var haul := Haul.new()
		root.add_child(haul)
		haul.build_from({"name": "Test", "place": "", "seed": 3, "rough": 0.0, "par": 30.0, "look": "pasture", "load": load_, "sections": road}, 0)
		var boards := haul.view._gate[0]
		var edge := haul.view.to_local(boards.global_transform * (boards.mesh.get_aabb().position + boards.mesh.get_aabb().size * Vector3(0.5, 1.0, 0.5)))
		if load_ == "timber":
			_t.that(edge.distance_to(Vector3(-2.93, 1.2, 0.0)) < 0.05, "with logs aboard the tailgate lies flat behind the deck, its edge at %s" % edge)
			_t.that(haul.view._chains.visible, "and hangs in its chains")
			var rags := haul.cargo.items.filter(func(b: RigidBody3D) -> bool: return b.find_children("*", "MeshInstance3D", true, false).size() > 1)
			_t.that(rags.size() == 1, "one log carries the red rag")
		else:
			_t.that(edge.distance_to(Vector3(-2.545, 1.625, 0.0)) < 0.02, "with %s aboard the tailgate stays up" % load_)
		if load_ == "milk":
			await _slop(haul)
		haul.free()


## Milk that runs over lies on the road from then on, in the film too.
func _slop(haul: Haul) -> void:
	var heard := []
	haul.spilled.connect(func(_unit: int) -> void: heard.append(1))
	haul.start()
	var noise := Racket.new()
	root.add_child(noise)
	noise.follow(haul)
	for i in 240:
		await physics_frame
	_t.that(_sloshes(haul) == 0, "milk that stands still is silent, %d waves heard" % _sloshes(haul))
	haul.steer(1.0, 0.0)
	for i in 600:
		await physics_frame
	haul.steer(-1.0, 0.0)
	for i in 180:
		await physics_frame
	_t.that(_sloshes(haul) >= 2 and _sloshes(haul) < 16, "every wave is heard once, %d in thirteen seconds" % _sloshes(haul))
	noise.free()
	_again(haul)
	for i in 60:
		await physics_frame
	heard.clear()
	var puddles := haul._puddles.get_children()
	_t.that(puddles.is_empty(), "a dry road while nothing runs over")
	haul.cargo.milk.levels.fill(Milk.RIM + 0.2)
	for i in 60:
		await physics_frame
	puddles = haul._puddles.get_children()
	_t.that(puddles.size() > 0, "milk that runs over makes %d puddles" % puddles.size())
	_t.that(heard.size() > 0, "and much at once is felt as a loss")
	_t.that(haul.account().carried == {"milk": 900}, "all of the milk, %s" % haul.account().carried)
	_t.that(haul.account().lost == {"milk": haul.cargo.manifest.lost() * 10}, "the logbook gets it in litres, %s" % haul.account().lost)
	_t.that(haul.cargo.manifest.aboard() * 10 >= haul.cargo.milk.litres - 0.01 and haul.cargo.manifest.aboard() * 10 < haul.cargo.milk.litres + 10.0, "the count follows the litres")
	haul.show_neighbours(30)
	_t.that(not puddles[0].visible, "a film from before shows the road dry")
	haul.show_neighbours(haul.birds.clock)
	_t.that(puddles[0].visible, "and the end of it shows it wet")


func _sloshes(haul: Haul) -> int:
	return haul.reel.sounds.filter(func(s: Array) -> bool: return s[1].begins_with("slosh")).size()


## The best run drives along, and never counts as part of the haul.
func _ghost(haul: Haul) -> void:
	_again(haul)
	_t.that(haul.ghost == null and is_nan(haul.gap()), "without a best run there is no ghost")
	haul.steer(1.0, 0.0)
	for i in 480:
		await physics_frame
	var first := haul.track
	var there := haul.truck.global_position
	_t.near(first.pose(haul.time)[0], there.x, 0.25, "a run is written down as it is driven")
	haul.truck.global_position.x = haul.goal_x + 0.5
	await physics_frame
	await physics_frame
	_t.that(first.whole and first.seconds == haul.time and first.pay == haul.cargo.manifest.score(haul.time, haul.info.par) and first.total == 14, "and closed with its result")

	haul.race(first)
	_again(haul)
	_t.that(haul.track != first and haul.track.size() == 0, "the next run starts a new recording")
	_t.that(not haul.ghost.visible, "at the start the ghost stays out of the way")
	for i in 480:
		await physics_frame
	_t.near(haul.ghost.global_position.x, there.x, 0.3, "the ghost drives the run again")
	_t.that(haul.ghost.visible, "and can be seen once it is clear of the truck")
	_t.that(haul.gap() > 3.0, "standing still falls behind it, %.2f s" % haul.gap())
	_t.that(haul.ghost.find_children("*", "CollisionObject3D", true, false).is_empty(), "nothing can touch it")
	haul.race(null)
	await physics_frame
	_t.that(not haul.ghost.visible and is_nan(haul.gap()), "it can be sent away while driving")
	haul.race(first)
	for i in 60:
		await physics_frame
	_t.that(haul.ghost.visible, "and called back")


## Ahead of the front wheels nothing may hang low, or the truck digs into the next bump and stays there.
func _nose() -> void:
	var truck := Truck.new()
	root.add_child(truck)
	truck.hold(Vector3(0.0, 500.0, 0.0))
	await physics_frame
	await physics_frame
	var probe := PhysicsPointQueryParameters3D.new()
	probe.collision_mask = 2
	var clear := true
	for z: float in [-0.8, -0.3, 0.3, 0.8]:
		for at: Vector2 in [Vector2(2.10, 0.74), Vector2(2.30, 0.74), Vector2(2.30, 0.88), Vector2(2.42, 0.95)]:
			probe.position = truck.global_transform * Vector3(at.x, at.y, z)
			clear = clear and truck.get_world_3d().direct_space_state.intersect_point(probe).is_empty()
	_t.that(clear, "the nose is cut away underneath")
	probe.position = truck.global_transform * Vector3(2.3, 1.2, 0.0)
	_t.that(not truck.get_world_3d().direct_space_state.intersect_point(probe).is_empty(), "the bumper is still solid")
	truck.queue_free()


## Missing the far side of a broken bridge ends the haul, and says why.
func _fall() -> void:
	var road := [{"kind": "run", "len": 40.0, "rise": 0.0}, {"kind": "jump", "len": 30.0, "hole": 6.0, "lip": 0.4, "depth": 7.0, "rise": -0.4},
		{"kind": "run", "len": 60.0, "rise": 0.0}]
	var haul := Haul.new()
	root.add_child(haul)
	haul.build_from({"name": "Test", "place": "", "seed": 3, "rough": 0.0, "par": 30.0, "look": "pasture", "sections": road}, 0)
	haul.ended.connect(func(delivered: bool, why: String) -> void: _said.append([delivered, why]))
	_again(haul)
	haul.steer(0.35, 0.0)
	for i in 3000:
		if _said.size() > 0:
			break
		if haul.truck.speed > 2.5:
			haul.steer(0.0, 0.0)
		elif haul.truck.speed < 2.0:
			haul.steer(0.35, 0.0)
		await physics_frame
	_t.that(_said == [[false, "Through the bridge"]], "a slow truck falls through the hole, got %s" % [_said])
	haul.queue_free()


func _loads() -> void:
	for kind: String in Cargo.LOADS:
		var pieces := Cargo.plan(kind)
		if Cargo.LOADS[kind].has("vat"):
			_t.that(Milk.SPOT.x - Milk.RADIUS > Truck.BED.position.x and Milk.SPOT.x + Milk.RADIUS < Truck.BED.end.x and Milk.RADIUS < Truck.BED.end.z, "the vat fits in the bed")
			continue
		var open: bool = Cargo.LOADS[kind].get("open", false)
		_t.that(pieces.size() >= 9 or kind == Hauls.HOME.load, "%s is a full load" % kind)
		var clear := true
		for i in pieces.size():
			var at: Vector3 = pieces[i][1]
			var room := Cargo.reach(pieces[i][0])
			clear = clear and at.x + room.x < Truck.BED.end.x and (open or at.x - room.x > Truck.BED.position.x) and absf(at.z) + room.y < Truck.BED.end.z
			for j in i:
				var gap: Vector3 = (pieces[i][1] - pieces[j][1]).abs()
				var both := room + Cargo.reach(pieces[j][0])
				var tall: float = (Cargo.tall(pieces[i][0]) + Cargo.tall(pieces[j][0])) * 0.5
				var round_: bool = Cargo.KINDS[pieces[i][0]].has("r") and Cargo.KINDS[pieces[j][0]].has("r")
				var beside := Vector2(gap.x, gap.z).length() >= both.x if round_ else gap.x >= both.x or gap.z >= both.y
				if Cargo.KINDS[pieces[i][0]].has("lies") and Cargo.KINDS[pieces[j][0]].has("lies"):
					beside = Vector2(gap.y, gap.z).length() >= tall
				clear = clear and (beside or gap.y >= tall)
		_t.that(clear, "%s fits in the bed without overlaps" % kind)


func _again(haul: Haul) -> void:
	haul.reset()
	_said.clear()
	haul.start()
