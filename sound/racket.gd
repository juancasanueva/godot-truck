class_name Racket
extends Node
## All the sounds of one haul. Everything is played flat, since the camera never leaves the truck.

## What a piece sounds like when it is knocked, each in three versions.
const KNOCKS := {"cheese": "cheese%d", "churn": "churn%d", "crate": "wood%d", "goat": "tinkle%d", "log": "log%d"}
## A wave has turned when it is this far back from the wall, and is heard when it came from this far.
const TURN := 0.015
const SWING := 0.08
const LOOPS := {"engine_idle": 760.0, "engine_mid": 1500.0, "engine_high": 2600.0}

var haul: Haul
var _loops := {}
var _shots: Array[AudioStreamPlayer] = []
var _next := 0
var _pull := 0.0
var _quiet := PackedFloat32Array()
var _jingle := 1.0
var _chat := 4.0
## How far the milk last swung, and where it was heard before that.
var _peak := 0.0
var _from := 0.0


func _ready() -> void:
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limit)
	for name: String in LOOPS.keys() + ["gravel", "planks", "rush", "mud", "rain", "gale", "pour"]:
		_loops[name] = _player("res://sound/%s.ogg" % name, true)
	for i in 14:
		_shots.append(_player("", false))


func _player(path: String, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if path:
		p.stream = load(path)
		(p.stream as AudioStreamOggVorbis).loop = loop
		p.volume_db = -80.0
	add_child(p)
	if loop:
		p.play()
	return p


func follow(haul_: Haul) -> void:
	haul = haul_
	if _loops.has("air"):
		_loops["air"].queue_free()
	_loops["air"] = _player("res://sound/air_%s.ogg" % Looks.air(haul.info), true)
	_quiet.resize(haul.cargo.items.size())
	_quiet.fill(0.6)
	_peak = 0.0
	_from = 0.0
	for body in haul.cargo.items:
		body.body_entered.connect(_on_knock.bind(body, haul.cargo.items.find(body)))
	for i in haul.cargo.herd.size():
		haul.cargo.herd[i].bleated.connect(_on_bleat.bind(i))
	haul.cargo.broke.connect(func(_item: int, _body: RigidBody3D) -> void: _sound("crack%d" % randi_range(0, 2), 0.75, randf_range(0.92, 1.1)))
	if not haul.honked.is_connected(_on_horn):
		haul.honked.connect(_on_horn)
		haul.herd.mooed.connect(_on_moo)
		haul.world.village.tolled.connect(func() -> void: _sound("toll", 0.62))
		haul.world.village.clapped.connect(func() -> void: _sound("applause", 0.5))
		haul.birds.flushed.connect(func(_x: float) -> void: _sound("flutter%d" % randi_range(0, 1), 0.5, randf_range(0.93, 1.07)))
	if haul.spray:
		haul.spray.hit.connect(func(force: float) -> void:
			if not haul.replay.rolling:
				_sound("puddle%d" % randi_range(0, 1), force * 0.7, randf_range(0.9, 1.1)))
	haul.truck.landed.connect(func(force: float) -> void: _sound("landing", force * 0.9, randf_range(0.92, 1.08)))


## Something that happens on the road: heard now, and again when the film of the run is shown.
func _sound(name: String, level: float, pitch := 1.0) -> void:
	if haul.filming() and level >= 0.02:
		haul.reel.hear(name, level, pitch)
	hit(name, level, pitch)


func hit(name: String, level: float, pitch := 1.0) -> void:
	if level < 0.02:
		return
	var p := _shots[_next]
	_next = (_next + 1) % _shots.size()
	p.stream = load("res://sound/%s.ogg" % name)
	p.volume_db = linear_to_db(minf(level, 1.0))
	p.pitch_scale = pitch
	p.play()


## The harder the knock, the louder; and each piece needs a moment before it sounds again.
func _on_knock(_other: Node, body: RigidBody3D, item: int) -> void:
	if _quiet[item] > 0.0:
		return
	var against := haul.truck.linear_velocity if body.global_position.distance_to(haul.truck.global_position) < 4.0 else Vector3.ZERO
	var force := clampf((body.linear_velocity - against).length() * 0.16, 0.0, 1.0)
	if force < 0.10:
		return
	_quiet[item] = 0.16
	_sound(KNOCKS[body.get_meta("kind")] % randi_range(0, 2), force * 0.8, randf_range(0.93, 1.07))
	if _other == haul.truck and not body is Goat:
		_sound("wood%d" % randi_range(0, 2), force * 0.5, randf_range(0.9, 1.1))


## The more it is afraid, the louder; and every goat has a voice of its own.
func _on_bleat(fear: float, number: int) -> void:
	var voice := 0.9 + 0.07 * (number % 4) + randf_range(-0.02, 0.02)
	if fear >= 1.0:
		_sound("shriek%d" % (number % 2), 0.8, voice)
	else:
		_sound("bleat%d" % (number % 3), 0.22 + fear * 0.4, voice)


func _on_horn() -> void:
	_sound("horn", 0.75)


func _on_moo(cow: int, force: float) -> void:
	_sound("moo%d" % (cow % 3), 0.35 + 0.35 * force, randf_range(0.95, 1.05))


## A bell for every few steps of a cow near by.
func _cows(dt: float) -> void:
	for cow in haul.herd.cows:
		var near := smoothstep(32.0, 8.0, absf(cow.position.x - haul.truck.global_position.x))
		if near > 0.0 and randf() < dt * near * (0.18 + 2.2 * minf(cow.view.pace, 1.0)):
			_sound("clank%d" % randi_range(0, 2), near * randf_range(0.10, 0.24), randf_range(0.96, 1.04))


## Bells as the goats walk, and a word between them now and then.
func _herd(dt: float) -> void:
	var walking := 0.0
	for goat in haul.cargo.herd:
		if goat.state != Goat.FREE:
			walking += minf(goat.pace, 1.0)
	_jingle -= dt * walking
	if _jingle < 0.0:
		_jingle = randf_range(0.5, 1.3)
		_sound("tinkle%d" % randi_range(0, 2), 0.16, randf_range(0.92, 1.08))
	_chat -= dt
	if _chat < 0.0:
		_chat = randf_range(5.0, 12.0)
		if haul.cargo.manifest.aboard() > 0:
			_on_bleat(0.05, randi_range(0, 11))


## Milk is heard when a wave turns round at the wall: the further it swung, the louder. A slope alone is silent.
func _milk() -> void:
	var lean := haul.cargo.milk.lean()
	if (lean - _peak) * (_peak - _from) >= 0.0:
		_peak = lean
	elif absf(lean - _peak) > TURN:
		var swing := absf(_peak - _from)
		if swing > SWING:
			_sound("slosh%d" % randi_range(0, 2), clampf(swing * 1.7, 0.0, 0.85), randf_range(0.93, 1.07))
		_from = _peak
		_peak = lean


func _process(dt: float) -> void:
	if haul == null or haul.truck == null:
		return
	for i in _quiet.size():
		_quiet[i] = maxf(_quiet[i] - dt, 0.0)
	if not haul.cargo.herd.is_empty() and not haul.replay.rolling:
		_herd(dt)
	if haul.cargo.milk and not haul.replay.rolling:
		_milk()
	if not haul.replay.rolling:
		_cows(dt)
	var t := haul.truck
	var gas := 0.0 if t.parked else absf(t.pedal)
	_pull = lerpf(_pull, gas, 1.0 - exp(-dt * 7.0))
	var rpm := t.drive.rpm
	var level := 0.26 + 0.34 * _pull
	var mid := smoothstep(800.0, 1350.0, rpm)
	var high := smoothstep(1700.0, 2600.0, rpm)
	_mix("engine_idle", (1.0 - mid) * level * 1.1, rpm / LOOPS.engine_idle)
	_mix("engine_mid", mid * (1.0 - high) * level, rpm / LOOPS.engine_mid)
	_mix("engine_high", high * level * 0.85, rpm / LOOPS.engine_high)
	var rolling := 0.0
	var bridge := 0.0
	for w in t.wheels:
		if w.touch:
			rolling += clampf(absf(t.speed) * 0.045 + absf(w.slip) * 0.09, 0.0, 1.0) * 0.25
			for gap in haul.world.road.gaps:
				if w.point.x > gap.x - 0.5 and w.point.x < gap.y + 0.5:
					bridge += 0.25
	var mire := haul.world.road.mire(t.global_position.x)
	_mix("mud", rolling * mire * 0.9, 0.8 + absf(t.speed) * 0.03)
	_mix("rain", haul.world.look.rain * 0.34, 1.0)
	_mix("gravel", rolling * (1.0 - bridge) * (1.0 - mire * 0.8) * 0.65, 0.85 + absf(t.speed) * 0.02)
	_mix("planks", bridge * clampf(absf(t.speed) * 0.18, 0.0, 0.8), clampf(absf(t.speed) * 0.105 / 0.3, 0.3, 3.0))
	_mix("rush", clampf(absf(t.speed) * 0.018 + minf(t.airborne, 0.6) * 0.3, 0.0, 0.4), 1.0)
	_mix("air", 0.42, 1.0)
	_mix("pour", clampf(sqrt(haul.cargo.milk.over.length() / 300.0), 0.0, 1.0) * 0.8 if haul.cargo.milk else 0.0, 1.0)
	var roar := haul.gusts.roar(t.global_position.x)
	_mix("gale", roar * 0.62, 0.86 + 0.22 * roar)


func _mix(name: String, level: float, pitch: float) -> void:
	var p: AudioStreamPlayer = _loops[name]
	p.volume_db = linear_to_db(maxf(level, 0.0001))
	p.pitch_scale = clampf(pitch, 0.25, 3.0)
