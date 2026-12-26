extends SceneTree
## Takes the picture for the app icon, the truck in the air above the pasture: godot -s tools/icon.gd -- docs/icon.png

const SIZE := 1024
const AT := 120.0
const TILT := 0.20
## Where the cheeses that got away are, seen from the truck, and how they lie.
const LOOSE := [[Vector3(-0.85, 2.75, 2.6), Vector3(0.95, 0.3, 0.45)], [Vector3(0.0, 3.95, 0.4), Vector3(1.2, 0.0, -0.5)], [Vector3(-1.75, 1.95, 2.2), Vector3(0.5, 0.6, 1.0)]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i.ONE * SIZE
	stage.use_taa = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var haul := Haul.new()
	stage.add_child(haul)
	haul.build(0, 2)
	await process_frame
	haul.process_mode = Node.PROCESS_MODE_DISABLED
	var turn := Transform3D(Basis(Vector3.BACK, TILT), Vector3(AT, haul.world.road.height(AT) + 2.3, 0.0))
	var was := haul.truck.global_transform
	for body in haul.cargo.items:
		body.global_transform = turn * was.affine_inverse() * body.global_transform
	haul.truck.global_transform = turn
	var cheeses := haul.cargo.items.filter(func(b: RigidBody3D) -> bool: return b.get_meta("kind") == "cheese")
	for i in LOOSE.size():
		var cheese: RigidBody3D = cheeses[-1 - i]
		cheese.global_transform = turn * Transform3D(Basis.from_euler(LOOSE[i][1]), LOOSE[i][0])
	for body: Node3D in [haul.truck] + haul.cargo.items:
		body.reset_physics_interpolation()
	haul.world.follow(haul.truck)
	haul.eye.fov = 25.5
	haul.eye.look_at_from_position(turn.origin + Vector3(8.6, -0.9, 10.4), turn.origin + Vector3(-0.25, 1.75, 0.0))
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := stage.get_texture().get_image()
	# The App Store takes no icon with an alpha channel.
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OS.get_cmdline_user_args()[0])
	quit()
