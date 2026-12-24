extends SceneTree
## What the driver feels of the road: knocks, the shaking picture, and the gamepad.

var _t := Check.new()
var _haul: Haul


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_haul = Haul.new()
	root.add_child(_haul)
	_haul.build(0, 0)
	await _knocks()
	await _picture()
	await _pad()
	_t.finish(self)


func _wait(seconds: float) -> void:
	for i in int(seconds * 120.0):
		await physics_frame


## Lets the truck fall from a height, and says how hard it was knocked.
func _fall(height: float) -> float:
	_haul.reset()
	await _wait(0.5)
	var felt := [0.0]
	_haul.truck.thumped.connect(func(force: float) -> void: felt[0] = maxf(felt[0], force))
	for body: Node3D in [_haul.truck] + _haul.cargo.items:
		body.global_position.y += height
	await _wait(1.5)
	return felt[0]


func _knocks() -> void:
	_haul.reset()
	await _wait(0.2)
	var calm := [0]
	_haul.truck.thumped.connect(func(_force: float) -> void: calm[0] += 1)
	_haul.start()
	for i in 480:
		_haul.steer(clampf((4.0 - _haul.truck.speed) * 0.5, -0.3, 0.6), 0.0)
		await physics_frame
	_t.that(calm[0] == 0, "careful driving is calm, %d knocks" % calm[0])
	var low := await _fall(0.35)
	var high := await _fall(1.3)
	var worst := await _fall(5.0)
	_t.that(low < 0.35, "a small hop is a small knock, %.2f" % low)
	_t.that(high > low + 0.1 and high < 0.95, "a higher one a harder knock, %.2f" % high)
	_t.that(worst > 0.9 and worst <= 1.0, "and there is an end to it, %.2f" % worst)


## How far the picture is thrown, at most and in the end.
func _thrown(force: float) -> Array:
	var eye := _haul.eye
	eye.snap()
	for i in 30:
		await process_frame
	var still := eye.global_position
	eye.thump(force)
	var most := 0.0
	var last := 0.0
	for i in 240:
		await process_frame
		last = eye.global_position.distance_to(still)
		most = maxf(most, last)
	return [most, last]


func _picture() -> void:
	_haul.reset()
	await _wait(1.5)
	for mode: int in [Eye.SIDE, Eye.CHASE]:
		_haul.eye.mode = mode
		var soft := await _thrown(0.2)
		var hard := await _thrown(1.0)
		_t.that(hard[0] > 0.12 and hard[0] < 0.6, "a hard knock throws the picture about, %.2f m" % hard[0])
		_t.that(soft[0] < hard[0] * 0.4, "a soft one much less, %.2f m" % soft[0])
		_t.that(hard[1] < 0.01, "and then it is still again, %.3f m" % hard[1])
	_haul.eye.steady = true
	var none := await _thrown(1.0)
	_t.that(none[0] < 0.01, "who wants a steady picture has one, %.3f m" % none[0])
	_haul.eye.steady = false


func _pad() -> void:
	var rumble := Rumble.new()
	root.add_child(rumble)
	var sent := []
	rumble.send = func(pad: int, weak: float, strong: float, _seconds: float) -> void: sent.append([pad, weak, strong])
	var stops := [0]
	rumble.stop = func(_pad: int) -> void: stops[0] += 1
	_haul.reset()
	rumble.follow(_haul)
	_haul.start()
	_haul.truck.thumped.emit(1.0)
	await _wait(0.3)
	_t.that(sent.is_empty(), "a keyboard does not vibrate")
	var e := InputEventJoypadButton.new()
	e.device = 2
	e.pressed = true
	rumble._input(e)
	_haul.truck.thumped.emit(1.0)
	await _wait(0.1)
	_t.that(not sent.is_empty() and sent[0][0] == 2 and sent[0][2] > 0.6, "the gamepad in use feels a hard knock, %s" % [sent])
	await _wait(1.0)
	sent.clear()
	await _wait(0.3)
	_t.that(sent.all(func(s: Array) -> bool: return s[2] < 0.05), "but only for a moment")
	_haul.spilled.emit(0)
	await _wait(0.1)
	_t.that(sent.any(func(s: Array) -> bool: return s[1] > 0.3), "it also tells when something falls")
	rumble.on = false
	await _wait(0.1)
	sent.clear()
	_haul.truck.thumped.emit(1.0)
	await _wait(0.3)
	_t.that(sent.is_empty() and stops[0] > 0, "it can be turned off")
	rumble.on = true
	_haul.truck.thumped.emit(1.0)
	await _wait(0.1)
	var before: int = stops[0]
	_haul._finish(true, "")
	await _wait(0.1)
	sent.clear()
	await _wait(0.3)
	_t.that(stops[0] > before and sent.is_empty(), "and stops at the end of the haul")
	var k := InputEventKey.new()
	k.pressed = true
	rumble._input(k)
	_t.that(rumble.pad == -1, "whoever goes back to the keyboard is left alone")
