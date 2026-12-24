class_name Replay
extends Node
## Shows a moment of the run again, slowly. The real truck and load play themselves: they are held
## still, led through the film, and let go again where they were.

signal heard(name: String, level: float, pitch: float)
signal done

## How fast it runs before, during and after the losses. A long spill runs faster, so as not to bore.
const BRISK := 0.75
const SLOW := [0.20, 0.45]
const CALM := 0.55
## Seconds the losses should take on the screen.
const LENGTH := 4.5
## Ticks over which the pace changes.
const EASE := 36.0
const BED := Vector3(-0.9, 1.75, 0.0)
## The camera follows the pieces no further from the bed than this.
const STRAY := 1.8

var haul: Haul
var rolling := false
## Where the film is now, in ticks.
var head := 0.0

var _moment := {}
var _now: Reel
var _speeds := []
var _breaks := []
var _side := 1.0
var _look := Vector3.ZERO
var _lamp: OmniLight3D


func _init(haul_: Haul) -> void:
	haul = haul_
	process_physics_priority = -10


func _ready() -> void:
	set_physics_process(false)
	set_process(false)


func _bodies() -> Array:
	return [haul.truck] + haul.cargo.items


func roll(moment: Dictionary) -> void:
	stop()
	_moment = moment
	head = moment.from
	rolling = true
	_now = Reel.new()
	_now.note(haul.truck, haul.cargo)
	_speeds = _bodies().map(func(b: RigidBody3D) -> Array: return [b.linear_velocity, b.angular_velocity, b.freeze])
	_think(false)
	for body: RigidBody3D in _bodies():
		body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		body.freeze = true
	haul.truck.parked = false
	haul.view.driver.calm()
	# Crates that break later on are still whole.
	_breaks = haul.breaks.filter(func(b: Array) -> bool: return b[0] > head)
	for b: Array in _breaks:
		haul.shell(b[1], false)
	_show()
	for body: Node3D in _bodies():
		body.reset_physics_interpolation()
	_side = _where()
	_look = BED
	if haul.world.look.dark:
		_light()
	_aim(1.0)
	haul.eye.mode = Eye.FILM
	haul.eye.snap()
	set_physics_process(true)
	set_process(true)


## Ends the film early, or tidies up at its end.
func stop() -> void:
	if not rolling:
		return
	rolling = false
	set_physics_process(false)
	set_process(false)
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	if _lamp:
		_lamp.queue_free()
		_lamp = null
	for b: Array in _breaks:
		haul.shell(b[1], true)
	_now.put(0.0, haul.truck, haul.cargo)
	haul.show_neighbours(haul.herd.clock)
	haul.truck.parked = true
	var bodies := _bodies()
	for i in bodies.size():
		bodies[i].freeze = _speeds[i][2]
		bodies[i].linear_velocity = _speeds[i][0]
		bodies[i].angular_velocity = _speeds[i][1]
		bodies[i].reset_physics_interpolation()
	_think(true)
	haul.view.driver.calm()
	haul.act(haul.mood(), 1.0)
	done.emit()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0


## Whether the truck, the goats and the count go about their business.
func _think(on: bool) -> void:
	haul.truck.set_physics_process(on)
	haul.cargo.set_physics_process(on)
	for goat in haul.cargo.herd:
		goat.set_physics_process(on)


func _physics_process(dt: float) -> void:
	var was := head
	head += dt * Reel.RATE
	if head >= _moment.to:
		stop()
		return
	_show()
	for b: Array in _breaks.duplicate():
		if b[0] <= head:
			_breaks.erase(b)
			haul.shell(b[1], true, true)
	for s: Array in haul.reel.heard(was, head):
		heard.emit(s[0], s[1], s[2])
	for c: Array in haul.reel.felt(was, head):
		haul.act(c[0], c[1])


func _show() -> void:
	haul.reel.put(head, haul.truck, haul.cargo)
	haul.show_neighbours(head)


func _process(dt: float) -> void:
	Engine.time_scale = pace()
	# Slow sounds are deep sounds, but not so deep that nothing is left of them.
	AudioServer.playback_speed_scale = clampf(sqrt(Engine.time_scale), 0.5, 1.0)
	_aim(1.0 - exp(-dt * 6.0))


## At night a film needs a lamp of its own, or most of it is lost in the dark.
func _light() -> void:
	_lamp = OmniLight3D.new()
	_lamp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lamp.light_color = Color(0.72, 0.82, 1.0)
	_lamp.light_energy = 2.2
	_lamp.omni_range = 15.0
	_lamp.omni_attenuation = 0.8
	_lamp.light_specular = 0.6
	_lamp.light_volumetric_fog_energy = 0.0
	add_child(_lamp)


func pace() -> float:
	var slow := clampf((_moment.stop - _moment.start) / Reel.RATE / LENGTH, SLOW[0], SLOW[1])
	var pace_ := lerpf(BRISK, slow, smoothstep(_moment.start - EASE, _moment.start, head))
	return lerpf(pace_, CALM, smoothstep(_moment.stop, _moment.stop + EASE, head))


## On which side of the truck most of it came down: 1 is the near side.
func _where() -> float:
	var sum := 0.0
	haul.reel.put(_moment.to, haul.truck, haul.cargo)
	for i: int in _moment.items:
		sum += clampf(haul.cargo.items[i].global_position.z, -2.0, 2.0)
	_show()
	return -1.0 if sum < -0.5 * _moment.items.size() else 1.0


## Low behind the truck on the side where things fall, slowly coming round, with an eye on the pieces.
func _aim(soft: float) -> void:
	var truck := haul.truck.global_position
	var bed := haul.truck.global_transform * BED - truck
	var to := bed
	var weight := 1.0
	for i: int in _moment.items:
		var off := haul.cargo.items[i].global_position - truck
		var near := smoothstep(9.0, 4.0, off.length())
		to += off * near * 0.6
		weight += near * 0.6
	_look = _look.lerp(bed + (to / weight - bed).limit_length(STRAY), soft)
	var road := haul.world.road
	var x := truck.x
	var slope := atan2(road.height(x + 5.0) - road.height(x - 5.0), 10.0)
	var along: float = (head - _moment.from) / maxf(_moment.to - _moment.from, 1.0)
	var stand := Vector3(-6.0, 2.1, 7.2) if _side > 0.0 else Vector3(-8.0, 4.1, 1.5)
	stand = stand.rotated(Vector3.UP, lerpf(-0.16, 0.20, along) * _side)
	if _lamp:
		_lamp.global_position = truck + Vector3(-3.5, 5.5, 4.5 * _side)
	haul.eye.shot = [stand.rotated(Vector3.BACK, slope), _look, 46.0]
