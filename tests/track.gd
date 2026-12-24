extends SceneTree
## The recording of a run: what it plays back, and which files it refuses: godot --headless -s tests/track.gd

const FILE := "user://track_test/a.run"

var _t := Check.new()


func _initialize() -> void:
	_run()


## A run at 10 m/s over ten seconds, that rolls back for a second in the middle.
func _drive() -> Track:
	var track := Track.new()
	var x := 6.0
	for i in 1201:
		var time := i / 120.0
		if i > 0:
			x += (-2.0 if time > 5.0 and time <= 6.0 else 10.0) / 120.0
		track.note(time, [x, x * 0.1, sin(time), 0.01, 0.02, 0.03, time * 0.01])
	track.close(10.0, 1250, 11, 12)
	return track


func _run() -> void:
	var track := _drive()
	_t.that(track.size() < 330, "a run is thinned out, %d samples for ten seconds" % track.size())
	var pose := track.pose(2.51)
	_t.near(pose[0], 31.1, 0.02, "between two samples it goes straight on")
	_t.near(pose[2], sin(2.51), 0.002, "the tilt follows too")
	_t.near(pose[6], 0.0251, 0.0002, "and the last wheel")
	_t.near(track.pose(-1.0)[0], 6.0, 0.001, "before the start it stands at the start")
	_t.near(track.pose(99.0)[0], track.pose(10.0)[0], 0.001, "after the end it stands at the end")

	_t.near(track.time_at(31.1), 2.51, 0.02, "it knows when it passed a place")
	_t.near(track.time_at(55.9), 4.99, 0.04, "the first time it came by counts, not the second")
	_t.near(track.time_at(60.0), 6.6, 0.05, "rolling back costs time further on")
	_t.near(track.time_at(0.0), 0.0, 0.001, "behind the start is the start")
	_t.near(track.time_at(500.0), 10.0, 0.05, "past the end is the end")

	var other := _drive()
	_t.that(not track.beats(other) and not other.beats(track), "equal runs do not beat each other")
	other.close(9.0, 1250, 11, 12)
	_t.that(other.beats(track), "with equal pay the faster one wins")
	other.close(4.0, 1200, 12, 12)
	_t.that(track.beats(other), "better pay wins, however slow")
	_t.that(track.beats(null), "anything beats nothing")

	DirAccess.remove_absolute(FILE)
	_t.that(Track.read(FILE, 7) == null, "no file, no run")
	_t.that(track.write(FILE, 7) == OK, "a run is written, in a folder of its own")
	var back := Track.read(FILE, 7)
	_t.that(back != null, "and read again")
	if back != null:
		_t.that(back.size() == track.size() and back.pose(7.3) == track.pose(7.3), "the same as it was")
		_t.that([back.seconds, back.pay, back.aboard, back.total] == [10.0, 1250, 11, 12], "with its result")
		_t.near(back.time_at(60.0), track.time_at(60.0), 0.001, "and its times")
	_t.that(Track.read(FILE, 8) == null, "a run on another road is refused")
	_t.that(not FileAccess.file_exists(FILE + ".new"), "nothing is left behind by writing")

	var whole := FileAccess.get_file_as_bytes(FILE)
	for cut: int in [0, 3, 11, 40, whole.size() / 2, whole.size() - 1]:
		_put(whole.slice(0, cut))
		_t.that(Track.read(FILE, 7) == null, "a file cut off after %d bytes is refused" % cut)
	_put(whole + PackedByteArray([1, 2, 3, 4]))
	_t.that(Track.read(FILE, 7) == null, "a file that is too long is refused")
	var bad := whole.duplicate()
	bad.encode_float(bad.size() - 28, NAN)
	_put(bad)
	_t.that(Track.read(FILE, 7) == null, "a run through nowhere is refused")
	bad = whole.duplicate()
	bad.encode_u32(0, 12345)
	_put(bad)
	_t.that(Track.read(FILE, 7) == null, "something else entirely is refused")
	DirAccess.remove_absolute(FILE)
	DirAccess.remove_absolute(FILE.get_base_dir())

	var long := Track.new()
	for i in int(Track.LONGEST * 30.0) + 90:
		long.note(i / 30.0, [float(i), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	_t.that(not long.whole, "a run that takes for ever is not kept")
	_marks()
	_t.finish(self)


## A run belongs to one road, with one load.
func _marks() -> void:
	var seen := {}
	for haul: Dictionary in Hauls.ALL:
		seen[Hauls.mark(haul)] = true
	_t.that(seen.size() == Hauls.ALL.size(), "every haul has its own mark")
	var haul: Dictionary = Hauls.ALL[0].duplicate(true)
	var mark := Hauls.mark(haul)
	_t.that(mark == Hauls.mark(Hauls.ALL[0]), "the same road has the same mark")
	haul.name = "Another Name"
	_t.that(Hauls.mark(haul) == mark, "whatever it is called")
	for change: Dictionary in [{"seed": -1}, {"par": 1.0}, {"load": "eggs" if haul.get("load", "dairy") != "eggs" else "dairy"}, {"sections": haul.sections.slice(1)}]:
		var other := haul.duplicate(true)
		other.merge(change, true)
		_t.that(Hauls.mark(other) != mark, "another %s, another mark" % change.keys()[0])


func _put(bytes: PackedByteArray) -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
