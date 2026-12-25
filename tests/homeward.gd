extends SceneTree
## The closing scene drives itself home on time, and its pages tell what the logbook knows: godot --headless -s tests/homeward.gd

var _t := Check.new()
var _haul: Haul
var _page: Farewell
var _done := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_road()
	_shots()
	_pages()
	_haul = Haul.new()
	root.add_child(_haul)
	_haul.build_from(Hauls.HOME, 0)
	await _drives()
	await _leaves()
	_t.finish(self)


func _road() -> void:
	_t.that(Hauls.ALL.all(func(h: Dictionary) -> bool: return h.name != Hauls.HOME.name), "the way home is not one of the hauls")
	var road := RouteProfile.of(Hauls.HOME)
	_t.that(road.dangers.is_empty() and road.winds.is_empty(), "nothing on it needs a warning")
	var steep := 0.0
	for i in int(road.length):
		steep = maxf(steep, absf(road.slope(i)))
	_t.that(steep < 0.30, "it is an easy road, %.2f at the steepest" % steep)


func _shots() -> void:
	var tune: AudioStreamOggVorbis = load(Homeward.TUNE)
	_near(tune.get_length(), Homeward.LENGTH, 0.5, "the scene is as long as its tune")
	_t.that(not tune.loop, "which is played once")
	_t.that(Homeward.SHOTS.size() == Farewell.THANKS + 1, "every page has a shot of its own")
	for i in range(1, Homeward.SHOTS.size()):
		var long: float = Homeward.SHOTS[i].at - Homeward.SHOTS[i - 1].at
		_t.that(long > 9.0, "there is time to read page %d, %.1f s" % [i, long])


func _near(a: float, b: float, by: float, what: String) -> void:
	_t.near(a, b, by, what)


func _saved(lost: Dictionary) -> ConfigFile:
	var saved := ConfigFile.new()
	saved.set_value("Hayloft Run", "medal", 3)
	saved.set_value("Last Bell", "medal", 1)
	Logbook.new(saved).add({"name": "Last Bell", "delivered": true, "over": true, "metres": 940.0, "seconds": 99.0,
		"aloft": 12.0, "flights": 14, "farthest": 15.2, "lost": lost})
	saved.set_value(Badges.CHAPTER, "one", "2026-12-25")
	return saved


func _open(saved: ConfigFile) -> void:
	var book := Logbook.new(saved)
	var medals: Array[int] = []
	for h in Hauls.ALL:
		medals.append(saved.get_value(h.name, "medal", 0))
	_page.open(book, Badges.new(saved, book), medals)


func _pages() -> void:
	_page = Farewell.new()
	_page.size = Vector2(1600, 900)
	root.add_child(_page)
	var saved := _saved({"churn": 3, "milk": 1240})
	_open(saved)
	var said := {}
	for i in Homeward.SHOTS.size():
		_page.turn(i)
		said[i] = _page.words()
	_t.that(said[Farewell.TITLE].contains(Hauls.HOME.name) and said[Farewell.TITLE].contains("goat"), "the first page says where it goes, and who comes along")
	var book := Logbook.new(saved)
	for r: Array in book.rows():
		_t.that(said[Farewell.TOTALS].contains("%s: %s" % r) == (r[0] != "Medals"), "the totals are those of the logbook: %s" % r[0])
	for r: Array in book.lost():
		_t.that(said[Farewell.LOST].contains("%s: %s" % r), "so is what was lost: %s: %s" % r)
	_t.that(said[Farewell.LOST].contains("may keep it"), "for whoever finds it")
	_t.that(said[Farewell.WON].contains("2 of 21 medals") and said[Farewell.WON].contains("1 of 12 badges"), "medals and badges are counted, " + said[Farewell.WON])
	for r: Array in Board.credits():
		_t.that(said[Farewell.CREDITS].contains("%s: %s" % r), "the credits name who is behind it: %s" % r[0])
	_t.that(said[Farewell.THANKS].contains("Thank you"), "and the last page says thank you")
	_open(_saved({}))
	_page.turn(Farewell.LOST)
	_t.that(not _page.words().contains("may keep it") and _page.words().contains("Not one piece"), "nobody is told to look for what was never lost")


## The whole scene, from pulling away to the last chord.
func _drives() -> void:
	_open(_saved({"churn": 3}))
	var scene := Homeward.new(_haul, _page, false)
	scene.done.connect(func() -> void: _done = true)
	var honks := []
	_haul.honked.connect(func() -> void: honks.append(scene.time))
	var fast := 0.0
	var tilt := 0.0
	var came := -1.0
	var turned := {}
	root.add_child(scene)
	while not _done:
		await physics_frame
		fast = maxf(fast, _haul.truck.speed)
		tilt = maxf(tilt, absf(_haul.truck.global_rotation.z))
		if not turned.has(_page.page):
			turned[_page.page] = scene.time
		if _haul.over and came < 0.0:
			came = scene.time
			_t.that(_haul.truck.speed > 1.0 and _haul.truck.speed < 5.0, "it rolls in gently, at %.1f m/s" % _haul.truck.speed)
	_near(came, Homeward.ARRIVAL, 1.0, "it is at the gate for the last chord")
	_t.that(_haul.delivered and _haul.mood() == "glad" and _haul.world.village.cheer == 1.0, "the village is glad to see it")
	_t.that(fast > 6.0 and fast < 12.0, "nobody is in a hurry, %.1f m/s at most" % fast)
	_t.that(tilt < 0.40, "it stays on its wheels, %.2f at the steepest" % tilt)
	_t.that(_haul.flights == 0, "and on the ground, not %d times in the air" % _haul.flights)
	_t.that(_haul.cargo.manifest.aboard() == 1, "the goat is still aboard")
	_t.that(honks.size() == 1, "the driver sounds the horn once, not %d times" % honks.size())
	_t.that(turned.size() == Homeward.SHOTS.size(), "every page was up, %s" % [turned.keys()])
	_t.that(_page.dark == 1.0, "it ends in the dark")
	_t.that(_haul.booked, "the logbook hears nothing of it")
	scene.queue_free()


func _leaves() -> void:
	_haul.reset()
	_done = false
	_open(_saved({}))
	var scene := Homeward.new(_haul, _page, true)
	scene.done.connect(func() -> void: _done = true)
	root.add_child(scene)
	while scene.time < 3.0:
		await process_frame
	_t.that(not _done and _page.dark == 0.0, "the light comes up")
	scene.stop()
	scene.stop()
	var from := scene.time
	while not _done:
		await process_frame
	_t.that(scene.time - from < 1.0 and _page.dark == 1.0, "whoever has seen enough is out in %.1f s" % (scene.time - from))
	scene.queue_free()
	await process_frame
