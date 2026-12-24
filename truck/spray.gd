class_name Spray
extends Node3D
## The water that wheels throw out of a puddle.

## A wheel that hits a puddle, and how hard, from 0 to 1.
signal hit(force: float)

## What wheels raise from a wet road instead of dust.
const MIST := Color(0.70, 0.74, 0.78)
## The speed at which a puddle bursts with all its might.
const FULL := 9.0

var truck: Truck
var _pools: Pools
var _drops: Array[GPUParticles3D] = []
var _sheets: Array[GPUParticles3D] = []
var _in: Array[bool] = [false, false, false, false]

static var _splat: Texture2D


func begin(truck_: Truck, pools: Pools) -> void:
	truck = truck_
	_pools = pools
	for i in truck.wheels.size():
		var side := signf(truck.wheels[i].at.z)
		_drops.append(_throw(side, 700, 0.85, _drop()))
		_sheets.append(_throw(side, 110, 0.70, _sheet()))
		var m: ParticleProcessMaterial = _sheets[i].process_material
		m.angle_min = -180.0
		m.angle_max = 180.0
		m.particle_flag_align_y = false
		m.scale_min = 0.5
		m.scale_max = 1.25
		var size := Curve.new()
		size.add_point(Vector2(0.0, 0.30))
		size.add_point(Vector2(1.0, 1.0))
		var sizes := CurveTexture.new()
		sizes.curve = size
		m.scale_curve = sizes
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
		var fades := GradientTexture1D.new()
		fades.gradient = fade
		m.color_ramp = fades


func _throw(side: float, amount: int, life: float, mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.fixed_fps = 0
	p.interpolate = false
	p.visibility_aabb = AABB(Vector3(-7, -3, -5), Vector3(14, 8, 10))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.22, 0.03, 0.12)
	m.direction = Vector3(-0.10, 1.0, side * 0.85)
	m.spread = 30.0
	m.gravity = Vector3.DOWN * 9.8
	m.scale_min = 0.35
	m.scale_max = 2.0
	m.particle_flag_align_y = true
	p.process_material = m
	p.draw_pass_1 = mesh
	p.emitting = false
	p.one_shot = true
	# All of it leaves while the wheel is in the water, about a third of a second.
	p.explosiveness = 0.62
	add_child(p)
	return p


static func _drop() -> Mesh:
	var drop := SphereMesh.new()
	drop.radius = 0.0055
	drop.height = 0.052
	drop.radial_segments = 5
	drop.rings = 2
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.80, 0.84, 0.86, 0.62)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = 0.12
	drop.material = skin
	return drop


static func _sheet() -> Mesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.80
	var skin := StandardMaterial3D.new()
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	skin.billboard_keep_scale = true
	skin.vertex_color_use_as_albedo = true
	skin.albedo_color = Color(0.86, 0.89, 0.90)
	skin.albedo_texture = _splatter()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	skin.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	skin.roughness = 1.0
	skin.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	quad.material = skin
	return quad


## A torn veil of water with drops around it.
static func _splatter() -> Texture2D:
	if _splat == null:
		var luck := RandomNumberGenerator.new()
		luck.seed = 4
		var noise := FastNoiseLite.new()
		noise.frequency = 0.045
		noise.fractal_octaves = 4
		var image := Image.create(128, 128, true, Image.FORMAT_RGBA8)
		image.fill(Color(1, 1, 1, 0))
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
				# Threads and holes, since water tears apart as it flies.
				var thread := 1.0 - absf(noise.get_noise_2d(x, y)) * 5.5
				image.set_pixel(x, y, Color(1, 1, 1, clampf(thread, 0.0, 1.0) * smoothstep(0.85, 0.15, d) * 0.65))
		for i in 260:
			var way := luck.randf() * TAU
			var far := sqrt(luck.randf()) * 60.0
			var middle := Vector2(63.5, 63.5) + Vector2(cos(way), sin(way)) * far
			var r := luck.randf_range(0.7, 2.4)
			for y in range(int(middle.y - r), int(middle.y + r) + 2):
				for x in range(int(middle.x - r), int(middle.x + r) + 2):
					if x < 0 or y < 0 or x > 127 or y > 127:
						continue
					var a := smoothstep(r, r * 0.4, middle.distance_to(Vector2(x, y)))
					image.set_pixel(x, y, Color(1, 1, 1, maxf(image.get_pixel(x, y).a, a)))
		image.generate_mipmaps()
		_splat = ImageTexture.create_from_image(image)
	return _splat


func _physics_process(_dt: float) -> void:
	if truck == null:
		return
	var might := clampf(absf(truck.speed) / FULL, 0.0, 1.0)
	for i in truck.wheels.size():
		var w := truck.wheels[i]
		var deep := _pools.depth(w.point.x) if w.touch else 0.0
		var splash := deep > 0.2 and not _in[i] and might > 0.12
		if splash and i % 2 == 1:
			hit.emit(might)
		if splash:
			_in[i] = true
		elif deep == 0.0 and w.touch:
			_in[i] = false
		for p: GPUParticles3D in [_drops[i], _sheets[i]]:
			p.global_position = w.point + Vector3(0.10, 0.04, 0.0)
			if splash:
				p.amount_ratio = 0.25 + 0.75 * might
				var m: ParticleProcessMaterial = p.process_material
				m.initial_velocity_min = 0.6 + 1.4 * might
				m.initial_velocity_max = 1.4 + 5.0 * might
				p.restart()
