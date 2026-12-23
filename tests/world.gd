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
		ear.heard.clear()
		var haul := Haul.new()
		root.add_child(haul)
		haul.build(i, 1)
		await process_frame
		var what: String = Hauls.ALL[i].name
		t.that(ear.heard.is_empty(), "%s builds without errors: %s" % [what, ear.heard.slice(0, 2)])
		var world := haul.world
		var boards := world.get_children().filter(func(n: Node) -> bool: return n.has_meta("danger")).size()
		t.that(boards == world.road.dangers.size(), "%s warns of every danger: %d signs for %d" % [what, boards, world.road.dangers.size()])
		haul.free()
	OS.remove_logger(ear)
	t.finish(self)
