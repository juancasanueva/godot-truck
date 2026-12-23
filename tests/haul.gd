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
	_t.finish(self)


func _again(haul: Haul) -> void:
	haul.reset()
	_said.clear()
	haul.start()
