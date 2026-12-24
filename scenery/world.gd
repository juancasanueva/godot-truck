class_name World
extends Node3D
## Everything around the road: light, sky, land, mountains and plants.

## As many stretches of ice, and of mud, as ground.gdshader has room for.
const MOST_RUNS := 16

var road: RouteProfile
var ground: RouteGround
var look: Dictionary
var sun: DirectionalLight3D
var env: Environment
var planting: Planting
var snowfall: Snowfall
var rain: Rain
var pools: Pools
var village: Village
## Cows on the meadow, only to look at.
var grazers: Array[CowView] = []


func build(haul: Dictionary, quality: int) -> void:
	look = Looks.of(haul)
	road = RouteProfile.of(haul)
	ground = RouteGround.new(road, haul.seed, haul.look)
	_light(quality)
	if look.rain > 0.0:
		pools = Pools.new(road, haul.seed, Haul.START_X + 8.0)
	var massif := Massif.new(road)
	add_child(massif)
	massif.build(look)
	var land := RouteTerrain.new()
	add_child(land)
	land.build(ground, _soil())
	Planting._make_card()
	planting = Planting.new()
	add_child(planting)
	village = Village.new()
	add_child(village)
	village.build(ground, look, haul.seed, quality)
	planting.taken.append_array(village.taken)
	if haul.look == "pasture":
		_graze(haul.seed)
	planting.far_material = Materials.shader("res://scenery/trees/far.gdshader", {
		"color": load("res://scenery/trees/far_color.webp"), "bump": load("res://scenery/trees/far_normal.webp"), "tint": look.tree_tint, "snow": look.snowed})
	_dress_trees()
	planting.build(ground, massif, look, [0.45, 0.75, 1.0][quality])
	Bridge.span_all(self, road, timber)
	_poles()
	_signs()
	_gantry()
	if look.snowfall > 0.0:
		snowfall = Snowfall.new()
		add_child(snowfall)
		snowfall.begin(look.snowfall, quality)
	if look.rain > 0.0:
		rain = Rain.new()
		add_child(rain)
		rain.begin(look.rain, quality, ground)


## Small herds on the meadow behind the road.
func _graze(seed_: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_ + 3
	var x := 22.0
	while x < road.length - 70.0:
		var middle := Vector2(x + luck.randf_range(0.0, 20.0), -luck.randf_range(11.0, 17.0))
		for i in luck.randi_range(2, 4):
			var at := middle + Vector2(luck.randfn(0.0, 4.0), clampf(luck.randfn(0.0, 2.4), -6.0, 3.5))
			var cow := CowView.new(grazers.size() + 5)
			var turn := luck.randf() * TAU
			var nose := Vector3(cos(turn), 0.0, -sin(turn)) * 0.6
			var ahead := ground.height(at.x + nose.x, at.y + nose.z)
			var behind := ground.height(at.x - nose.x, at.y - nose.z)
			cow.transform = Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.BACK, atan2(ahead - behind, 1.2))).scaled_local(cow.scale), Vector3(at.x, (ahead + behind) * 0.5, at.y))
			cow.grazing = 1.0 if luck.randf() < 0.75 else 0.0
			cow.far(85.0)
			add_child(cow)
			grazers.append(cow)
			planting.taken.append(Rect2(at.x - 1.6, at.y - 1.6, 3.2, 3.2))
		x += luck.randf_range(75.0, 120.0)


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
		"picture": load(look.sky), "sun_at": look.sun_at, "energy": look.sky_energy, "haze": look.haze, "haze_energy": look.haze_energy, "haze_height": look.haze_height, "land": look.land, "disc": look.disc,
		"tint": look.sky_tint, "stars": 1.0 if look.dark and not look.veiled else 0.0, "moon": Looks.moon_direction(look), "moon_size": look.moon_size})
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
		"rock_tint": look.over_tint, "over_tint": look.over_tint, "over_amount": look.over_amount, "wet": look.wet, "rain": look.rain}
	if pools:
		values["pools"] = pools.strip()
		values["pools_span"] = Vector2(pools.from, pools.span)
	for kind: String in ["ice", "mud"]:
		var runs := PackedVector2Array(road.get(kind))
		if runs.size() > MOST_RUNS:
			push_error("only %d stretches of %s can be drawn, not %d" % [MOST_RUNS, kind, runs.size()])
		values[kind + "_count"] = mini(runs.size(), MOST_RUNS)
		runs.resize(MOST_RUNS)
		values[kind] = runs
	for layer: Array in [["trail", "trail"], ["soil", look.soil], ["rock", "rock"], ["over", look.over], ["snow", "snow"]]:
		values[layer[0] + "_color"] = load(at % [layer[1], "color"])
		values[layer[0] + "_detail"] = load(at % [layer[1], "detail"])
	return Materials.shader("res://scenery/ground/ground.gdshader", values)


func _dress_trees() -> void:
	var needles := Materials.shader("res://scenery/trees/foliage.gdshader", {
		"color": load("res://scenery/trees/boughs_color.webp"), "bump": load("res://scenery/trees/boughs_normal.webp"), "tint": look.tree_tint, "snow": look.snowed})
	var bark := Materials.scan("res://scenery/trees/bark", Color(0.92, 0.86, 0.82))
	var models := Materials.meshes("res://scenery/trees/trees.glb")
	for name: String in models:
		var mesh: Mesh = models[name]
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, needles if mesh.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES and i == 1 else bark)


func timber(kind: String) -> Node3D:
	var node := MeshInstance3D.new()
	var name := kind.capitalize()
	var stock := Materials.meshes("res://scenery/timber.glb")
	for more: String in ["dangers", "warnings", "wind/mast"]:
		if not stock.has(name):
			stock = Materials.meshes("res://scenery/%s.glb" % more)
	node.mesh = stock[name]
	node.material_override = Materials.frosted("res://scenery/skin/" + name, Color.WHITE, 1.0 if name == "Plank" else 0.0) if look.snowed > 0.0 else Materials.skin("res://scenery/skin/" + name)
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


## Warning signs stand beyond the road, turned between the driver and the eye.
func _signs() -> void:
	for danger in road.dangers:
		var x: float = danger.sign
		var board := timber(String(danger.kind).trim_suffix("s") + "sign")
		board.position = Vector3(x, ground.height(x, -2.9), -2.9)
		board.rotation = Vector3(sin(x * 3.0) * 0.03, 0.9, cos(x * 5.0) * 0.03)
		board.set_meta("danger", danger.kind)
		add_child(board)
		if danger.speed > 0:
			board.add_child(timber("speedplate"))
			var number := MeshInstance3D.new()
			var text := TextMesh.new()
			text.font = Ink.bold
			text.text = str(danger.speed)
			text.font_size = 40
			text.pixel_size = 0.0055
			text.depth = 0.004
			number.mesh = text
			number.material_override = Materials.enamel()
			number.position = Vector3(-0.052, 1.42, 0.0)
			number.rotation.y = -PI / 2.0
			board.add_child(number)


func _gantry() -> void:
	var gate := timber("gantry")
	var x := road.length - 26.0
	gate.position = Vector3(x, road.height(x), 0.0)
	add_child(gate)


func follow(truck: Truck) -> void:
	var at := truck.global_position
	planting.grass.set_shader_parameter("truck", Vector4(at.x, at.y, at.z, truck.linear_velocity.x))
	village.follow(at.x)
	if snowfall:
		snowfall.follow(at)
	if rain:
		rain.follow(at)
