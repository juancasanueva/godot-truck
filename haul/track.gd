class_name Track
extends RefCounted
## The recording of one run: where the truck was, thirty times a second, and what the run was worth.

const RATE := 30.0
## Place along the road, height, tilt, and how far each wheel is pushed up.
const PER_SAMPLE := 7
## Seconds after which a run is no longer worth keeping.
const LONGEST := 900.0
const MAGIC := 0x314e5552
const HEADER := 32

var seconds := 0.0
var pay := 0
var aboard := 0
var total := 0
## False if part of the run is missing.
var whole := true

var _data := PackedFloat32Array()
var _furthest := PackedFloat32Array()


func size() -> int:
	return _data.size() / PER_SAMPLE


## Offered every tick; keeps what it needs.
func note(time: float, sample: Array) -> void:
	if time < size() / RATE - 0.0001 or not whole:
		return
	if time > LONGEST:
		whole = false
		return
	_data.append_array(PackedFloat32Array(sample))
	_furthest.append(maxf(sample[0], _furthest[-1] if _furthest else -INF))


## Writes down how it ended.
func close(seconds_: float, pay_: int, aboard_: int, total_: int) -> void:
	seconds = seconds_
	pay = pay_
	aboard = aboard_
	total = total_


## Better pay wins; for the same pay, the faster run.
func beats(other: Track) -> bool:
	return other == null or pay > other.pay or (pay == other.pay and seconds < other.seconds)


func pose(time: float) -> PackedFloat32Array:
	var at := clampf(time * RATE, 0.0, size() - 1.0)
	var i := mini(int(at), size() - 2)
	var part := at - i
	var out := _data.slice(i * PER_SAMPLE, (i + 1) * PER_SAMPLE)
	for k in PER_SAMPLE:
		var a := out[k]
		var b := _data[(i + 1) * PER_SAMPLE + k]
		out[k] = lerp_angle(a, b, part) if k == 2 else lerpf(a, b, part)
	return out


## When this run first came by a place on the road.
func time_at(x: float) -> float:
	var i := _furthest.bsearch(x)
	if i <= 0:
		return 0.0
	if i >= _furthest.size():
		return (_furthest.size() - 1) / RATE
	var before := _furthest[i - 1]
	return (i - 1 + (x - before) / maxf(_furthest[i] - before, 0.0001)) / RATE


## The mark tells which road and load the run belongs to. Writes beside the old file first, and only
## then puts the new one in its place.
func write(path: String, mark: int) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_32(MAGIC)
	f.store_64(mark)
	f.store_float(seconds)
	f.store_32(pay)
	f.store_32(aboard)
	f.store_32(total)
	f.store_32(size())
	f.store_buffer(_data.to_byte_array())
	var failed := f.get_error()
	f.close()
	if failed != OK:
		DirAccess.remove_absolute(path + ".new")
		return failed
	return DirAccess.rename_absolute(path + ".new", path)


## The run in a file, or null if there is none that fits.
static func read(path: String, mark: int) -> Track:
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < HEADER or bytes.decode_u32(0) != MAGIC or bytes.decode_s64(4) != mark:
		return null
	var count := bytes.decode_u32(28)
	if count < 2 or count > LONGEST * RATE + 1.0 or bytes.size() != HEADER + count * PER_SAMPLE * 4:
		return null
	var track := Track.new()
	track.close(bytes.decode_float(12), bytes.decode_u32(16), bytes.decode_u32(20), bytes.decode_u32(24))
	track._data = bytes.slice(HEADER).to_float32_array()
	if not is_finite(track.seconds):
		return null
	for value in track._data:
		if not is_finite(value):
			return null
	var most := -INF
	for i in count:
		most = maxf(most, track._data[i * PER_SAMPLE])
		track._furthest.append(most)
	return track
