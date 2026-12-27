extends SceneTree
## Takes the picture for the app icon, the truck jumping at you with cheese coming off: godot -s tools/icon.gd -- docs/icon.png
## Few and large things before a plain backdrop, since it is mostly seen as small as a thumbnail.

const SIZE := 1024
## Drawn this many times larger and then shrunk, for clean edges.
const FINER := 2
const TILT := 0.10
const ROLL := -0.16
## Where the cheeses are, how they lie, and how much larger than life they are. The first one is cut.
const CHEESES := [[Vector3(0.6, 3.62, 1.02), Vector3(0.35, 0.0, -0.95), 2.4], [Vector3(-0.5, 3.8, -1.25), Vector3(1.0, -0.4, -0.6), 2.2]]
## Which way the missing piece of the cut cheese points, and half its angle.
const CUT := 0.35
const WIDE := 0.62
## The holes on either side of the cut: how far out, how high, how large.
const HOLES := [[0.10, 0.03, 0.026], [0.19, -0.025, 0.034], [0.245, 0.04, 0.020], [0.12, -0.045, 0.016], [0.265, -0.035, 0.014]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var page := _view()
	root.add_child(page)
	var back := ColorRect.new()
	back.size = Vector2(page.size)
	back.material = Materials.shader("res://tools/icon.gdshader", {})
	page.add_child(back)
	var stage := _view()
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_8X
	page.add_child(stage)
	var front := TextureRect.new()
	front.texture = stage.get_texture()
	front.material = CanvasItemMaterial.new()
	front.material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	page.add_child(front)
	_light(stage)
	_truck(stage)
	_cheeses(stage)
	var eye := Camera3D.new()
	eye.fov = 53.5
	stage.add_child(eye)
	eye.look_at_from_position(Vector3(5.6, 0.75, 0.5), Vector3(1.0, 1.78, -0.06))
	eye.rotate_object_local(Vector3.BACK, ROLL)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := page.get_texture().get_image()
	# The App Store takes no icon with an alpha channel.
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	picture.save_png(OS.get_cmdline_user_args()[0])
	quit()


func _view() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i.ONE * SIZE * FINER
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return view


func _light(stage: Node) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# Not Color.TRANSPARENT: that is white, and would be added to the backdrop. env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.sky = Sky.new()
	env.sky.sky_material = PanoramaSkyMaterial.new()
	env.sky.sky_material.panorama = load("res://scenery/sky/pasture.webp")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.0
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.05
	var holder := WorldEnvironment.new()
	holder.environment = env
	stage.add_child(holder)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	for lamp: Array in [[Vector3(5.0, 6.0, 3.0), Color("fff4e0"), 2.8], [Vector3(-4.0, 3.0, -5.0), Color("ffe0b0"), 1.5]]:
		var light := DirectionalLight3D.new()
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		light.shadow_enabled = lamp[0].x > 0.0
		light.shadow_blur = 1.5
		light.directional_shadow_max_distance = 30.0
		stage.add_child(light)
		light.look_at_from_position(lamp[0], Vector3.ZERO)


func _truck(stage: Node) -> void:
	var truck := Truck.new()
	truck.freeze = true
	truck.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(truck)
	# In the air the wheels hang.
	for wheel in truck.wheels:
		wheel.drop = -Truck.TRAVEL_DOWN * 0.8
	var view := TruckView.new()
	truck.add_child(view)
	view.dress(truck, {"lamps": true, "dark": false, "veiled": false})
	truck.transform.basis = Basis(Vector3.BACK, TILT)


func _cheeses(stage: Node) -> void:
	var skin: ORMMaterial3D = Materials.skin("res://cargo/skin/Cheese").duplicate()
	skin.albedo_color = Color("ffd890")
	for i in CHEESES.size():
		var wheel := CSGMesh3D.new()
		wheel.mesh = Materials.meshes("res://cargo/cargo.glb")["Cheese"]
		wheel.material = skin
		var cheese := CSGCombiner3D.new()
		cheese.add_child(wheel)
		if i == 0:
			_cut(cheese)
		stage.add_child(cheese)
		cheese.transform = Transform3D(Basis.from_euler(CHEESES[i][1]).scaled(Vector3.ONE * CHEESES[i][2]), CHEESES[i][0])


## Takes a piece out, so that anyone can see it is cheese.
func _cut(cheese: Node3D) -> void:
	var piece := CSGPolygon3D.new()
	piece.polygon = PackedVector2Array([Vector2.ZERO, Vector2.from_angle(CUT - WIDE) * 0.6, Vector2.from_angle(CUT + WIDE) * 0.6])
	piece.depth = 0.5
	piece.rotation.x = PI * 0.5
	piece.position.y = -0.25
	piece.material = _paste(Color("ffc93c"), Color("ffb52e"))
	piece.operation = CSGShape3D.OPERATION_SUBTRACTION
	cheese.add_child(piece)
	var dark := _paste(Color("e89a1c"), Color("d97a10"))
	for side: float in [-WIDE, WIDE]:
		for at: Array in HOLES:
			var hole := CSGSphere3D.new()
			hole.radius = at[2]
			hole.radial_segments = 32
			hole.rings = 16
			hole.material = dark
			hole.operation = CSGShape3D.OPERATION_SUBTRACTION
			var out: Vector2 = Vector2.from_angle(CUT + side) * at[0]
			hole.position = Vector3(out.x, at[1], out.y)
			cheese.add_child(hole)


## It shines a little by itself, because the cut lies in the shade.
func _paste(tint: Color, glow: Color) -> StandardMaterial3D:
	var paste := StandardMaterial3D.new()
	paste.albedo_color = tint
	paste.roughness = 0.6
	paste.emission_enabled = true
	paste.emission = glow
	paste.emission_energy_multiplier = 0.45
	return paste
