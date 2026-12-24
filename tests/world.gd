extends SceneTree
## Builds every haul and fails on any script error: godot --headless -s tests/world.gd [-- <index> ...]


class Listener extends Logger:
	var heard: Array[String] = []
	var lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_WARNING:
			return
		lock.lock()
		heard.append("%s:%d %s %s" % [file, line, code, rationale])
		lock.unlock()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t := Check.new()
	var ear := Listener.new()
	OS.add_logger(ear)
	var asked: Array = Array(OS.get_cmdline_user_args()).map(func(a: String) -> int: return int(a))
	for i: int in asked if asked else range(Hauls.ALL.size()):
		if i < 0 or i >= Hauls.ALL.size():
			t.that(false, "there is a haul number %d" % i)
			continue
		ear.heard.clear()
		var haul := Haul.new()
		root.add_child(haul)
		haul.build(i, 1)
		await process_frame
		var what: String = Hauls.ALL[i].name
		t.that(ear.heard.is_empty(), "%s builds without errors: %s" % [what, ear.heard.slice(0, 2)])
		var world := haul.world
		if world == null or world.road == null:
			t.that(false, what + " has a world with a road")
			haul.free()
			continue
		# Only open country in full daylight is bright enough to do without.
		var bright: bool = Hauls.ALL[i].look in ["pasture", "winter", "scree"] and Hauls.ALL[i].hour == "day"
		t.that(world.look.lamps != bright, what + " has its headlights " + ("off" if bright else "on"))
		var boards := world.get_children().filter(func(n: Node) -> bool: return n.has_meta("danger")).size()
		t.that(boards == world.road.dangers.size(), "%s warns of every danger: %d signs for %d" % [what, boards, world.road.dangers.size()])
		haul.free()
	OS.remove_logger(ear)
	t.finish(self)
