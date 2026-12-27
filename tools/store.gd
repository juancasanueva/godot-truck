extends SceneTree
## Films the real game while it drives by itself, for the App Store:
## godot --rendering-method mobile --fixed-fps 30 --resolution 64x64 --write-movie <sound>.avi -s tools/store.gd -- --touch <folder> <width>x<height> <take>.json
## A take is the haul and what to do on it, see `take`. Every frame between `from` and `to` is saved, and the first one
## tells in <folder>/take.txt where the sound of it begins. It never touches real saves if HOME points elsewhere.

## haul: its number. pace: how fast to go, in m/s, or a list of [x, pace]. view: side or chase. from, to: where the camera runs, in metres.
## start: where to put the truck. every: save only every so many frames. acts: a list of [x, what, value], where what is
## horn, camera, gas (goes flat out until x = value), or spill (throws that many pieces off).
## calls: methods of the game to call one after another instead of driving; each gives one picture. Also ["wait", frames],
## ["film", frames], which saves them all, and ["go", haul].
## tail: seconds to go on after `to`. plain: without the display and the buttons.
var take := {"haul": 0, "pace": 12.5, "view": "side", "from": 0.0, "to": 1e9, "start": 0.0, "every": 1, "acts": [], "calls": [], "tail": 0.0, "plain": false, "until": 200.0}

var stage := SubViewport.new()
var game: Node
var home := ""
var count := 0
var _frame := 0
var _flat := -INF
## Since when each pedal is lit, so that they do not flicker.
var _lit := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	home = args[0]
	var size: PackedStringArray = args[1].split("x")
	take.merge(JSON.parse_string(FileAccess.get_file_as_string(args[2])), true)
	stage.size = Vector2i(int(size[0]), int(size[1]))
	var shape := float(stage.size.x) / stage.size.y
	stage.size_2d_override = Vector2i(roundi(900.0 * shape), 900) if shape > 16.0 / 9.0 else Vector2i(1600, roundi(1600.0 / shape))
	Margins.pretend = Vector4(0.071, 0.0, 0.071, 0.05) if shape > 2.0 else Vector4(0.0, 0.023, 0.0, 0.02)
	stage.size_2d_override_stretch = true
	stage.audio_listener_enable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.handle_input_locally = true
	root.add_child(stage)
	game = load("res://haul/main.tscn").instantiate()
	stage.add_child(game)
	while not game.post.visible:
		await process_frame
	if take.calls:
		await _pages()
	else:
		await _ride()
	quit()


## Pages of the menu, one picture each.
func _pages() -> void:
	for call_: Array in take.calls:
		if call_[0] == "wait":
			for i in int(call_[1]):
				await _step(false)
			continue
		if call_[0] == "film":
			for i in int(call_[1]):
				await _step(true)
			continue
		if call_[0] == "go":
			await game._go(int(call_[1]))
			continue
		await game.callv(call_[0], call_.slice(1))
		for i in 45:
			await _step(false)
		await _step(true)


func _ride() -> void:
	await game._go(int(take.haul))
	var haul: Haul = game.haul
	haul.eye.mode = Eye.CHASE if take.view == "chase" else Eye.SIDE
	game.view = haul.eye.mode
	if take.start > 0.0:
		var by := Vector3(take.start - haul.truck.global_position.x, haul.world.road.height(take.start) - haul.world.road.height(haul.truck.global_position.x) + 0.1, 0.0)
		for body: Node3D in [haul.truck] + haul.cargo.items:
			body.global_position += by
			body.reset_physics_interpolation()
	haul.eye.snap()
	if take.plain:
		game.hud.modulate.a = 0.0
		game.thumbs.modulate.a = 0.0
	var left := -1.0
	var gone := 0.0
	while left != 0.0 and gone < take.until:
		# Windows lose the focus, which pauses the game as on a phone.
		if game.state == game.PAUSED:
			game._pause()
		var x := haul.truck.global_position.x
		if game.state in [game.READY, game.RUN]:
			_drive(haul, x)
			_act(haul, x)
		if left < 0.0 and (x >= take.to or game.state not in [game.READY, game.RUN]):
			left = take.tail
			if left == 0.0:
				break
		elif left > 0.0:
			left = maxf(left - root.get_process_delta_time() / Engine.time_scale, 0.0)
		gone += root.get_process_delta_time()
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if x >= take.from - 25.0 else SubViewport.UPDATE_DISABLED
		await _step(x >= take.from)


func _pace(x: float) -> float:
	if take.pace is not Array:
		return take.pace
	var now: float = take.pace[0][1]
	for step: Array in take.pace:
		if x >= step[0]:
			now = step[1]
	return now


func _drive(haul: Haul, x: float) -> void:
	var pedal := clampf((_pace(x) - haul.truck.speed) * 0.6, -0.6, 1.0)
	if x < _flat:
		pedal = 1.0
	var lean := Pilot.lean(haul.world.road, haul.truck)
	for want: Array in [["drive", pedal], ["brake", -pedal], ["lean_back", lean], ["lean_front", -lean]]:
		if want[1] > 0.0:
			Input.action_press(want[0], want[1])
		else:
			Input.action_release(want[0])
		if game.thumbs == null:
			continue
		# The buttons light up as under a thumb, which stays on one of two and does not flicker.
		var other: String = {"drive": "brake", "brake": "drive", "lean_back": "lean_front", "lean_front": "lean_back"}[want[0]]
		var down: bool = want[1] > (0.12 if want[0] in ["drive", "brake"] else 0.25)
		if down != game.thumbs._down.get(want[0], false) and (_frame - _lit.get(want[0], -99) > 7 or not down) and not (down and game.thumbs._down.get(other, false)):
			game.thumbs._down[want[0]] = down
			_lit[want[0]] = _frame


func _act(haul: Haul, x: float) -> void:
	for act: Array in take.acts.duplicate():
		if x < act[0]:
			continue
		take.acts.erase(act)
		match act[1]:
			"horn":
				haul.honk()
			"camera":
				haul.eye.mode = Eye.SIDE if haul.eye.mode == Eye.CHASE else Eye.CHASE
				game.view = haul.eye.mode
			"gas":
				_flat = act[2]
			"spill":
				for i in int(act[2]):
					haul.cargo.items[-1 - i].linear_velocity += Vector3(-1.5 - i * 0.4, 4.5 + i * 0.5, 1.2 - i * 0.7)


func _step(save: bool) -> void:
	await process_frame
	_frame += 1
	if not save:
		return
	count += 1
	if not take.calls and (count - 1) % int(take.every):
		return
	await RenderingServer.frame_post_draw
	if count == 1:
		var f := FileAccess.open(home.path_join("take.txt"), FileAccess.WRITE)
		f.store_string(str(Engine.get_frames_drawn()))
	var number := count - 1 if take.calls else (count - 1) / int(take.every)
	var picture := stage.get_texture().get_image()
	if take.every == 1:
		picture.save_jpg(home.path_join("%05d.jpg" % number), 0.97)
	else:
		picture.convert(Image.FORMAT_RGB8)
		picture.save_png(home.path_join("%05d.png" % number))
	var truck := game.haul.truck as Truck
	print("%05d x %.1f  %.0f km/h  air %.2f  aboard %d  state %d" % [number, truck.global_position.x, truck.speed * 3.6, truck.airborne, game.haul.cargo.manifest.aboard(), game.state])
