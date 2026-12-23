class_name Racket
extends Node
## All the sounds of one haul. Everything is played flat, since the camera never leaves the truck.

const LOOPS := {"engine_idle": 760.0, "engine_mid": 1500.0, "engine_high": 2600.0}

var haul: Haul
var _loops := {}
var _shots: Array[AudioStreamPlayer] = []
var _next := 0
var _pull := 0.0
var _quiet := PackedFloat32Array()


func _ready() -> void:
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limit)
	for name: String in LOOPS.keys() + ["gravel", "planks", "rush"]:
		_loops[name] = _player("res://sound/%s.ogg" % name, true)
	for i in 10:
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
	for body in haul.cargo.items:
		body.body_entered.connect(_on_knock.bind(body, haul.cargo.items.find(body)))
	haul.truck.landed.connect(func(force: float) -> void: hit("landing", force * 0.9, randf_range(0.92, 1.08)))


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
	hit(("cheese%d" if body.get_meta("kind") == "cheese" else "churn%d") % randi_range(0, 2), force * 0.8, randf_range(0.93, 1.07))
	if _other == haul.truck:
		hit("wood%d" % randi_range(0, 2), force * 0.5, randf_range(0.9, 1.1))


func _process(dt: float) -> void:
	if haul == null or haul.truck == null:
		return
	for i in _quiet.size():
		_quiet[i] = maxf(_quiet[i] - dt, 0.0)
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
	_mix("gravel", rolling * (1.0 - bridge) * 0.65, 0.85 + absf(t.speed) * 0.02)
	_mix("planks", bridge * clampf(absf(t.speed) * 0.18, 0.0, 0.8), clampf(absf(t.speed) * 0.105 / 0.3, 0.3, 3.0))
	_mix("rush", clampf(absf(t.speed) * 0.018 + minf(t.airborne, 0.6) * 0.3, 0.0, 0.4), 1.0)
	_mix("air", 0.42, 1.0)


func _mix(name: String, level: float, pitch: float) -> void:
	var p: AudioStreamPlayer = _loops[name]
	p.volume_db = linear_to_db(maxf(level, 0.0001))
	p.pitch_scale = clampf(pitch, 0.25, 3.0)
