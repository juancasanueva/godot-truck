class_name Rumble
extends Node
## Lets a gamepad feel the road: a thump on hard landings, a light tremble on rough ground, and a
## nudge when something falls. A phone only gives a short knock for the first and the last of these.

## Seconds between two messages to the gamepad.
const EVERY := 0.05
## Milliseconds between two knocks of a phone, which would blur into one otherwise.
const REST := 60
## How hard a phone knocks when something falls.
const FALL := 0.3

var haul: Haul
var on := true
## The gamepad in use, or -1 for someone at the keyboard.
var pad := -1
## Whether the game is held in the hand, on a phone or a tablet.
var hand := false
## What shakes the phone; tests listen in here too.
var buzz := func(ms: int, force: float) -> void: Input.vibrate_handheld(ms, force)
## What talks to the gamepad; tests listen in here.
var send := func(pad_: int, weak: float, strong: float, seconds: float) -> void: Input.start_joy_vibration(pad_, weak, strong, seconds)
var stop := func(pad_: int) -> void: Input.stop_joy_vibration(pad_)

var _thump := 0.0
var _nudge := 0.0
var _rough := 0.0
var _drops := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _wait := 0.0
var _going := false
var _until := 0
var _force := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


## A reset makes a new truck, so this has to be called after each one.
func follow(haul_: Haul) -> void:
	if haul != haul_:
		haul_.spilled.connect(func(_item: int) -> void:
			_nudge = 1.0
			knock(FALL))
	haul = haul_
	haul.truck.thumped.connect(func(force: float) -> void:
		_thump = maxf(_thump, 0.25 + 0.75 * force)
		if haul.running:
			knock(force))


## One knock of the phone. Only a harder one gets in the way of another.
func knock(force: float) -> void:
	var now := Time.get_ticks_msec()
	if not on or not hand or (now < _until and force <= _force):
		return
	var ms := int(20.0 + 60.0 * force)
	_until = now + ms + REST
	_force = force
	buzz.call(ms, 0.35 + 0.65 * force)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_quiet()
		pad = -1
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		pad = event.device


func _physics_process(dt: float) -> void:
	if haul == null or haul.truck == null:
		return
	var moved := 0.0
	for i in 4:
		var drop: float = haul.truck.wheels[i].drop
		moved += absf(drop - _drops[i]) / dt * 0.25
		_drops[i] = drop
	_rough = lerpf(_rough, clampf(moved * 0.35 - 0.04, 0.0, 0.35), 1.0 - exp(-dt * 12.0))
	_thump = move_toward(_thump, 0.0, dt * 3.2)
	_nudge = move_toward(_nudge, 0.0, dt * 5.0)
	_wait -= dt
	if not on or pad < 0 or not haul.running:
		_quiet()
		return
	if _wait > 0.0:
		return
	_wait = EVERY
	var weak := maxf(_rough, _nudge * 0.7)
	if weak > 0.03 or _thump > 0.03:
		_going = true
		send.call(pad, weak, _thump, EVERY * 2.5)
	else:
		_quiet()


func _quiet() -> void:
	if _going:
		_going = false
		stop.call(pad)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		_quiet()
