extends SceneTree
## The game by touch, as on a phone or a tablet: godot --headless --fixed-fps 120 -s tests/touch.gd

const FILE := "user://touch_test.cfg"
const PEDALS := ["drive", "brake", "lean_back", "lean_front"]

var _t := Check.new()
var _game: Node
## A run that can be raced against.
var _run_kept: Track


func _initialize() -> void:
	_run.call_deferred()


func _open(fingers: bool) -> Node:
	var game: Node = load("res://haul/main.tscn").instantiate()
	game.file = FILE
	game.fingers = fingers
	root.add_child(game)
	while game._busy or game.haul == null or not game.post.visible:
		await process_frame
	return game


func _close() -> void:
	_game.queue_free()
	await process_frame
	await process_frame


func _touch(finger: int, at: Vector2, down := true, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	e.canceled = canceled
	root.push_input(e, true)


func _drag(finger: int, from: Vector2, to: Vector2, pace := 0.0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = to
	e.relative = to - from
	e.velocity = (to - from).normalized() * pace
	root.push_input(e, true)


func _on(what: String) -> Vector2:
	return _game.thumbs.spots[what].get_center()


func _tap(what: String) -> void:
	_touch(7, _on(what))
	_touch(7, _on(what), false)


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e, true)


func _held() -> Array:
	return PEDALS.filter(func(a: String) -> bool: return Input.is_action_pressed(a))


func _titles(post: Post) -> Array:
	return post.get_children().filter(func(c: Node) -> bool: return c is Sign and not c.is_queued_for_deletion()).map(func(s: Sign) -> String: return s.title)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
	await process_frame


func _run() -> void:
	_forget()
	_game = await _open(true)
	await _menus()
	await _pedals()
	await _buttons()
	await _words()
	await _shapes()
	await _leaving()
	await _close()
	await _reopened()
	await _desktop()
	_buzz()
	_forget()
	_t.finish(self)


func _forget() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func _menus() -> void:
	_t.that(not _game.thumbs.visible, "no pedals in the menu")
	_t.that("Quit" not in _titles(_game.post) and "About" in _titles(_game.post), "an app is not quit with a sign, %s" % [_titles(_game.post)])
	for place: Callable in [_game._menu, _game._settings, _game._logbook, _game._about]:
		place.call()
		await process_frame
		for s: Sign in _game.post.get_children():
			if s.is_queued_for_deletion():
				continue
			var box := s.get_global_rect()
			_t.that(box.size.y >= 70.0, "%s is large enough for a thumb, %.0f" % [s.title, box.size.y])
			_t.that(root.get_visible_rect().encloses(box), "%s is on the screen, %s" % [s.title, box])
	_game._licenses()
	await _wait(3)
	var at: Vector2 = _game.board.get_global_rect().get_center()
	_touch(0, at)
	for i in 5:
		_drag(0, at - Vector2(0, i * 60), at - Vector2(0, i * 60 + 60))
	_touch(0, at - Vector2(0, 300), false)
	_t.that(_game.board.scroll() > 150.0, "a finger moves the licenses, by %.0f" % _game.board.scroll())
	await _sliding(at)
	_t.that(_game.board.by_hand, "the licenses ask for a finger")
	_key(KEY_F5)
	await _wait(2)
	_t.that(not _game.board.by_hand, "or for keys, when those are used")
	_touch(0, Vector2(800, 10))
	_touch(0, Vector2(800, 10), false)
	_game._menu()


## The text goes where the finger takes it, and glides on only when it is let go.
func _sliding(at: Vector2) -> void:
	_game._licenses()
	await _wait(3)
	for rest: int in [0, 60]:
		_touch(0, at)
		for i in 10:
			_drag(0, at - Vector2(0, i * 10), at - Vector2(0, i * 10 + 10), 900.0)
			await process_frame
		var there: float = _game.board.scroll()
		await _wait(rest)
		_t.that(absf(_game.board.scroll() - there) < 1.0 or rest == 0, "text stays under a finger that rests, %.0f" % (_game.board.scroll() - there))
		there = _game.board.scroll()
		_touch(0, at - Vector2(0, 100), false)
		await _wait(60)
		var far: float = _game.board.scroll() - there
		_t.that(far < 1.0 if rest else far > 30.0, "and glides on after a flick only, %.0f after a rest of %d" % [far, rest])


func _pedals() -> void:
	await _game._go(0)
	await _wait(2)
	_t.that(_game.thumbs.visible and _held() == [], "the pedals are there, and nothing is pressed")
	_touch(0, _on("drive"))
	await _wait(12)
	_t.that(_held() == ["drive"] and _game.state == _game.RUN and _game.haul.truck.pedal > 0.5, "a thumb on the gas drives off, %s" % [_held()])
	_touch(1, _on("lean_back"))
	await _wait(12)
	_t.that(_held() == ["drive", "lean_back"] and _game.haul.truck.lean > 0.3, "the other one leans the truck, %s" % [_held()])
	_drag(1, _on("lean_back"), _on("lean_front"))
	_t.that(_held() == ["drive", "lean_front"], "and slides over to lean it forward, %s" % [_held()])
	_touch(1, _on("lean_front"), false)
	_t.that(_held() == ["drive"], "lifting one leaves the other, %s" % [_held()])
	_drag(0, _on("drive"), _on("drive") - Vector2(0, 260))
	_t.that(_held() == ["drive"], "a thumb that wanders off keeps the gas")
	_drag(0, _on("drive"), _on("brake"))
	_t.that(_held() == ["brake"], "and brakes when it comes to the brake, %s" % [_held()])
	_touch(2, _on("drive"))
	_touch(2, _on("drive"), false, true)
	_t.that(_held() == ["brake"], "a touch that the system takes away is over, %s" % [_held()])
	_tap("back")
	await _wait(2)
	_t.that(_game.state == _game.PAUSED and _held() == [] and not _game.thumbs.visible, "a pause lets go of everything, %s" % [_held()])
	_drag(0, _on_any(), _on_any() + Vector2(4, 0))
	_t.that(_held() == [], "and a thumb still on the glass does nothing")
	_touch(0, _on_any(), false)
	_game._pause()
	await _wait(2)
	_t.that(_game.state == _game.RUN and _game.thumbs.visible and _held() == [], "it goes on without the gas")


func _on_any() -> Vector2:
	return root.get_visible_rect().size * Vector2(0.9, 0.85)


func _buttons() -> void:
	var before: int = _game.view
	_tap("camera")
	_t.that(_game.view != before, "one button for the camera")
	_tap("camera")
	var called := [0]
	_game.haul.honked.connect(func() -> void: called[0] += 1)
	_tap("horn")
	_t.that(called[0] == 1, "one for the horn")
	_t.that(not _game.thumbs.spots.has("ghost"), "none for a ghost that is not there")
	_tap("again")
	await _wait(2)
	_t.that(_game.state == _game.READY and _game.haul.time == 0.0, "and one to start again")
	_game.state = _game.RUN
	_game.haul.start()
	await _wait(200)
	for i in 14:
		_game.haul.cargo.manifest.drop(i)
		_game.haul.reel.lose(i, 0.0)
	_run_kept = _game.haul.track
	_game.haul._finish(false, "Everything is gone")
	for i in 1200:
		if _game.state == _game.REPLAY:
			break
		await physics_frame
	await _wait(3)
	if _game.state == _game.REPLAY:
		_t.that(_game.thumbs.visible and _game.thumbs.spots.keys() == ["ui_accept"], "a film only has a way out, %s" % [_game.thumbs.spots.keys()])
		_key(KEY_F5)
		await _wait(2)
		_t.that(not _game.thumbs.visible and _game.film.hand == 0, "or names the key for it, when keys are used")
		_touch(0, _on_any())
		_touch(0, _on_any(), false)
		await _wait(2)
		_t.that(_game.thumbs.visible and _game.film.hand == 2, "but never both")
		_tap("ui_accept")
	else:
		_t.that(false, "there was a film to skip")
	for i in 1200:
		if _game.slip.visible:
			break
		await physics_frame
	await _wait(2)
	_t.that(_game.slip.visible and not _game.thumbs.visible, "and then comes the delivery note")
	_large(_game.after, "after a haul")
	_t.that(_game.after.get_global_rect().position.x + _game.after.wide() * _game.after.scale.x < _game.slip.position.x, "the signs after a haul leave the note free")
	var here := root.size
	for wide: Vector2i in [Vector2i(1334, 750), Vector2i(2622, 1206), Vector2i(2266, 1488)]:
		root.size = wide
		for cards: Array in [[], [Badges.ALL[0].key, Badges.ALL[1].key]]:
			_game.prize.give(cards)
			_game._fit()
			await process_frame
			_large(_game.after, "%s with %d badges" % [wide, cards.size()])
			var far: float = _game.after.get_global_rect().position.x + _game.after.wide() * _game.after.scale.x
			_t.that(far < (_game.prize if cards else _game.slip).position.x, "%s: the signs end before the paper, with %d badges" % [wide, cards.size()])
	_game.prize.give([])
	root.size = here
	_game._fit()
	_game._go_home()
	while _game.homeward == null:
		await process_frame
	await _wait(3)
	_tap("ui_accept")
	for i in 2400:
		if _game.state == _game.MENU and not _game._busy:
			break
		await physics_frame
	_t.that(_game.state == _game.MENU, "the way home can be left as well")


func _words() -> void:
	await _game._go(0)
	await _wait(2)
	_touch(0, _on("drive"))
	_touch(0, _on("drive"), false)
	_t.that(_game.hud._parts("Now {drive} again") == [[false, "Now"], [true, "Gas"], [false, "again"]], "a tip names the pedal, %s" % [_game.hud._parts("Now {drive} again")])
	_key(KEY_F5)
	await _wait(2)
	_t.that(not _game.thumbs.visible and _game.hud._parts("{drive}") == [[true, "→"]], "a keyboard on a tablet is asked for its keys")
	_touch(0, _on_any())
	_touch(0, _on_any(), false)
	await _wait(2)
	_t.that(_game.thumbs.visible and _game.hud._parts("{drive}") == [[true, "Gas"]], "until the glass is touched again")


func _large(post: Post, where: String) -> void:
	for s: Sign in post.get_children():
		if not s.is_queued_for_deletion():
			_t.that(s.get_global_rect().size.y >= 70.0, "%s: %s is large enough for a thumb, %.0f" % [where, s.title, s.get_global_rect().size.y])


## Everything stays clear of the notch, the corners and the line at the bottom.
func _shapes() -> void:
	for shape: Array in [["iPhone", Vector2i(2622, 1206), Vector4(186, 0, 186, 60)], ["small iPhone", Vector2i(1334, 750), Vector4()], ["iPad", Vector2i(2752, 2064), Vector4(0, 48, 0, 40)], ["iPad mini", Vector2i(2266, 1488), Vector4(0, 48, 0, 40)]]:
		var px: Vector2 = shape[1]
		root.size = shape[1]
		Margins.pretend = Vector4(shape[2].x / px.x, shape[2].y / px.y, shape[2].z / px.x, shape[2].w / px.y)
		_game._fit()
		_game.best = _run_kept
		await _wait(2)
		var all := root.get_visible_rect()
		var safe := Margins.of(root)
		_t.near(safe.position.x, all.size.x * shape[2].x / px.x, 1.0, "%s keeps its left edge clear" % shape[0])
		var spots: Dictionary = _game.thumbs.spots
		_t.that(spots.has("ghost"), "%s: a best run brings the button for its ghost" % shape[0])
		var ghostly: bool = _game.ghostly
		_tap("ghost")
		_t.that(_game.ghostly != ghostly, "%s: which turns it on and off" % shape[0])
		for a: String in spots:
			_t.that(safe.encloses(spots[a]), "%s: %s is within reach, %s in %s" % [shape[0], a, spots[a], safe])
			for b: String in spots:
				_t.that(a == b or not (spots[a] as Rect2).intersects(spots[b]), "%s: %s and %s are apart" % [shape[0], a, b])
			_t.that(not _game.hud.strip().grow(8.0).intersects(spots[a]), "%s: %s leaves the road free" % [shape[0], a])
		_game.haul.eye.snap()
		for ahead: float in [0.0, 6.0]:
			var x: float = _game.haul.truck.global_position.x + ahead
			var road: Vector2 = _game.haul.eye.unproject_position(Vector3(x, _game.haul.eye.ground.height(x, 0.0), 0.0))
			_t.that(road.y < spots.brake.position.y, "%s: the road %.0f m ahead is above the pedals, %.0f and %.0f" % [shape[0], ahead, road.y, spots.brake.position.y])
		_game._pause()
		_large(_game.after, "%s, paused" % shape[0])
		_t.that(safe.encloses(_game.after.get_children().back().get_global_rect()), "%s: the signs of a pause are clear of the edges" % shape[0])
		for place: Callable in [_game._menu, _game._settings, _game._logbook, _game._pins, _game._about, _game._licenses]:
			place.call()
			await process_frame
			var right := 0.0
			for s: Sign in _game.post.get_children():
				if not s.is_queued_for_deletion():
					_t.that(safe.encloses(s.get_global_rect()), "%s: the sign %s is clear of the edges, %s in %s" % [shape[0], s.title, s.get_global_rect(), safe])
					right = maxf(right, s.get_global_rect().end.x)
			if _game.board.visible:
				var sheet: Rect2 = _game.board.get_global_rect()
				_t.that(sheet.position.x > right and sheet.end.x <= safe.end.x, "%s: the sheet hangs beside the signs of %s, %s" % [shape[0], _game.post.heading, sheet])
				_t.that(sheet.end.y <= safe.end.y or _game.board.drop() > 0.0, "%s: all of %s can be seen" % [shape[0], _game.post.heading])
		await _game._go(0)
		await _wait(2)
	Margins.pretend = Vector4()
	root.size = Vector2i(1600, 900)
	_game._menu()
	await _wait(2)
	var free: float = _game.post.position.x
	# A phone may tell only later where its notch is.
	Margins.pretend = Vector4(0.1, 0, 0.1, 0.05)
	await _wait(2)
	_t.that(_game.post.position.x > free and _game.post.position.x > 160.0, "a notch that is reported late still counts, %.0f and %.0f" % [free, _game.post.position.x])
	Margins.pretend = Vector4()
	await _game._go(0)


## Someone calls in the middle of a haul, and the app never comes back.
func _leaving() -> void:
	_game._line_up(true)
	await _wait(2)
	var driven: float = _game.book.sum("driven")
	_touch(0, _on("drive"))
	await _wait(60)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_t.that(_game.state == _game.PAUSED and paused and _held() == [], "leaving the app is a pause, %s" % [_held()])
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_t.that(_game.state == _game.PAUSED, "and stays one")
	_t.that(_game.book.sum("driven") == driven, "the run is not over yet")
	_touch(0, _on_any(), false)
	_game._pause()
	await _wait(30)
	_game._line_up(true)
	_t.that(_game.book.sum("driven") == driven + 1.0, "a run that went on is counted once, %.0f" % (_game.book.sum("driven") - driven))
	_touch(0, _on("drive"))
	await _wait(60)
	_touch(0, _on("drive"), false)
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	# What is on disk now is all there will be.
	var kept := FileAccess.get_file_as_string(FILE)
	await _close()
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(kept)
	file.close()
	_game = await _open(true)
	_t.that(_game.book.sum("driven") == driven + 2.0, "a run that the system ended is in the logbook, %.0f" % (_game.book.sum("driven") - driven))


func _reopened() -> void:
	_game = await _open(true)
	var driven: float = _game.book.sum("driven")
	await _close()
	_game = await _open(true)
	_t.that(_game.book.sum("driven") == driven, "but not every time the game starts")
	await _close()


## Without a touch screen nothing of this is there.
func _desktop() -> void:
	_game = await _open(false)
	_t.that(_game.thumbs == null and "Quit" in _titles(_game.post), "a desktop has its sign to quit")
	_t.that(_game.post.scale == Vector2.ONE and _game.post.position == Vector2(86, 74) and _game.hud.safe == root.get_visible_rect(), "and everything where it was")
	await _game._go(0)
	_game.haul.start()
	_game.state = _game.RUN
	await _wait(5)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_t.that(_game.state == _game.RUN, "it drives on behind other windows")
	await _close()


## What a phone feels of the road.
func _buzz() -> void:
	var felt := []
	var rumble := Rumble.new()
	rumble.buzz = func(ms: int, force: float) -> void: felt.append([ms, force])
	rumble.knock(0.8)
	_t.that(felt == [], "a desktop has nothing to shake")
	rumble.hand = true
	rumble.knock(0.3)
	rumble.knock(0.2)
	_t.that(felt.size() == 1, "a lighter knock does not interrupt a harder one, %s" % [felt])
	rumble.knock(1.0)
	_t.that(felt.size() == 2 and felt[1][1] > felt[0][1], "a harder one does, %s" % [felt])
	rumble.on = false
	rumble.knock(1.0)
	_t.that(felt.size() == 2, "and nothing shakes when it is turned off")
	rumble.free()
