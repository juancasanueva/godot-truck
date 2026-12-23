class_name World
extends Node3D
## Everything around the road: light, sky, land, mountains and plants.

var road: RouteProfile
var ground: RouteGround
var look: Dictionary
var sun: DirectionalLight3D
var env: Environment
var planting: Planting


func build(haul: Dictionary, quality: int) -> void:
	look = Looks.ALL[haul.look].duplicate()
	look.look_name = haul.look
	road = RouteProfile.new(haul.sections, haul.seed, haul.rough)
	ground = RouteGround.new(road, haul.seed, haul.look)
	_light(quality)
	var massif := Massif.new(road)
	add_child(massif)
	massif.build(look)
	var land := RouteTerrain.new()
	add_child(land)
	land.build(ground, _soil())
	Planting._make_card()
	planting = Planting.new()
	add_child(planting)
	planting.far_material = Materials.shader("res://scenery/trees/far.gdshader", {
		"color": load("res://scenery/trees/far_color.webp"), "bump": load("res://scenery/trees/far_normal.webp"), "tint": look.tree_tint})
	_dress_trees()
	planting.build(ground, massif, look, [0.45, 0.75, 1.0][quality])
	Bridge.span_all(self, road, timber)
	_poles()
	_gantry()


func _light(quality: int) -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = look.sun
	sun.light_energy = look.sun_energy
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality > 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = [50.0, 72.0, 110.0][quality]
	sun.directional_shadow_split_1 = 0.16 if quality > 1 else 0.36
	sun.directional_shadow_split_2 = 0.30
	sun.directional_shadow_split_3 = 0.55
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_blur = 1.1
	sun.shadow_normal_bias = 1.4
	sun.shadow_bias = 0.04
	sun.light_volumetric_fog_energy = 1.4
	add_child(sun)
	var to_sun := Looks.sun_direction(look)
	sun.look_at_from_position(Vector3.ZERO, -to_sun)

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky.sky_material = Materials.shader("res://scenery/sky/sky.gdshader", {
		"picture": load(look.sky), "sun_at": look.sun_at, "energy": look.sky_energy, "haze": look.haze, "haze_energy": look.haze_energy, "haze_height": look.haze_height, "land": look.land})
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = look.ambient
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = look.exposure
	env.ssao_enabled = quality > 0
	env.ssao_radius = 1.1
	env.ssao_intensity = 2.2
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.12
	env.ssil_enabled = quality > 1
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = look.haze
	env.fog_light_energy = look.haze_energy
	env.fog_density = look.fog
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = look.scatter
	env.fog_aerial_perspective = 0.35
	if quality > 0:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = look.mist
		env.volumetric_fog_albedo = Color(0.92, 0.95, 1.0)
		env.volumetric_fog_length = 90.0
		env.volumetric_fog_detail_spread = 1.6
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_ambient_inject = 0.35
		env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.10
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


func _soil() -> ShaderMaterial:
	var at := "res://scenery/ground/%s_%s.webp"
	var values := {"noise": Materials.noise(), "trail_tint": look.trail_tint, "soil_tint": look.soil_tint, "soil_tint_dry": look.soil_dry,
		"rock_tint": look.over_tint, "over_tint": look.over_tint, "over_amount": look.over_amount, "wet": look.wet}
	for layer: Array in [["trail", "trail"], ["soil", look.soil], ["rock", "rock"], ["over", look.over], ["snow", "snow"]]:
		values[layer[0] + "_color"] = load(at % [layer[1], "color"])
		values[layer[0] + "_detail"] = load(at % [layer[1], "detail"])
	return Materials.shader("res://scenery/ground/ground.gdshader", values)


func _dress_trees() -> void:
	var needles := Materials.shader("res://scenery/trees/foliage.gdshader", {
		"color": load("res://scenery/trees/boughs_color.webp"), "bump": load("res://scenery/trees/boughs_normal.webp"), "tint": look.tree_tint})
	var bark := Materials.scan("res://scenery/trees/bark", Color(0.92, 0.86, 0.82))
	var models := Materials.meshes("res://scenery/trees/trees.glb")
	for name: String in models:
		var mesh: Mesh = models[name]
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, needles if mesh.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES and i == 1 else bark)


static func timber(kind: String) -> Node3D:
	var node := MeshInstance3D.new()
	var name := kind.capitalize()
	node.mesh = Materials.meshes("res://scenery/timber.glb")[name]
	node.material_override = Materials.skin("res://scenery/skin/" + name)
	return node


## Red and cream snow poles mark the far edge of the road.
func _poles() -> void:
	var x := 4.0
	while x < road.length:
		if road.height(x) - road.bed(x) < 0.1:
			var pole := timber("pole")
			pole.position = Vector3(x, ground.height(x, -2.75), -2.75)
			pole.rotation = Vector3(sin(x * 7.0) * 0.05, x, cos(x * 5.0) * 0.06)
			add_child(pole)
		x += 21.0


func _gantry() -> void:
	var gate := timber("gantry")
	var x := road.length - 26.0
	gate.position = Vector3(x, road.height(x), 0.0)
	add_child(gate)


func follow(truck: Truck) -> void:
	var at := truck.global_position
	planting.grass.set_shader_parameter("truck", Vector4(at.x, at.y, at.z, truck.linear_velocity.x))
