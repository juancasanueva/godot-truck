class_name Dust
extends Node3D
## Dust and stones off the wheels, and smoke from the stack.

const STACK := Vector3(0.80, 2.62, 0.83)

var truck: Truck
var _clouds: Array[GPUParticles3D] = []
var _stones: GPUParticles3D
var _smoke: GPUParticles3D
var _clods: Array[GPUParticles3D] = []

static var _puff: Texture2D


func raise(truck_: Truck, tint: Color, wet: float) -> void:
	truck = truck_
	for i in 2:
		_clouds.append(_cloud(tint, 0.30 * (1.0 - wet * 0.75), 1.1, 60))
	_stones = _pebbles(tint)
	for i in 2:
		_clods.append(_mud())
	_smoke = _cloud(Color(0.13, 0.13, 0.14), 0.30, 0.42, 36)
	_smoke.lifetime = 1.3
	var m: ParticleProcessMaterial = _smoke.process_material
	m.initial_velocity_min = 1.2
	m.initial_velocity_max = 2.0
	m.direction = Vector3.UP
	m.spread = 9.0
	m.emission_sphere_radius = 0.02
	m.gravity = Vector3(0.0, 0.5, 0.0)


static func _soft() -> Texture2D:
	if _puff == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.035
		noise.fractal_octaves = 4
		var image := Image.create(128, 128, true, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
				var a := smoothstep(1.0, 0.1, d + noise.get_noise_2d(x, y) * 0.55)
				image.set_pixel(x, y, Color(1, 1, 1, a * smoothstep(1.0, 0.75, d)))
		image.generate_mipmaps()
		_puff = ImageTexture.create_from_image(image)
	return _puff


## A stream of soft puffs, for the caller to place and aim.
static func puffs(tint: Color, strength: float, grow: float, amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 1.7
	p.local_coords = false
	p.interp_to_end = 0.0
	p.fixed_fps = 0
	p.interpolate = false
	p.visibility_aabb = AABB(Vector3(-14, -4, -6), Vector3(28, 12, 12))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.22
	m.direction = Vector3(-0.8, 0.65, 0.0)
	m.spread = 38.0
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 2.0
	m.gravity = Vector3(0.35, 0.10, 0.0)
	m.damping_min = 0.8
	m.damping_max = 1.6
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -25.0
	m.angular_velocity_max = 25.0
	m.scale_min = 0.7 * grow
	m.scale_max = 1.5 * grow
	var size := Curve.new()
	size.add_point(Vector2(0.0, 0.22))
	size.add_point(Vector2(0.35, 0.68))
	size.add_point(Vector2(1.0, 1.0))
	var sizes := CurveTexture.new()
	sizes.curve = size
	m.scale_curve = sizes
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.10, 0.45, 1.0])
	fade.colors = PackedColorArray([Color(tint, 0.0), Color(tint, strength), Color(tint, strength * 0.5), Color(tint, 0.0)])
	var fades := GradientTexture1D.new()
	fades.gradient = fade
	m.color_ramp = fades
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var skin := StandardMaterial3D.new()
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	skin.billboard_keep_scale = true
	skin.vertex_color_use_as_albedo = true
	skin.albedo_texture = _soft()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	skin.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	skin.roughness = 1.0
	skin.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	skin.proximity_fade_enabled = true
	skin.proximity_fade_distance = 0.5
	quad.material = skin
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount_ratio = 0.0
	return p


func _cloud(tint: Color, strength: float, grow: float, amount: int) -> GPUParticles3D:
	var p := puffs(tint, strength, grow, amount)
	add_child(p)
	return p


func _pebbles(tint: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.9
	p.local_coords = false
	p.fixed_fps = 0
	p.interpolate = false
	p.visibility_aabb = AABB(Vector3(-10, -4, -4), Vector3(20, 10, 8))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.10
	m.direction = Vector3(-1.0, 0.75, 0.0)
	m.spread = 22.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 5.5
	m.gravity = Vector3(0.0, -9.8, 0.0)
	m.angular_velocity_min = -400.0
	m.angular_velocity_max = 400.0
	m.scale_min = 0.5
	m.scale_max = 1.4
	p.process_material = m
	var stone := SphereMesh.new()
	stone.radius = 0.022
	stone.height = 0.030
	stone.radial_segments = 5
	stone.rings = 2
	var skin := StandardMaterial3D.new()
	skin.albedo_color = tint * Color(0.42, 0.38, 0.34)
	stone.material = skin
	p.draw_pass_1 = stone
	p.amount_ratio = 0.0
	add_child(p)
	return p


## Clods and drops that the wheels throw up out of mud.
func _mud() -> GPUParticles3D:
	var p := _pebbles(Color(0.30, 0.21, 0.14))
	p.amount = 90
	p.lifetime = 1.1
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(-1.0, 0.95, 0.0)
	m.spread = 28.0
	m.initial_velocity_min = 1.6
	m.initial_velocity_max = 6.0
	m.scale_min = 0.4
	m.scale_max = 2.0
	((p.draw_pass_1 as SphereMesh).material as StandardMaterial3D).roughness = 0.35
	return p


func _physics_process(_dt: float) -> void:
	if truck == null:
		return
	for i in 2:
		var w := truck.wheels[i * 2 + 1]
		var churn := 0.0
		if w.touch:
			churn = clampf(absf(w.slip) * 0.20 + maxf(absf(truck.speed) - 1.5, 0.0) * 0.075, 0.0, 1.0)
			_clouds[i].global_position = Vector3(w.point.x - 0.15, w.point.y + 0.12, truck.global_position.z)
		var mire := truck.road.mire(w.point.x) if truck.road and w.touch else 0.0
		_clods[i].global_position = w.point + Vector3(-0.2, 0.10, 0.0)
		_clods[i].amount_ratio = mire * clampf(absf(truck.speed) * 0.13 + absf(w.slip) * 0.30, 0.0, 1.0)
		_clods[i].emitting = _clods[i].amount_ratio > 0.04
		churn *= 1.0 - mire
		_clouds[i].amount_ratio = churn
		_clouds[i].emitting = churn > 0.02
	var rear := truck.wheels[3]
	var spin: float = clampf(absf(rear.slip) * 0.35, 0.0, 1.0) if rear.touch else 0.0
	_stones.amount_ratio = spin
	_stones.emitting = spin > 0.12
	_stones.global_position = rear.point + Vector3(-0.1, 0.05, 0.0)
	_smoke.global_position = truck.global_transform * STACK
	_smoke.amount_ratio = 0.10 + 0.9 * clampf(absf(truck.pedal), 0.0, 1.0) * clampf(1.4 - truck.drive.rpm / 2600.0, 0.15, 1.0)
	_smoke.emitting = true
