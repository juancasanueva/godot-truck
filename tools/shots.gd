extends SceneTree
## Saves pictures of a haul: godot -s tools/shots.gd -- <folder> <haul> <quality> <x:mode> ...
## A mode is side, chase, or cam followed by eight numbers: from, to (both relative to the truck), fov, wait.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	# Its own viewport, since a tiling desktop decides the size of the window.
	var stage := SubViewport.new()
	stage.size = Vector2i(1600, 900)
	stage.use_taa = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var began := Time.get_ticks_msec()
	var haul := Haul.new()
	stage.add_child(haul)
	haul.build(int(args[1]), int(args[2]))
	print("built in %d ms" % (Time.get_ticks_msec() - began))
	for i in range(3, args.size()):
		var part := args[i].split(":")
		var x := float(part[0])
		haul.reset()
		var lift := haul.world.road.height(x) - haul.truck.global_position.y + 0.06
		var move := Vector3(x - haul.truck.global_position.x, lift, 0.0)
		var tilt := atan(haul.world.road.slope(x))
		haul.truck.global_transform = Transform3D(Basis(Vector3.BACK, tilt), haul.truck.global_position + move)
		for body in haul.cargo.items:
			body.global_transform = Transform3D(Basis(Vector3.BACK, tilt), Vector3.ZERO) * body.global_transform
			body.global_position = haul.truck.global_transform * (body.global_position * Transform3D(Basis(Vector3.BACK, tilt), Vector3.ZERO) - Vector3(Haul.START_X, haul.truck.global_position.y - move.y, 0.0))
		haul.eye.mode = Eye.CHASE if part[1] == "chase" else Eye.SIDE
		haul.eye.snap()
		if part[1] == "cam":
			var n := part[2].split_floats(",")
			haul.eye.set_process(false)
			haul.eye.fov = n[6]
			var at := haul.truck.global_position
			haul.eye.look_at_from_position(at + Vector3(n[0], n[1], n[2]), at + Vector3(n[3], n[4], n[5]))
		for k in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var file := "%s/h%s_%s_%s%d.png" % [args[0], args[1], part[0], part[1], i]
		stage.get_texture().get_image().save_png(file)
		var t := Time.get_ticks_usec()
		for k in 30:
			await process_frame
		print("%s  %.1f ms  draws %d  tris %.2fM  vram %d MB" % [file.get_file(), (Time.get_ticks_usec() - t) / 30000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	quit()
