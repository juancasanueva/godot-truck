extends SceneTree
## The menu shows every haul, region by region, and keeps what older versions saved: godot --headless -s tests/menu.gd

const FILE := "user://menu_test.cfg"
const RUNS := "user://menu_test_runs/"


func _initialize() -> void:
	_run.call_deferred()


func _open() -> Node:
	var game: Node = load("res://haul/main.tscn").instantiate()
	game.file = FILE
	root.add_child(game)
	while game._busy or game.haul == null or not game.post.visible:
		await process_frame
	return game


func _signs(game: Node) -> Array:
	return game.post.get_children().filter(func(c: Node) -> bool: return c is Sign and c.note != "")


## Drives a moment, loses some of the load, and is at the gate.
func _deliver(game: Node, lose: int, ticks: int) -> void:
	game._line_up(true)
	game.state = game.RUN
	game.haul.start()
	for i in ticks:
		await physics_frame
	for i in lose:
		game.haul.cargo.manifest.drop(i)
	game.haul.truck.global_position.x = game.haul.goal_x + 0.5
	while not game.slip.visible:
		await process_frame


## The best delivery is kept, and comes along on the next run.
func _best(t: Check, game: Node) -> void:
	await game._go(0)
	t.that(game.best == null and game.haul.rival == null, "nobody to race on the first run")
	game.haul.start()
	game.haul._finish(false, "Wheels up")
	while not game.slip.visible:
		await process_frame
	t.that(game.best == null, "a lost load is no best run")
	await _deliver(game, 2, 60)
	var first: Track = game.best
	t.that(first != null and first.aboard == 12, "the first delivery is the best so far")
	t.that(FileAccess.file_exists(RUNS + "hayloft_run.run"), "and it is saved")
	t.that(game.saved.get_value("Hayloft Run", "score") == 5000, "what an older version paid still counts")
	await _deliver(game, 3, 60)
	t.that(game.best == first and game.haul.rival == first, "a poorer one leaves it alone")
	game.saved.set_value("Hayloft Run", "mark", 1)
	await _deliver(game, 0, 60)
	t.that(game.best != first and game.best.aboard == 14, "a better one takes its place")
	t.that(game.saved.get_value("Hayloft Run", "score") == game.best.pay, "what was paid on a road that has changed does not count")
	game._line_up(true)
	t.that(game.haul.rival == game.best, "and drives along next time")
	var g := InputEventAction.new()
	g.action = "ghost"
	g.pressed = true
	game._unhandled_input(g)
	t.that(game.haul.rival == null and not game.ghostly, "one key sends it away")
	game._line_up(true)
	t.that(game.haul.rival == null, "for the next run too")


func _press(game: Node, action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	game._unhandled_input(e)


func _offers(game: Node, title: String) -> Array:
	return game.after.get_children().filter(func(c: Node) -> bool: return c is Sign and not c.is_queued_for_deletion() and c.title == title)


## Drives a moment, then this many pieces go at once, and the haul ends.
func _lose(game: Node, count: int, delivered: bool) -> void:
	game._line_up(true)
	game.state = game.RUN
	game.haul.start()
	for i in 200:
		await physics_frame
	for i in count:
		game.haul.cargo.manifest.drop(i)
		game.haul.reel.lose(i, 0.0)
	game.haul._finish(delivered, "" if delivered else "Nothing left to deliver")
	while game.state == game.DONE and not game.slip.visible:
		await process_frame


## A bad spill is shown again before the note, and whenever one asks for it.
func _film(t: Check, game: Node) -> void:
	await _lose(game, 5, false)
	t.that(game.state == game.REPLAY and game.haul.replay.rolling and game.film.visible, "a lost load is shown again")
	t.that(not game.slip.visible and not game.hud.visible, "with nothing in front of it")
	for action: String in ["drive", "brake", "lean_back", "lean_front", "camera"]:
		_press(game, action)
	t.that(game.state == game.REPLAY, "keys that are still held from driving do not skip it")
	_press(game, "ui_accept")
	await process_frame
	t.that(game.state == game.DONE and game.slip.visible and Engine.time_scale == 1.0, "one key goes on to the note")
	var signs := _offers(game, "Watch it again")
	t.that(signs.size() == 1, "where it can be watched again")
	if signs.size() == 1:
		signs[0].grab_focus()
		signs[0].pressed.emit()
		t.that(game.state == game.REPLAY and not game.slip.visible and not game.after.visible, "as often as one likes")
		while game.state == game.REPLAY:
			await process_frame
		t.that(game.state == game.DONE and game.slip.visible and game.after.visible, "and then the note is back")
		t.that(root.gui_get_focus_owner() == signs[0], "with the focus where it was")
		signs[0].pressed.emit()
	_press(game, "again")
	t.that(game.state == game.READY and not game.haul.replay.rolling and Engine.time_scale == 1.0, "starting again works in the middle of it")
	for i in 30:
		await process_frame
	t.that(game.state == game.READY and not game.slip.visible and game.hud.visible, "and no note turns up later")

	await _lose(game, 1, true)
	t.that(game.state == game.DONE and game.slip.visible, "one piece is not worth stopping for")
	t.that(_offers(game, "Watch it again").size() == 1, "but it can be watched")
	await _lose(game, 0, true)
	t.that(_offers(game, "Watch it again").is_empty(), "a full load has nothing to show")


func _find(game: Node, start: String) -> Sign:
	for c in game.post.get_children():
		if c is Sign and not c.is_queued_for_deletion() and c.title.begins_with(start):
			return c
	return null


## Who made what, and the licenses that have to travel with the game.
func _about(t: Check, game: Node) -> void:
	game._menu()
	t.that(_find(game, "About") != null and not game.board.visible, "there is a sign that leads to what the game is about")
	_find(game, "About").pressed.emit()
	t.that(game.post.heading == "About" and game.board.visible and not game.board.reading, "a sheet of paper tells about it")
	var said: String = game.board.words()
	for name: String in [ProjectSettings.get_setting("application/config/version"), "%d hauls" % Hauls.ALL.size(), "Godot Engine 4.8", "Blender", "Poly Haven", "Barlow"]:
		t.that(name != "" and said.contains(name), "it names " + name)
	t.that(game.board.position.x > game.post.position.x + 416.0 and game.get_viewport().get_visible_rect().encloses(game.board.get_rect()), "beside the signs and on the screen")
	var opened := []
	game.browse = func(url: String) -> void: opened.append(url)
	_find(game, "The game's page").pressed.emit()
	t.that(opened == ["https://runaway-rind.juancasanueva.com"], "one sign opens the web page of the game, %s" % [opened])
	opened.clear()
	var privacy := _find(game, "Privacy policy")
	t.that(privacy != null, "there is a sign for the privacy policy")
	if privacy:
		privacy.pressed.emit()
		t.that(opened == ["https://runaway-rind.juancasanueva.com/privacy"], "which opens it, %s" % [opened])
	_find(game, "Licenses").pressed.emit()
	t.that(game.post.heading == "Licenses" and game.board.reading, "the licenses have a page of their own")
	said = game.board.words()
	for part: String in [FileAccess.get_file_as_string("res://LICENSE"), Engine.get_license_text(), FileAccess.get_file_as_string("res://view/fonts/OFL.txt"), Engine.get_license_info()["Zlib"]]:
		t.that(part.length() > 500 and said.contains(part.strip_edges()), "with the whole of the one that begins " + part.strip_edges().left(40))
	t.that(said.begins_with(ProjectSettings.get_setting("application/config/name")) and said.contains("Copyright (c) 2026 Juan Casanueva"), "the license of the game itself comes first")
	t.that(Engine.get_copyright_info().all(func(p: Dictionary) -> bool: return said.contains(p.name)), "and every part of the engine")
	for i in 30:
		await process_frame
	var from: float = game.board.scroll()
	Input.action_press("ui_down")
	for i in 30:
		await process_frame
	Input.action_release("ui_down")
	t.that(from == 0.0 and game.board.scroll() > 50.0, "it can be read without a mouse, down to %.0f" % game.board.scroll())
	_press(game, "back")
	t.that(game.post.heading == "About" and not game.board.reading and game.board.visible, "back leads to the sheet")
	t.that(root.gui_get_focus_owner() == _find(game, "Licenses"), "with the focus where it was")
	_press(game, "back")
	t.that(_find(game, "About") != null and not game.board.visible, "and once more to the hauls")


## Every run is written down once, however it ends, and the page tells about all of them.
func _logbook(t: Check, game: Node) -> void:
	game.saved.erase_section(Logbook.CHAPTER)
	await _deliver(game, 2, 60)
	game._line_up(true)
	_t_row(t, game, "Hauls", "1 delivered, 0 lost, 0 given up", "a delivery is written down once")
	await _lose(game, 1, false)
	_t_row(t, game, "Hauls", "1 delivered, 1 lost, 0 given up", "so is a lost load")
	game._line_up(true)
	game._line_up(true)
	_t_row(t, game, "Hauls", "1 delivered, 1 lost, 0 given up", "waiting at the start is no haul")
	game.state = game.RUN
	game.haul.start()
	for i in 30:
		await physics_frame
	_press(game, "back")
	t.that(game.state == game.PAUSED, "a pause")
	game._menu()
	_t_row(t, game, "Hauls", "1 delivered, 1 lost, 1 given up", "and leaving is giving up")
	var kept := ConfigFile.new()
	kept.load(FILE)
	t.that(kept.get_value(Logbook.CHAPTER, "driven", 0) == 3, "all of it is saved at once")
	t.that(_find(game, "Logbook") != null and not game.board.visible, "a sign leads to it")
	_find(game, "Logbook").pressed.emit()
	t.that(game.post.heading == "Logbook" and game.board.visible and not game.board.reading, "a sheet of paper tells about it")
	var said: String = game.board.words()
	for r: Array in game.book.rows() + game.book.lost():
		t.that(r[1] != "" and said.contains("%s: %s" % r), "it says %s: %s" % r)
	t.that(said.contains(game.book.since()) and game.book.since() != "", "and since when")
	t.that(game.board.position.x > game.post.position.x + 416.0 and game.get_viewport().get_visible_rect().encloses(game.board.get_rect()), "beside the signs and on the screen")
	t.that(_find(game, "Back") != null and _find(game, "Badges") != null, "with a way back, and one to the badges")
	_press(game, "back")
	t.that(_find(game, "Logbook") != null and not game.board.visible, "that leads to the hauls")
	_find(game, "About").pressed.emit()
	t.that(game.board.words().contains("Juan Casanueva") and not game.board.words().contains("given up"), "the next sheet is a clean one")
	game._menu()


## Badges are won at the end of a haul, told about once, and have a page of their own.
func _badges(t: Check, game: Node) -> void:
	await game._go(0)
	game.saved.erase_section(Badges.CHAPTER)
	await _deliver(game, 0, 60)
	t.that(game.prize.visible and game.prize.keys == ["full"], "a full load comes with a card, %s" % [game.prize.keys])
	t.that(game.prize.position.x > game.after.position.x + 416.0 and game.prize.get_rect().end.x < game.slip.position.x and game.get_viewport().get_visible_rect().encloses(game.prize.get_rect()), "between the signs and the note")
	await _lose(game, 13, true)
	t.that(game.state == game.REPLAY and not game.prize.visible, "no card gets in front of the film")
	_press(game, "ui_accept")
	await process_frame
	t.that(game.prize.visible and game.prize.keys == ["one"], "the next note only tells what is new, %s" % [game.prize.keys])
	_offers(game, "Watch it again")[0].pressed.emit()
	t.that(not game.prize.visible, "the card is out of the way of the film")
	_press(game, "ui_accept")
	for i in 3:
		await process_frame
	t.that(game.prize.visible and game.slip.visible, "and back with the note")
	await _deliver(game, 2, 60)
	t.that(not game.prize.visible, "most notes come without a card")
	# Won while nobody was looking at a note.
	game._line_up(true)
	game.state = game.RUN
	game.haul.start()
	game.saved.set_value(Logbook.CHAPTER, "lost_goat", 100.0)
	for i in 30:
		await physics_frame
	game._line_up(true)
	await _deliver(game, 2, 60)
	t.that(game.prize.visible and game.prize.keys == ["goats"], "a badge from a haul that was given up waits for the next note, %s" % [game.prize.keys])
	game.prize.give(Badges.ALL.map(func(b: Dictionary) -> String: return b.key))
	game._fit()
	t.that(game.get_viewport().get_visible_rect().encloses(game.prize.get_rect()), "however many there are, they fit on the screen")
	game._menu()
	t.that(not game.prize.visible, "the menu has no cards")
	for h in Hauls.ALL:
		if h.look == "winter":
			game.saved.set_value(h.name, "medal", 1)
	_find(game, "Logbook").pressed.emit()
	t.that(game.badges.has("winter"), "old medals win a badge as soon as one looks")
	t.that(_find(game, "Badges").side == "4 of 12", "the sign tells how many there are, " + _find(game, "Badges").side)
	_find(game, "Badges").pressed.emit()
	t.that(game.post.heading == "Badges" and game.board.visible, "they have a page of their own")
	for b: Dictionary in Badges.ALL:
		t.that(game.board.words().contains(b.name) and game.board.words().contains(b.what), "%s is on it" % b.name)
	t.that(game.board.position.x > game.post.position.x + 416.0 and game.get_viewport().get_visible_rect().encloses(game.board.get_rect()), "beside the signs and on the screen")
	_press(game, "back")
	t.that(game.post.heading == "Logbook" and root.gui_get_focus_owner() == _find(game, "Badges"), "back leads to the logbook")
	_press(game, "back")
	_find(game, "About").pressed.emit()
	t.that(game.board.words().contains("Juan Casanueva") and not game.board.words().contains("Calm herd") and game.board._badges == null, "and the next sheet is a clean one")
	game._menu()
	var kept := ConfigFile.new()
	kept.load(FILE)
	t.that(["full", "one", "goats", "winter"].all(func(k: String) -> bool: return kept.has_section_key(Badges.CHAPTER, k)), "all of them are saved")


## After the last haul, and whenever one likes from then on, the truck rolls home.
func _way_home(t: Check, game: Node) -> void:
	var last := Hauls.ALL.size() - 1
	game.saved.erase_section(Hauls.ALL[last].name)
	game._menu()
	_find(game, "Logbook").pressed.emit()
	t.that(_find(game, "The Way Home") == null, "nobody goes home before the last haul")
	await game._go(last)
	await _lose(game, 0, false)
	t.that(_offers(game, "The Way Home").is_empty(), "nor when it is lost")
	await _deliver(game, 0, 60)
	t.that(_offers(game, "Next haul").is_empty() and _offers(game, "The Way Home").size() == 1, "after the last haul there is one more sign")
	t.that(root.gui_get_focus_owner() == _offers(game, "The Way Home")[0], "and it has the focus")
	var driven: float = game.book.sum("driven")
	game.musical = true
	_offers(game, "The Way Home")[0].pressed.emit()
	while game.homeward == null:
		await process_frame
	t.that(game.state == game.HOME and game.haul.info.name == "The Way Home", "it leads to the way home")
	t.that(game.farewell.visible and game.film.visible and not game.slip.visible and not game.after.visible and not game.hud.visible, "with nothing in front of it")
	t.that(game.homeward._player.playing and not game.music.playing, "and a tune of its own")
	for action: String in ["drive", "brake", "lean_back", "lean_front", "camera", "again", "horn", "ghost"]:
		_press(game, action)
	for i in 240:
		await process_frame
	t.that(game.state == game.HOME and game.haul.running and game.haul.truck.speed > 0.5 and not game.band.playing(), "the truck drives by itself")
	_press(game, "ui_accept")
	while game.state == game.HOME:
		await process_frame
	t.that(game.state == game.MENU and game.homeward == null and not game.farewell.visible and not game.film.visible and game.post.visible, "one key ends it, and the hauls are back")
	t.that(game.haul.index == last and game.saved.get_value("game", "last") == Hauls.ALL[last].name, "with the last one in front")
	t.that(game.book.sum("driven") == driven and not game.saved.has_section("The Way Home"), "nothing of it is written down")
	_find(game, "Logbook").pressed.emit()
	t.that(_find(game, "The Way Home") != null, "from now on it can be seen from the logbook")
	game.musical = false
	_find(game, "The Way Home").pressed.emit()
	while game.homeward == null:
		await process_frame
	t.that(not game.board.visible and not game.homeward._player.playing, "without music for those who want none")
	_press(game, "back")
	while game.state == game.HOME:
		await process_frame
	t.that(_find(game, "Logbook") != null, "and back leads out of it as well")


func _t_row(t: Check, game: Node, label: String, text: String, what: String) -> void:
	for r: Array in game.book.rows():
		if r[0] == label:
			t.that(r[1] == text, "%s: %s" % [what, r[1]])
			return
	t.that(false, "%s: no line for it" % what)


## Someone who has never driven gets tips on the road, and keeps what they have learnt.
func _first_drive(t: Check) -> void:
	DirAccess.remove_absolute(FILE)
	var game: Node = await _open()
	t.that(game.lessons.active(), "a new player gets tips")
	await game._go(0)
	for i in 5:
		await physics_frame
	t.that(game.lessons.haul == game.haul and game.lessons.advice == "Hold {drive} to drive", "the first one before the start: " + game.lessons.advice)
	t.that(game.hud.hints == 0.0, "without the list of all keys")
	Input.action_press("drive")
	while not game.lessons.knows("go"):
		await physics_frame
	Input.action_release("drive")
	var kept := ConfigFile.new()
	kept.load(FILE)
	t.that(kept.get_value("lessons", "go", 0) == 1, "what is learnt is written down at once")
	game._pause()
	_offers(game, "All hauls")[0].pressed.emit()
	while game._busy or game.state != game.MENU:
		await process_frame
	game._go_home()
	while game.homeward == null:
		await process_frame
	for i in 240:
		await physics_frame
	t.that(game.haul.running and game.lessons.haul == null and game.lessons.title == "", "nobody is taught on the way home")
	_press(game, "back")
	while game.state == game.HOME or game._busy:
		await process_frame
	game.free()
	game = await _open()
	t.that(game.lessons.active() and game.lessons.knows("go"), "the rest is still to be learnt the next day")
	game.free()


## The page of settings, and that what is chosen there lasts.
func _settings(t: Check, game: Node) -> void:
	game._menu()
	var find := func(start: String) -> Sign:
		for c in game.post.get_children():
			if c is Sign and not c.is_queued_for_deletion() and c.title.begins_with(start):
				return c
		return null
	t.that(find.call("Settings") != null and find.call("Shaking") == null, "settings have a page of their own")
	find.call("Settings").pressed.emit()
	for title: String in ["Picture", "Sound", "Music", "Shaking", "Tips"]:
		t.that(find.call(title) != null, "%s is on it" % title)
	t.that(find.call("Shaking").title == "Shaking: on" and not game.haul.eye.steady, "shaking is on at first")
	find.call("Shaking").pressed.emit()
	t.that(find.call("Shaking").title == "Shaking: off" and game.haul.eye.steady and not game.rumble.on, "and can be turned off")
	t.that(find.call("Music").title == "Music: on" and game.music.playing and game.band.on, "music is on at first")
	find.call("Music").pressed.emit()
	t.that(find.call("Music").title == "Music: off" and not game.music.playing and not game.band.on, "and can be turned off, here and on the road")
	t.that(find.call("Tips").title == "Tips: off" and not game.lessons.active(), "whoever has medals gets no tips")
	find.call("Tips").pressed.emit()
	t.that(find.call("Tips").title == "Tips: on" and game.lessons.active(), "unless they want them again")
	find.call("Tips").pressed.emit()
	t.that(find.call("Tips").title == "Tips: off" and not game.lessons.active(), "and can send them away")
	_press(game, "back")
	t.that(find.call("Settings") != null and find.call("Shaking") == null, "back leads to the hauls")
	t.that(not game.music.playing, "where it stays quiet")
	await game._go(1)
	t.that(game.waiting.text == Hauls.ALL[1].name, "a haul that was picked is named while it loads")
	t.that(game.haul.eye.steady, "the next haul is steady too")
	var kept := ConfigFile.new()
	kept.load(FILE)
	t.that(kept.get_value("game", "music", true) == false and kept.get_value("game", "shaking", true) == false, "both choices are kept")


func _run() -> void:
	var t := Check.new()
	# What the first version wrote: the place in its list of three, and medals by name.
	var old := ConfigFile.new()
	old.set_value("game", "last", 2)
	old.set_value("game", "quality", 0)
	old.set_value("Scree Pass", "medal", 3)
	old.set_value("Hayloft Run", "score", 5000)
	old.save(FILE)
	var game: Node = await _open()
	t.that(game.haul.info.name == "Scree Pass", "an old save opens on the haul it meant, not " + game.haul.info.name)
	t.that(game.waiting.text == "Loading…", "the wait for the menu does not name a haul, but says " + game.waiting.text)
	t.that(_signs(game)[0].title == "Scree Pass" and _signs(game)[0].medal == 3, "its medal is still there")
	t.that(root.gui_get_focus_owner() == _signs(game)[0], "the last haul has the focus")
	var seen := {}
	for i in Hauls.REGIONS.size():
		for s: Sign in _signs(game):
			seen[s.title] = true
		game._turn(1, 0)
	t.that(seen.size() == Hauls.ALL.size(), "going right shows all %d hauls, not %d" % [Hauls.ALL.size(), seen.size()])
	var home := Hauls.index_of("Scree Pass") / Hauls.PER_REGION
	t.that(game.region == home, "and ends where it began")
	game._turn(-1, 2)
	t.that(game.region == home - 1 and root.gui_get_focus_owner() == _signs(game)[1], "going left keeps the focus on the same place")
	for i in home:
		game._turn(-1, 0)
	t.that(game.region == Hauls.REGIONS.size() - 1, "going left from the first region leads to the last")
	var saved := ConfigFile.new()
	game._store("camera", 0)
	saved.load(FILE)
	t.that(saved.get_value("game", "last") is String, "the last haul is saved by its name")
	await _best(t, game)
	await _film(t, game)
	await _settings(t, game)
	await _about(t, game)
	await _logbook(t, game)
	await _badges(t, game)
	await _way_home(t, game)
	await game._go(0)
	game.state = game.RUN
	game.haul.start()
	for i in 30:
		await physics_frame
	game.free()
	game = await _open()
	_t_row(t, game, "Hauls", "6 delivered, 2 lost, 3 given up", "a haul that ends with the window is written down too")
	t.that(game.best != null and game.best.aboard == 14, "the best run is still there the next day")
	t.that(not game.ghostly, "and so is the wish to drive alone")
	t.that(game.haul.eye.steady and not game.rumble.on, "and the wish for a steady picture")
	game.free()
	await _first_drive(t)
	for name in DirAccess.get_files_at(RUNS):
		DirAccess.remove_absolute(RUNS + name)
	DirAccess.remove_absolute(RUNS)
	DirAccess.remove_absolute(FILE)
	t.finish(self)
