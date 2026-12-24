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
	t.that(_signs(game)[0].title == "Scree Pass" and _signs(game)[0].medal == 3, "its medal is still there")
	t.that(root.gui_get_focus_owner() == _signs(game)[0], "the last haul has the focus")
	var seen := {}
	for i in Hauls.REGIONS.size():
		for s: Sign in _signs(game):
			seen[s.title] = true
		game._turn(1, 0)
	t.that(seen.size() == Hauls.ALL.size(), "going right shows all %d hauls, not %d" % [Hauls.ALL.size(), seen.size()])
	t.that(game.region == 2, "and ends where it began")
	game._turn(-1, 2)
	t.that(game.region == 1 and root.gui_get_focus_owner() == _signs(game)[1], "going left keeps the focus on the same place")
	for i in 2:
		game._turn(-1, 0)
	t.that(game.region == Hauls.REGIONS.size() - 1, "going left from the first region leads to the last")
	var saved := ConfigFile.new()
	game._store("camera", 0)
	saved.load(FILE)
	t.that(saved.get_value("game", "last") is String, "the last haul is saved by its name")
	await _best(t, game)
	game.free()
	game = await _open()
	t.that(game.best != null and game.best.aboard == 14, "the best run is still there the next day")
	t.that(not game.ghostly, "and so is the wish to drive alone")
	game.free()
	for name in DirAccess.get_files_at(RUNS):
		DirAccess.remove_absolute(RUNS + name)
	DirAccess.remove_absolute(RUNS)
	DirAccess.remove_absolute(FILE)
	t.finish(self)
