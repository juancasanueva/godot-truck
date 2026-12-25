class_name Lessons
extends Node
## What a new driver has to learn, told on the road at the moment it matters. A tip goes away for good once
## its driver has done what it says a few times.

signal learnt(key: String)

const CHAPTER := "lessons"
## In the order in which they come up, and how often each has to go well.
const ALL := {"go": 1, "crest": 3, "lean": 3, "land": 2}
## After so many runs the tips give up, and in each of them time runs slowly for no more than so many flights.
const RUNS := 6
const FLIGHTS := 5
## A hilltop: the road has come up this far within REACH metres, and goes down as much behind it.
const REACH := 6.0
const RISE := 0.7
## The tip for a hill comes this many seconds before its top, or at least so many metres. The gas should be
## off LIFT metres before the top.
const EARLY := 2.4
const EARLIEST := 17.0
const LIFT := 4.0
## Slower than this, in m/s, nothing is learnt from a hill; and faster than that is too fast for one.
const BRISK := 6.0
const HASTY := 13.5
const CALMER := 12.3
## In the air time runs this slowly, to leave some for reading and leaning.
const SLOW := 0.28
## How fast it changes, in a real second.
const EASE := 5.0
## How far off the lie of the road the truck may be, in degrees, and how far when it comes down.
const CLOSE := 7.0
const LANDED := 11.0
## Seconds that praise and blame stay, and the wait for the gas after a landing.
const SAID := 1.5
const BLAME := 3.2
const PATIENCE := 2.5
## How soon after the wheels are down a hard landing is felt.
const FELT := 0.15
## No word about the gas when it has to go off again within so many metres.
const ROOM := 10.0
const HARD := "Too hard! That throws the load up"

## What to say now, and what to do about it. A word in braces is a key.
var title := ""
var advice := ""
## Whether it is praise.
var good := false
## Where along the road the gas should be off by now, or NAN.
var spot := NAN
## Whether the truck has to be turned in the air: by how many degrees, up or down, to lie like the road.
var turning := false
var off := 0.0

var haul: Haul
var _saved: ConfigFile
var _crests := PackedFloat32Array()
var _road: RouteProfile
var _stay := 0.0
## How many flights there were in this run.
var _flights := 0
var _hasty := false
## Of the hill ahead: where its top is, and for how long the gas has been off.
var _next := NAN
var _coasting := 0.0
## Of the flight: whether the driver leaned, and gave gas at its start or lately.
var _leaned := 0.0
var _gas_at_start := false
var _gas := 0.0
var _flying := false
var _waiting := 0.0
## Counts down after a landing that may turn out to be a good one, and after a hard one.
var _judging := 0.0
var _sore := 0.0
## How fast time should run, and whether it is this one's to say.
var _pace := 1.0
var _slowed := false


func _init(saved: ConfigFile) -> void:
	_saved = saved


## Whoever has delivered something needs no lessons, unless they were asked for.
func begin(veteran: bool) -> void:
	if veteran and not _saved.has_section(CHAPTER):
		want(false)


func _count(what: String) -> int:
	return _saved.get_value(CHAPTER, what, 0)


func knows(key: String) -> bool:
	return _count(key) >= ALL[key]


func active() -> bool:
	return not ALL.keys().all(knows)


## All of them again, or none any more.
func want(on: bool) -> void:
	for key: String in ALL:
		_saved.set_value(CHAPTER, key, 0 if on else ALL[key])
	_saved.set_value(CHAPTER, "runs", 0)
	_quiet()


## A new run, or nobody to teach.
func follow(haul_: Haul) -> void:
	haul = haul_
	_quiet()
	_stay = 0.0
	_flights = 0
	_hasty = false
	_flying = false
	_waiting = 0.0
	_judging = 0.0
	_sore = 0.0
	_coasting = 0.0
	_next = NAN
	if haul == null:
		return
	if not haul.cargo.tossed.is_connected(_on_crash):
		haul.cargo.tossed.connect(_on_crash)
	if _road != haul.world.road:
		_road = haul.world.road
		_crests = crests(_road)


## The tops of all hills that are worth a word.
static func crests(road: RouteProfile) -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	var x := REACH
	while x < road.length - REACH:
		var here := road.soft(x)
		if here >= road.soft(x - 0.25) and here > road.soft(x + 0.25) and here - road.soft(x - REACH) > RISE and here - road.soft(x + REACH) > RISE:
			tops.append(x)
			x += REACH
		x += 0.25
	return tops


func _quiet() -> void:
	title = ""
	advice = ""
	good = false
	spot = NAN
	turning = false
	_hurry()


func _say(title_: String, advice_: String) -> void:
	title = title_
	advice = advice_


## Time runs as always, at once. The film of a spill has its own pace, which is left alone.
func _hurry() -> void:
	_pace = 1.0
	if _slowed:
		_slowed = false
		Engine.time_scale = 1.0


func _process(dt: float) -> void:
	if _pace < 1.0:
		_slowed = true
	if _slowed:
		Engine.time_scale = move_toward(Engine.time_scale, _pace, dt / Engine.time_scale * EASE)
		_slowed = Engine.time_scale < 1.0


func _exit_tree() -> void:
	_hurry()


func _notification(what: int) -> void:
	# Signs should not move slowly because the truck was in the air.
	if what == NOTIFICATION_PAUSED:
		_hurry()


## Something went well once more.
func _learn(key: String, praise: String) -> void:
	if knows(key):
		return
	_saved.set_value(CHAPTER, key, _count(key) + 1)
	learnt.emit(key)
	if active():
		# What went wrong is worth more than praise for something else.
		if _stay > 0.0 and not good:
			return
		_say(praise, "")
		_stay = SAID if praise else 0.0
	else:
		_say("That is all there is to it", "Now bring it home")
		_stay = SAID * 2.0
	good = true


## The load was thrown up: says why.
func _on_crash() -> void:
	if not active() or haul == null or not haul.running:
		return
	_judging = 0.0
	_waiting = 0.0
	_sore = FELT * 2.0
	good = false
	var why := "Too fast for this hill. Slow down with {brake}"
	if _gas_at_start:
		why = "Let go of {drive} before the top"
	elif absf(off) > LANDED:
		why = "The nose was too %s. Lean with {%s}" % (["low", "lean_back"] if off > 0.0 else ["high", "lean_front"])
	_say(HARD, why)
	_stay = BLAME


func _physics_process(dt: float) -> void:
	if haul == null:
		return
	if haul.over or not active() and _stay <= 0.0:
		if title:
			_quiet()
		return
	var truck := haul.truck
	if not haul.running:
		if not knows("go"):
			_say(haul.info.name, "Hold {drive} to drive")
		return
	if not knows("go") and truck.speed > 3.0:
		_learn("go", "")
	_stay -= dt
	_gas = truck.pedal
	_watch_hill(truck, dt)
	var airborne := _watch_flight(truck, dt)
	if airborne or _stay > 0.0:
		return
	good = false
	_say("", "")
	if _waiting > 0.0 and not knows("land") and not spot - truck.global_position.x < ROOM:
		_say("Wheels down", "Now {drive} again")
	elif not is_nan(spot) and _judging <= 0.0:
		_hasty = truck.speed > (CALMER if _hasty else HASTY)
		_say("Hill ahead", "Too fast. Brake with {brake}" if _hasty else "Let go of {drive} before the top")


## Whether the gas is off in time for the top of a hill.
func _watch_hill(truck: Truck, dt: float) -> void:
	var x := truck.global_position.x
	_coasting = _coasting + dt if _gas < 0.1 else 0.0
	if not is_nan(_next) and x >= _next:
		if truck.speed > BRISK and truck.speed < HASTY + 1.0 and _coasting > 0.12:
			_learn("crest", "")
		_next = NAN
	spot = NAN
	for top in _crests:
		if top > x:
			_next = top if top - x < maxf(EARLIEST, truck.speed * EARLY) else NAN
			break
	if not knows("crest") and not is_nan(_next) and not _flying:
		spot = _next - LIFT


## Whether the truck lies like the road when it comes down, and what the driver does about it. Returns
## whether it is in the air.
func _watch_flight(truck: Truck, dt: float) -> bool:
	turning = false
	_waiting = maxf(_waiting - dt, 0.0)
	_sore = maxf(_sore - dt, 0.0)
	if _waiting > 0.0 and _gas > 0.1:
		_waiting = 0.0
		_learn("land", "" if _judging > 0.0 else "And on it goes")
	if _judging > 0.0:
		_judging -= dt
		if _judging <= 0.0:
			_learn("lean", "Soft landing")
	if truck.airborne == 0.0:
		_pace = 1.0
		if _flying:
			_flying = false
			_land()
		_gas_at_start = _gas > 0.1
		_leaned = 0.0
		return false
	# What is over at once is only a bump.
	if not _flying and (truck.airborne < 0.12 or truck.airborne + truck.falls() < Haul.HOP):
		return false
	if not _flying:
		_flying = true
		_flights += 1
		if _flights == 1 and active():
			_saved.set_value(CHAPTER, "runs", _count("runs") + 1)
			if _count("runs") > RUNS:
				want(false)
				return false
	off = rad_to_deg(atan(_road.slope(truck.landing())) - truck.global_rotation.z)
	if absf(truck.lean) > 0.3:
		_leaned += dt
	if knows("lean") or _flights > FLIGHTS or _stay > 0.0 and not good:
		return false
	_pace = SLOW
	good = absf(off) < (LANDED if good and _stay <= 0.0 else CLOSE)
	turning = true
	if _gas > 0.1:
		good = false
		_say("In the air", "Let go of {drive} to keep the nose down")
	elif good:
		_say("In the air", "Hold it like this")
	else:
		_say("In the air", "Hold {%s} until the truck lies like the road" % ("lean_back" if off > 0.0 else "lean_front"))
	return true


func _land() -> void:
	if _sore > 0.0:
		return
	_stay = 0.0
	if _leaned > 0.05 and absf(off) < LANDED:
		_judging = FELT
	if not knows("land") and _gas < 0.1:
		_waiting = PATIENCE
