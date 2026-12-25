class_name Homeward
extends Node
## The closing scene. The truck drives itself home at sunset, the camera goes through a handful of shots, and
## with each of them a page of the farewell comes up. Everything follows the closing tune, which starts with it.

signal done

const TUNE := "res://sound/home.ogg"
const LOUD := -5.0
## Seconds after which the truck reaches the gate: just before the last chord.
const ARRIVAL := 66.0
## The scene is over after this many seconds, and fades out over the last few.
const LENGTH := 76.0
const FADE := 2.6
## How long pulling away and slowing down take, and the share of its speed it still has at the gate.
const PULL_AWAY := 7.0
const ROLL_OUT := 10.0
const AT_GATE := 0.3
## The driver sounds the horn this many seconds before.
const GREETING := 4.5
## The light goes down for this long at every cut, and when the scene is left early.
const CUT := 0.30
const LEAVE := 0.55
## Where the camera stands and looks at the start and at the end of a shot, seen from the truck, and its field
## of view. The cuts fall on the parts of the tune.
const SHOTS := [
	{"at": 0.0, "from": [Vector3(-10.5, 2.3, 4.2), Vector3(-13.5, 3.6, 6.4)], "look": [Vector3(4.0, 2.2, -8.0), Vector3(4.0, 2.6, -8.0)], "fov": 40.0},
	{"at": 15.6, "from": [Vector3(-1.0, 2.4, 13.4), Vector3(1.5, 3.2, 15.5)], "look": [Vector3(-3.5, 2.6, 0.0), Vector3(-3.2, 3.0, 0.0)], "fov": 38.0},
	{"at": 28.08, "from": [Vector3(8.6, 1.5, 4.4), Vector3(10.4, 2.4, 6.0)], "look": [Vector3(-1.0, 1.9, 2.0), Vector3(-1.0, 2.0, 2.6)], "fov": 40.0},
	{"at": 40.56, "from": [Vector3(-6.4, 3.0, 4.6), Vector3(-5.2, 3.4, 5.6)], "look": [Vector3(-1.3, 1.7, -1.6), Vector3(-0.9, 1.8, -1.6)], "fov": 40.0},
	{"at": 53.04, "from": [Vector3(-12.0, 4.2, 6.5), Vector3(-9.0, 3.2, 8.5)], "look": [Vector3(6.0, 2.0, -9.0), Vector3(3.0, 2.2, -9.0)], "fov": 42.0},
	{"at": 65.6, "from": [Vector3(3.0, 2.6, 15.0), Vector3(2.0, 3.6, 18.5)], "look": [Vector3(-1.5, 3.0, 0.0), Vector3(-1.5, 4.0, 0.0)], "fov": 38.0},
]

var haul: Haul
var page: Farewell
var time := 0.0
## Which shot is on, or -1 before the first.
var shot := -1

var _player := AudioStreamPlayer.new()
## How much of the way is still to go, in seconds at full speed.
var _left := 0.0
var _leaving := -1.0


func _init(haul_: Haul, page_: Farewell, music: bool) -> void:
	haul = haul_
	page = page_
	if music:
		_player.stream = load(TUNE)
	_player.volume_db = LOUD
	add_child(_player)
	var step := 0.05
	for i in int(ARRIVAL / step):
		_left += effort(i * step) * step


func _ready() -> void:
	# Nothing frightens this goat any more.
	for goat in haul.cargo.herd:
		goat.nerve = 1000.0
	# The way home is not one of the hauls, so the logbook is not told about it.
	haul.booked = true
	haul.start()
	# Nor is anything counted: whatever happens to the goat, the truck comes home.
	haul.cargo.counting = false
	haul.eye.mode = Eye.FILM
	_player.play()
	_cut()


## The share of its full speed the truck should have.
static func effort(at: float) -> float:
	return smoothstep(-0.6, PULL_AWAY, at) * lerpf(1.0, AT_GATE, smoothstep(ARRIVAL - ROLL_OUT, ARRIVAL, at))


## Leaves before the end.
func stop() -> void:
	if _leaving < 0.0:
		_leaving = 0.0


## The one part of driving that this driver was never good at: arriving on time.
func _physics_process(dt: float) -> void:
	if haul.over:
		return
	var at := haul.truck.global_position.x
	var share := effort(time)
	_left = maxf(_left - share * dt, 0.0)
	var pace := clampf((haul.goal_x + 0.6 - at) / maxf(_left, 0.5), 6.5, 11.0) * share
	var pedal := (pace - haul.truck.speed) * 0.55 + haul.world.road.slope(at + 1.0) * 2.2
	# Never so much brake at a standstill that it would drive back.
	haul.steer(clampf(pedal, -0.4 if haul.truck.speed > 1.0 else 0.0, 0.8), 0.0)
	if time - dt < ARRIVAL - GREETING and time >= ARRIVAL - GREETING:
		haul.honk()
	if time > ARRIVAL + 4.0:
		haul._finish(true, "")


func _process(dt: float) -> void:
	time += dt
	if _player.playing:
		# A slow picture must not fall behind the music.
		time += clampf(_player.get_playback_position() - time, 0.0, dt * 0.5)
	if shot + 1 < SHOTS.size() and time >= SHOTS[shot + 1].at:
		_cut()
	var from: float = SHOTS[shot].at
	var to: float = SHOTS[shot + 1].at if shot + 1 < SHOTS.size() else LENGTH
	var along := clampf((time - from) / (to - from), 0.0, 1.0)
	_aim(along)
	var dark := maxf(1.0 - (time - from) / (CUT if shot else 2.0), smoothstep(LENGTH - FADE, LENGTH - 0.2, time))
	if shot + 1 < SHOTS.size():
		dark = maxf(dark, 1.0 - (to - time) / CUT)
	if _leaving >= 0.0:
		_leaving += dt / LEAVE
		dark = maxf(dark, _leaving)
		_player.volume_db = LOUD + linear_to_db(maxf(1.0 - _leaving, 0.001))
	page.tick(dt, dark)
	if time >= LENGTH or _leaving >= 1.0:
		set_process(false)
		done.emit()


func _cut() -> void:
	shot += 1
	page.turn(shot)
	_aim(0.0)
	haul.eye.snap()


func _aim(along: float) -> void:
	var s: Dictionary = SHOTS[shot]
	haul.eye.shot = [(s.from[0] as Vector3).lerp(s.from[1], along), (s.look[0] as Vector3).lerp(s.look[1], along), s.fov]
