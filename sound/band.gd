class_name Band
extends Node
## The music on the road. A piece has two parts that run together: one keeps the time, the other has the tune and follows how it goes.

const PARTS := ["low", "high"]
## How loud it is beside the engine, in decibels.
const LOUD := -11.0
## Seconds it gives way for when something is lost.
const HUSH := 1.6

var on := true
var haul: Haul
## How much of the music is heard, and how much of its tune, from 0 to 1.
var level := 0.0
var tone := 0.0
var _player := AudioStreamPlayer.new()
var _parts := AudioStreamSynchronized.new()
var _tune := ""
var _hush := 0.0
## Where the piece goes on when the same road is tried again.
var _place := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_parts.stream_count = PARTS.size()
	_player.stream = _parts
	add_child(_player)


## The piece that belongs to a haul.
static func tune(info: Dictionary) -> String:
	if info.look == "winter":
		return "snow"
	return "night" if info.get("hour", "day") == "night" else "day"


## How much of the tune is left with so many pieces still aboard.
static func cheer(aboard: int, total: int) -> float:
	return lerpf(0.4, 1.0, float(aboard) / maxi(total, 1))


func follow(haul_: Haul) -> void:
	if not haul_.spilled.is_connected(_on_spilled):
		haul_.spilled.connect(_on_spilled)
	haul = haul_
	_stop()
	_hush = 0.0
	var name := tune(haul.info)
	if name == _tune:
		return
	_tune = name
	_place = 0.0
	for i in PARTS.size():
		var part: AudioStreamOggVorbis = load("res://sound/ride_%s_%s.ogg" % [name, PARTS[i]])
		part.loop = true
		_parts.set_sync_stream(i, part)


func playing() -> bool:
	return _player.playing


func _on_spilled(_item: int) -> void:
	_hush = HUSH


func _stop() -> void:
	if _player.playing:
		_place = _player.get_playback_position()
	_player.stop()
	level = 0.0
	tone = 0.0


func _process(dt: float) -> void:
	if not is_instance_valid(haul):
		return
	_hush = maxf(_hush - dt, 0.0)
	var wanted := 0.0
	if on and haul.running:
		wanted = 0.4 if _hush > 0.0 else 1.0
	if wanted > 0.0 and not _player.playing:
		_player.play(_place)
	level = move_toward(level, wanted, dt * (1.6 if wanted < level else 0.7))
	if level == 0.0:
		_stop()
		return
	var tuneful := 0.0
	if _hush <= 0.0 and absf(haul.truck.speed) > 0.6:
		tuneful = cheer(haul.cargo.manifest.aboard(), haul.cargo.manifest.total)
	tone = move_toward(tone, tuneful, dt * (2.4 if _hush > 0.0 else 0.45))
	_player.volume_db = LOUD + linear_to_db(maxf(level, 0.0001))
	_parts.set_sync_stream_volume(1, linear_to_db(maxf(tone, 0.0001)))
