extends SceneTree
## The man at the wheel: his joints, and what he makes of losing his load.

var _t := Check.new()
var _haul: Haul


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_haul = Haul.new()
	root.add_child(_haul)
	_haul.build(0, 0)
	await _rest()
	await _loss()
	await _knock()
	await _ends()
	await _again()
	_t.finish(self)


func _man() -> Driver:
	return _haul.view.driver


## Lets time pass and gives the most and the last of something about him.
func _watch(seconds: float, what: Callable) -> Array:
	var most := -INF
	var last := 0.0
	for i in int(seconds * 120.0):
		await process_frame
		last = what.call()
		most = maxf(most, last)
	return [most, last]


func _yaw() -> float:
	return absf(_man().head.rotation.y)


func _to_face() -> float:
	return -_man().hand(0).distance_to(_man().face())


func _rest() -> void:
	_haul.reset()
	await _watch(1.5, _yaw)
	var man := _man()
	var off := 0.0
	for side in 2:
		off = maxf(off, man.hand(side).distance_to(Driver.HANDS[side]))
	_t.that(off < 0.02, "his hands are on the wheel, off by %.3f m" % off)
	_t.that(man.parts.size() == 5 and man.parts.all(func(n: int) -> bool: return n > 100), "every part of him was found in the model, %s" % [man.parts])
	# Whatever is in reach, the hand gets there and the arm keeps its length.
	var worst := 0.0
	var stretch := 0.0
	for goal: Vector3 in [Vector3(1.45, 1.95, 0.72), Vector3(1.40, 2.10, 0.80), Vector3(1.70, 1.60, 0.60), Vector3(1.50, 1.45, 0.75)]:
		var joints := Driver.bend(0, Driver.SHOULDERS[0], goal, Vector3(0.0, -1.0, 0.6))
		worst = maxf(worst, joints[1].distance_to(goal))
		stretch = maxf(stretch, absf(joints[0].distance_to(Driver.SHOULDERS[0]) - Driver.SHOULDERS[0].distance_to(Driver.ELBOWS[0])))
		stretch = maxf(stretch, absf(joints[0].distance_to(joints[1]) - Driver.ELBOWS[0].distance_to(Driver.HANDS[0])))
	_t.that(worst < 0.001 and stretch < 0.001, "arms bend but do not stretch, off by %.4f and %.4f m" % [worst, stretch])
	var far := Driver.bend(0, Driver.SHOULDERS[0], Vector3(5.0, 5.0, 0.7), Vector3.DOWN)
	_t.that(far[1].is_finite() and far[0].is_finite() and far[1].distance_to(Driver.SHOULDERS[0]) < 0.8, "what is out of reach is only pointed at")


func _loss() -> void:
	_haul.reset()
	_haul.start()
	await _watch(0.5, _yaw)
	_haul.spilled.emit(0)
	var turned := await _watch(0.7, _yaw)
	_t.that(turned[0] > 1.2, "he looks back when something falls, %.1f rad" % turned[0])
	_t.that(_man().hand(0).distance_to(Driver.HANDS[0]) < 0.12, "with his hands still on the wheel")
	var after := await _watch(3.0, _yaw)
	_t.that(after[1] < 0.35, "and then at the road again, %.1f rad" % after[1])
	for i in range(1, 5):
		_haul.spilled.emit(i)
	var hand := await _watch(3.0, _to_face)
	_t.that(hand[0] > -0.16, "when it is bad, his hand goes to his head, %.2f m from it" % -hand[0])
	await _watch(3.0, _yaw)
	_t.that(_man().hand(0).distance_to(Driver.HANDS[0]) < 0.05, "and back to the wheel")


func _knock() -> void:
	_haul.reset()
	await _watch(1.0, _yaw)
	var low := func() -> float: return -_man().head.position.y
	var still: float = low.call()
	_haul.truck.thumped.emit(1.0)
	var ducked := await _watch(0.5, low)
	_t.that(ducked[0] > still + 0.02, "a hard landing makes him duck, by %.3f m" % (ducked[0] - still))
	var up := await _watch(1.5, low)
	_t.near(up[1], still, 0.015, "and he comes up again")


func _ends() -> void:
	_haul.reset()
	_haul.start()
	await _watch(0.3, _yaw)
	_haul._finish(true, "")
	var high := func() -> float: return _man().hand(0).y - Driver.SHOULDERS[0].y
	var wave := await _watch(1.5, high)
	_t.that(wave[0] > 0.2, "a good delivery makes him wave, hand %.2f m over the shoulder" % wave[0])
	_haul.reset()
	_haul.start()
	await _watch(0.3, _yaw)
	_haul._finish(false, "Wheels up")
	var bowed := await _watch(1.5, func() -> float: return -_man().head.global_position.y + _haul.truck.global_position.y)
	_t.that(bowed[1] > -1.80, "a lost one makes him hang his head, %.2f m over the road" % -bowed[1])
	_haul.reset()
	await _watch(0.5, _yaw)
	_t.that(_man().hand(0).distance_to(Driver.HANDS[0]) < 0.02, "a new run finds him ready")


## What he did is part of the film.
func _again() -> void:
	_haul.reset()
	_haul.start()
	await _watch(2.0, _yaw)
	for i in 4:
		_haul.cargo.manifest.drop(i)
		_haul.cargo.dropped.emit(i, _haul.cargo.items[i])
	await _watch(1.0, _yaw)
	_haul._finish(true, "")
	await _watch(1.5, _yaw)
	_haul.replay.roll(_haul.moment())
	var turned := 0.0
	var face := -INF
	while _haul.replay.rolling:
		await process_frame
		turned = maxf(turned, _yaw())
		face = maxf(face, _to_face())
	_t.that(turned > 1.2 or face > -0.16, "in the film he reacts as he did, turned %.1f rad" % turned)
	_t.that(is_instance_valid(_haul.view.driver), "and afterwards he is still there")
