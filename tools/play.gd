extends SceneTree
## Plays the real game by itself and saves pictures: godot -s tools/play.gd -- <folder> <width>x<height> <step> ...
## Steps: shot:<name>, wait:<seconds>, tap:<action>, jump:<x>, spill:<count>, hold:<action>:<strength>, view:<side|chase|show>, go:<haul>,
## fly:<metres per second>:<x> drives by itself up to there, air:<seconds> goes on until the truck has been in the air for so long

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var size := args[1].split("x")
	var stage := SubViewport.new()
	stage.size = Vector2i(int(size[0]), int(size[1]))
	stage.size_2d_override = Vector2i(int(900.0 * stage.size.x / stage.size.y), 900)
	stage.size_2d_override_stretch = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.handle_input_locally = true
	root.add_child(stage)
	var game: Node = load("res://haul/main.tscn").instantiate()
	stage.add_child(game)
	while game._busy or game.haul == null:
		await process_frame
	var loud := -200.0
	var pace := 13.0
	for i in range(2, args.size()):
		var step := args[i].split(":")
		match step[0]:
			"wait":
				var until := Time.get_ticks_msec() + int(float(step[1]) * 1000.0)
				while Time.get_ticks_msec() < until:
					await process_frame
					loud = maxf(loud, AudioServer.get_bus_peak_volume_left_db(0, 0))
			"hold":
				if float(step[2]) > 0.0:
					Input.action_press(step[1], float(step[2]))
				else:
					Input.action_release(step[1])
			"tap":
				var e := InputEventAction.new()
				e.action = step[1]
				e.pressed = true
				stage.push_input(e)
			"jump":
				# Moves the truck and what it carries along the road.
				var haul: Haul = game.haul
				var x := float(step[1])
				var by := Vector3(x - haul.truck.global_position.x, haul.world.road.height(x) - haul.world.road.height(haul.truck.global_position.x) + 0.25, 0.0)
				for body: Node3D in [haul.truck] + haul.cargo.items:
					body.global_position += by
				haul.eye.snap()
			"fly", "air":
				if step[0] == "fly":
					pace = float(step[1])
				var past := Time.get_ticks_msec() + 60000
				while Time.get_ticks_msec() < past and (game.haul.truck.global_position.x < float(step[2]) if step[0] == "fly" else game.haul.truck.airborne < float(step[1])):
					_drive(game.haul, pace)
					await process_frame
			"spill":
				for k in int(step[1]):
					game.haul.cargo.items[k].global_position += Vector3(-1.5 - k * 0.7, 1.5, 3.2)
			"go":
				await game._go(int(step[1]))
			"shot":
				var t := Time.get_ticks_usec()
				for k in 20:
					await process_frame
				var ms := (Time.get_ticks_usec() - t) / 20000.0
				await RenderingServer.frame_post_draw
				stage.get_texture().get_image().save_png("%s/%s.png" % [args[0], step[1]])
				print("%s %.1f ms  x %.0f  %.0f km/h  aboard %d  sound peak %.1f dB" % [step[1], ms, game.haul.truck.global_position.x, game.haul.truck.speed * 3.6, game.haul.cargo.manifest.aboard(), loud])
				loud = -200.0
	quit()


func _drive(haul: Haul, pace: float) -> void:
	var pedal := clampf((pace - haul.truck.speed) * 0.6, -0.6, 1.0)
	var lean := Pilot.lean(haul.world.road, haul.truck)
	for want: Array in [["drive", pedal], ["brake", -pedal], ["lean_back", lean], ["lean_front", -lean]]:
		if want[1] > 0.0:
			Input.action_press(want[0], want[1])
		else:
			Input.action_release(want[0])
