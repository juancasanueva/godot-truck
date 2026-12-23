class_name Check
extends RefCounted
## Tiny assertion helper for the headless scripts.

var failed := 0
var passed := 0


func that(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ", what)


func near(a: float, b: float, tolerance: float, what: String) -> void:
	that(absf(a - b) <= tolerance, "%s: %f is not %f" % [what, a, b])


func finish(tree: SceneTree) -> void:
	print("%d passed, %d failed" % [passed, failed])
	tree.quit(1 if failed else 0)
