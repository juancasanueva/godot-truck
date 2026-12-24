extends SceneTree
## The music on the road: which piece plays, and how it follows what happens.

var _t := Check.new()
var _haul: Haul
var _band: Band


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_pieces()
	_haul = Haul.new()
	root.add_child(_haul)
	_haul.build(0, 0)
	_band = Band.new()
	root.add_child(_band)
	_band.follow(_haul)
	await _road()
	await _loss()
	await _switch()
	await _ending()
	_t.finish(self)


func _wait(seconds: float) -> void:
	for i in int(seconds * 120.0):
		await process_frame


func _pieces() -> void:
	var picked := {}
	for info: Dictionary in Hauls.ALL:
		picked[info.name] = Band.tune(info)
	_t.that(picked["Hayloft Run"] == "day", "a day in the pasture has the piece for the day")
	for info: Dictionary in Hauls.ALL:
		var want := "snow" if info.look == "winter" else ("night" if info.get("hour", "day") == "night" else "day")
		if picked[info.name] != want:
			_t.that(false, "%s has %s, not %s" % [info.name, picked[info.name], want])
	for name: String in ["day", "night", "snow"]:
		var long := []
		for part: String in Band.PARTS:
			var s: AudioStreamOggVorbis = load("res://sound/ride_%s_%s.ogg" % [name, part])
			long.append(s.get_length())
		_t.that(absf(long[0] - long[1]) < 0.0005 and long[0] > 30.0, "both parts of %s are equally long, %.3f s and %.3f s" % [name, long[0], long[1]])


func _road() -> void:
	await _wait(1.0)
	_t.that(_band.level == 0.0 and not _band.playing(), "nothing plays before the start")
	_haul.start()
	_haul.steer(0.35, 0.0)
	await _wait(2.5)
	_t.that(_band.playing() and _band.level > 0.95, "it plays on the road, at %.2f" % _band.level)
	_t.that(_band.tone > 0.9, "with its melody, at %.2f" % _band.tone)


func _loss() -> void:
	_haul.spilled.emit(0)
	await _wait(0.6)
	_t.that(_band.level < 0.6 and _band.tone < 0.2, "it gives way when something is lost, to %.2f and %.2f" % [_band.level, _band.tone])
	_haul.steer(0.3, 0.0)
	await _wait(5.0)
	_t.that(_band.level > 0.95 and _band.tone > 0.8, "and comes back, to %.2f and %.2f" % [_band.level, _band.tone])
	_haul.steer(0.0, 0.0)
	_haul.truck.parked = true
	await _wait(6.0)
	_t.that(_band.level > 0.95 and _band.tone < 0.2, "the melody waits while the truck does, at %.2f" % _band.tone)
	_haul.truck.parked = false
	var total: int = _haul.cargo.manifest.total
	_t.that(Band.cheer(total, total) == 1.0 and Band.cheer(total / 3, total) < 0.7 and Band.cheer(1, total) > 0.2, "the melody is quieter with little left")


func _switch() -> void:
	_band.on = false
	await _wait(1.5)
	_t.that(_band.level == 0.0 and not _band.playing(), "it can be turned off on the way")
	_band.on = true
	await _wait(2.5)
	_t.that(_band.level > 0.95, "and on again")


func _ending() -> void:
	_haul._finish(true, "")
	await _wait(2.0)
	_t.that(_band.level == 0.0 and not _band.playing(), "it ends with the haul")
	_haul.reset()
	_band.follow(_haul)
	await _wait(0.5)
	_t.that(not _band.playing(), "and is still at the next start")
	_haul.start()
	await _wait(0.5)
	_t.that(_band.playing(), "until the truck drives")
