extends SceneTree
## The menu shows every haul, region by region, and keeps what older versions saved: godot --headless -s tests/menu.gd

const FILE := "user://menu_test.cfg"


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


func _run() -> void:
	var t := Check.new()
	# What the first version wrote: the place in its list of three, and medals by name.
	var old := ConfigFile.new()
	old.set_value("game", "last", 2)
	old.set_value("game", "quality", 0)
	old.set_value("Scree Pass", "medal", 3)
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
	game.free()
	DirAccess.remove_absolute(FILE)
	t.finish(self)
