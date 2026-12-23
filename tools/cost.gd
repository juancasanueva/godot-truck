extends SceneTree
## Measures what each part of the picture costs on the graphics card: godot -s tools/cost.gd -- <haul> <quality> <width>x<height> <x>

var stage: SubViewport


func _initialize() -> void:
	_run.call_deferred()


func _gpu(frames := 24) -> float:
	for k in 8:
		await process_frame
	var all: Array[float] = []
	for k in frames:
		await process_frame
		all.append(RenderingServer.viewport_get_measured_render_time_gpu(stage.get_viewport_rid()))
	all.sort()
	return all[all.size() / 2]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var size := a[2].split("x")
	stage = SubViewport.new()
	stage.size = Vector2i(int(size[0]), int(size[1]))
	stage.use_taa = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	RenderingServer.viewport_set_measure_render_time(stage.get_viewport_rid(), true)
	var haul := Haul.new()
	stage.add_child(haul)
	haul.build(int(a[0]), int(a[1]))
	haul.set_physics_process(false)
	haul.truck.freeze = true
	haul.truck.global_position += Vector3(float(a[3]) - 6.0, haul.world.road.height(float(a[3])) - haul.truck.global_position.y, 0.0)
	haul.eye.snap()
	var env := haul.world.env
	var kinds := {}
	for n in haul.world.planting.get_children():
		var m := (n as MultiMeshInstance3D).multimesh.mesh
		var key := "grass" if n.material_override == haul.world.planting.grass else ("far trees" if n.material_override == haul.world.planting.far_material else ("near trees" if m.resource_path.contains("trees") or m.get_surface_count() > 1 else "rocks, plants"))
		if not kinds.has(key):
			kinds[key] = []
		kinds[key].append(n)
	var base := await _gpu(40)
	print("whole picture %.1f ms at %s" % [base, a[2]])
	var switches := {
		"screen-space shade": func(on: bool) -> void: env.ssao_enabled = on,
		"bounce light": func(on: bool) -> void: env.ssil_enabled = on and int(a[1]) > 1,
		"mist": func(on: bool) -> void: env.volumetric_fog_enabled = on and int(a[1]) > 0,
		"glow": func(on: bool) -> void: env.glow_enabled = on,
		"shadows": func(on: bool) -> void: haul.world.sun.shadow_enabled = on,
		"taa": func(on: bool) -> void: stage.use_taa = on,
	}
	for k: String in kinds:
		switches[k] = func(on: bool) -> void:
			for n: Node3D in kinds[k]:
				n.visible = on
	for name: String in switches:
		switches[name].call(false)
		var ms := await _gpu()
		switches[name].call(true)
		print("  %-20s %5.1f ms" % [name, base - ms])
	for mode: Array in [["fsr2", 2, 0.58], ["fsr1 + taa", 1, 0.58]]:
		stage.use_taa = false
		stage.scaling_3d_mode = mode[1]
		stage.scaling_3d_scale = mode[2]
		stage.use_taa = mode[1] != 2
		stage.size = Vector2i(2560, 1440)
		print("  1440p from %d%% with %s: %.1f ms" % [mode[2] * 100, mode[0], await _gpu(30)])
	stage.size = Vector2i(int(size[0]), int(size[1]))
	stage.use_taa = false
	stage.scaling_3d_scale = 1.0
	stage.scaling_3d_mode = 0
	stage.use_taa = true
	print("again %.1f ms" % await _gpu())
	quit()
