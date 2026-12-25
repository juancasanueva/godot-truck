extends SceneTree
## The tips for a new driver: they come when they matter, whoever follows them learns to drive, and then they
## are gone: godot --headless -s tests/lessons.gd

var _t := Check.new()
var _saved := ConfigFile.new()
var _haul: Haul
var _lessons: Lessons
## Everything that was said in this run, in order: title, advice, where, how fast, seconds in the air.
var _said := []
var _learnt := []
## The slowest that time has run, in the air and on the ground after it had a moment to recover.
var _slowest := 1.0
var _grounded := 0.0
var _late := 1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_tops()
	_who()
	_words()
	_haul = Haul.new()
	root.add_child(_haul)
	_haul.build(0, 0)
	_lessons = Lessons.new(_saved)
	_lessons.process_mode = Node.PROCESS_MODE_PAUSABLE
	_lessons.learnt.connect(func(key: String) -> void: _learnt.append(key))
	root.add_child(_lessons)
	await _student()
	await _stubborn()
	await _pauses()
	_t.finish(self)


func _tops() -> void:
	for haul in Hauls.ALL:
		var tops := Lessons.crests(RouteProfile.of(haul))
		if tops.size() < 4 or tops[0] < Haul.START_X + 20.0:
			_t.that(false, "%s has hills to learn from, %s" % [haul.name, tops])
	var tops := Lessons.crests(RouteProfile.of(Hauls.ALL[0]))
	_t.that(tops[0] > 50.0 and tops[0] < 75.0, "the first hill of the first haul comes soon, but not at once")


func _who() -> void:
	var saved := ConfigFile.new()
	var lessons := Lessons.new(saved)
	lessons.begin(false)
	_t.that(lessons.active(), "a new driver gets tips")
	lessons.free()
	lessons = Lessons.new(saved)
	lessons.begin(true)
	_t.that(not lessons.active(), "whoever has delivered something does not")
	lessons.want(true)
	_t.that(lessons.active(), "unless they ask for them")
	lessons.free()
	lessons = Lessons.new(saved)
	lessons.begin(true)
	_t.that(lessons.active(), "which still counts the next day")
	lessons.want(false)
	_t.that(not lessons.active(), "and they can be sent away")
	lessons.free()


## A tip taken apart into words and keys, on the keyboard and on a gamepad.
func _words() -> void:
	var hud := Hud.new()
	_t.that(hud._parts("Now {drive} again") == [[false, "Now"], [true, "→"], [false, "again"]], "a tip names the key, %s" % [hud._parts("Now {drive} again")])
	hud.pad = true
	_t.that(hud._parts("Lean with {lean_back}") == [[false, "Lean with"], [true, "Stick"], [true, "↓"]], "or the stick of a gamepad")
	_t.that(hud._parts("") == [], "and praise needs none")
	hud.free()


func _begin() -> void:
	_haul.reset()
	_lessons.follow(_haul)
	_said.clear()
	_slowest = 1.0
	_late = 1.0
	for i in 60:
		await physics_frame
	_note()
	_haul.start()


func _note() -> void:
	var truck := _haul.truck
	if truck.airborne > 0.0:
		_grounded = 0.0
		_slowest = minf(_slowest, Engine.time_scale)
	else:
		_grounded += 1.0 / Engine.physics_ticks_per_second
		if _grounded > 0.5 and _haul.running:
			_late = minf(_late, Engine.time_scale)
	if _lessons.title and (_said.is_empty() or _said[-1][0] != _lessons.title or _said[-1][1] != _lessons.advice):
		_said.append([_lessons.title, _lessons.advice, truck.global_position.x, truck.speed, truck.airborne])


## How often something was said in this run.
func _times(words: String) -> int:
	return _said.filter(func(s: Array) -> bool: return (s[0] + ": " + s[1]).contains(words)).size()


func _medal() -> int:
	return _haul.cargo.manifest.medal(_haul.time, _haul.info.par) if _haul.delivered else 0


## Holds the gas, except where a tip says otherwise, and keeps doing what it has learnt.
func _drive() -> void:
	var tops := Lessons.crests(_haul.world.road)
	await _begin()
	while not _haul.over and _haul.time < 120.0:
		var truck := _haul.truck
		var x := truck.global_position.x
		var gas := 1.0
		for top in tops:
			if x > top - Lessons.LIFT and x < top + 1.0:
				gas = 0.0
			if x > top - Lessons.EARLIEST and x < top and truck.speed > Lessons.HASTY:
				gas = -0.6
		if truck.airborne > 0.0:
			gas = 0.0
		_haul.steer(gas, float(_lessons.advice.contains("{lean_back}")) - float(_lessons.advice.contains("{lean_front}")))
		await physics_frame
		_note()


func _student() -> void:
	await _drive()
	_t.that(_said[0][0] == "Hayloft Run" and _said[0][1] == "Hold {drive} to drive", "first of all, how to drive")
	_t.that(_said[1][0] == "Hill ahead" and _said[1][2] < 40.0, "then the hill, well before its top, at %.0f" % _said[1][2])
	_t.that(_times("Too fast") >= 1 and _times("Too fast") <= 2, "said without wavering, %d times" % _times("Too fast"))
	var flight: Array = _said.filter(func(s: Array) -> bool: return s[0] == "In the air")[0]
	_t.that(flight[4] > 0.1 and flight[2] < 75.0, "then what to do in the air, once there")
	_t.that(_said.all(func(s: Array) -> bool: return s[4] == 0.0 or s[0] in ["In the air", Lessons.HARD]), "where nothing else is said")
	_t.that(_times("Soft landing") >= 1, "a landing that went well is praised")
	_t.near(_slowest, Lessons.SLOW, 0.01, "time runs slowly in the air")
	_t.near(_late, 1.0, 0.001, "and as always on the ground")
	_t.that(_medal() >= 1, "whoever does all that wins a medal at once, with %d of %d" % [_haul.cargo.manifest.aboard(), _haul.cargo.manifest.total])
	_t.that(_lessons.title == "" and Engine.time_scale == 1.0, "at the gate there is nothing left to say")
	for go in 2:
		if _lessons.active():
			await _drive()
	_t.that(not _lessons.active(), "after three runs all is learnt, %s" % [_learnt])
	_t.that(_times("That is all there is to it") == 1, "and said so")
	for key: String in Lessons.ALL:
		_t.that(_learnt.count(key) == Lessons.ALL[key], "%s went well %d times" % [key, _learnt.count(key)])
	await _drive()
	_t.that(_said.is_empty() and _slowest == 1.0, "then there are no more tips, and time runs as always")


## Holds the gas and leaves it there.
func _stubborn() -> void:
	_lessons.want(true)
	_learnt.clear()
	for go in Lessons.RUNS + 1:
		await _begin()
		while not _haul.over and _haul.time < (120.0 if go < 2 else 9.0):
			_haul.steer(1.0, 0.0)
			await physics_frame
			_note()
		if go < 2:
			_t.that(_times(Lessons.HARD + ": Let go of {drive} before the top") >= 1, "whoever does not listen is told why the load flew up")
			_t.that(_times("In the air: Let go of {drive}") >= 1, "and to let go in the air")
			_t.that(_medal() <= 1, "and wins next to nothing, %d aboard" % _haul.cargo.manifest.aboard())
			_t.that(_learnt == ["go"], "and has learnt nothing but to drive, %s" % [_learnt])
	_t.that(not _lessons.active() and _slowest == 1.0, "after %d runs the tips give up" % Lessons.RUNS)


## Time never stays slow when the flight is cut short.
func _pauses() -> void:
	_lessons.want(true)
	for how: String in ["pause", "again", "leave", "send away"]:
		await _begin()
		while _lessons.title != "In the air" or Engine.time_scale > 0.5:
			_haul.steer(1.0, 0.0)
			await physics_frame
		match how:
			"pause":
				paused = true
				_t.near(Engine.time_scale, 1.0, 0.001, "signs do not move slowly")
				paused = false
				for i in 30:
					await physics_frame
				_t.that(Engine.time_scale < 0.9, "after a pause time runs slowly again")
			"again":
				_haul.reset()
				_lessons.follow(_haul)
			"leave":
				_lessons.follow(null)
			"send away":
				_lessons.want(false)
		if how != "pause":
			_t.that(Engine.time_scale == 1.0 and _lessons.title == "", "%s: time runs as always" % how)
