class_name Village
extends Node3D
## The place every haul goes to: houses, a church, stalls, and people who wave the truck in.

## The bell strikes, and the people clap.
signal tolled
signal clapped

## What stands where: the model, metres past the end of the road, metres behind it, its turn, and
## whether it is mirrored.
const PLAN := [
	["Chalet", -40.5, -12.6, 0.10, false], ["House", -14.8, -11.6, -0.05, false], ["Church", -27.6, -17.5, 0.06, false],
	["Chalet", -0.6, -13.2, -0.16, true], ["Chalet", -52.0, -21.0, 0.32, true], ["House", 14.5, -15.0, -0.22, true],
	["Chalet", -13.5, -27.5, 0.12, true], ["House", -42.0, -28.5, 0.15, false], ["Chalet", 28.0, -13.0, -0.30, false],
	["Stall", -32.4, -5.9, 0.04, false], ["Stall", -20.2, -5.8, -0.05, false], ["Fountain", -7.4, -6.6, 0.3, false],
]
## Room that each of them takes: half its width, and how far it reaches to the front and to the back.
const ROOM := {"Chalet": Vector3(5.4, 5.8, 5.2), "House": Vector3(6.4, 4.8, 4.8), "Church": Vector3(4.6, 2.6, 15.4), "Stall": Vector3(2.0, 1.7, 1.4), "Fountain": Vector3(2.0, 2.0, 2.0)}
## Tops of the chimneys, in the models.
const FLUES := {"Chalet": [Vector3(1.7, 8.6, -1.2)], "House": [Vector3(-2.6, 9.1, -0.9), Vector3(3.1, 9.0, -0.7)]}
## Where people stand, in metres past the end of the road.
const CROWDS := [[-41.0, 3], [-35.2, 2], [-29.6, 3], [-23.6, 4], [-17.2, 4], [-11.6, 3], [-4.0, 3], [2.6, 2]]
## From how far away they see the truck come.
const SIGHT := 26.0
const STROKES := 5
## Seconds between two strokes of the bell.
const BEAT := 1.25

var homes: Array[Node3D] = []
## Where everybody stands.
var folk := PackedVector3Array()
## Ground on which nothing may grow.
var taken: Array[Rect2] = []
## How much they wave, and how much they cheer, from 0 to 1.
var joy := 0.0
var cheer := 0.0
var lit := false
var white := false

var _ground: RouteGround
var _end := 0.0
var _coat: ShaderMaterial
var _strokes := 0
var _wait := 0.0
var _smoke: Array[GPUParticles3D] = []
var _lamps: Array[OmniLight3D] = []


func build(ground: RouteGround, look: Dictionary, seed_: int, quality: int) -> void:
	_ground = ground
	_end = ground.road.length
	lit = look.lamps
	white = look.snowed > 0.0
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_ + 9
	# The square between the road and the church.
	taken.append(Rect2(_end - 47.0, -16.0, 82.0, 12.6))
	for entry: Array in PLAN:
		_raise(entry, quality)
	_gather(luck)
	_bunting(luck)
	if lit:
		for at: Vector2 in [Vector2(-33.0, -7.0), Vector2(-20.5, -6.6), Vector2(-5.0, -7.6)]:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.62, 0.30)
			lamp.light_energy = 2.4 if look.dark else 1.2
			lamp.omni_range = 11.0
			lamp.omni_attenuation = 1.3
			lamp.position = _spot(at.x, at.y) + Vector3(0.0, 3.0, 0.0)
			lamp.visible = false
			add_child(lamp)
			_lamps.append(lamp)
	follow(0.0)


## A place on the ground, in metres past the end of the road and beside it.
func _spot(x: float, z: float) -> Vector3:
	return Vector3(_end + x, RouteTerrain.lie(_ground, _end + x, z).y, z)


func _raise(entry: Array, quality: int) -> void:
	var kind: String = entry[0]
	var home := Node3D.new()
	home.name = kind
	add_child(home, true)
	home.position = _spot(entry[1], entry[2])
	home.basis = Basis(Vector3.UP, entry[3]) * Basis.from_scale(Vector3(-1.0 if entry[4] else 1.0, 1.0, 1.0))
	var models := Materials.meshes("res://scenery/village/%s.glb" % kind.to_lower())
	for name_: String in models:
		if white and name_.ends_with("Blooms"):
			continue
		var part := MeshInstance3D.new()
		part.mesh = models[name_]
		if name_.ends_with("Panes"):
			part.material_override = _panes()
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif name_.ends_with("Blooms"):
			part.material_override = _petals()
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.visibility_range_end = 70.0
		else:
			var skin := "res://scenery/village/skin/" + kind
			part.material_override = Materials.frosted(skin) if white else Materials.skin(skin)
			part.visibility_range_end = 300.0
		home.add_child(part)
	homes.append(home)
	var room: Vector3 = ROOM[kind]
	taken.append(Rect2(home.position.x - room.x, home.position.z - room.z, room.x * 2.0, room.y + room.z))
	if kind == "Stall":
		_wares(home)
	if quality > 0:
		for flue: Vector3 in FLUES.get(kind, []):
			_smoke.append(_plume(home.transform * flue))


## Cheeses for sale.
func _wares(home: Node3D) -> void:
	var wheel: Mesh = Materials.meshes("res://cargo/cargo.glb")["Cheese"]
	for at: Vector3 in [Vector3(-0.36, 0.945, 0.60), Vector3(-0.34, 1.115, 0.62), Vector3(0.32, 0.945, 0.60), Vector3(0.30, 1.115, 0.58), Vector3(0.33, 1.285, 0.60)]:
		var cheese := MeshInstance3D.new()
		cheese.mesh = wheel
		cheese.material_override = Materials.skin("res://cargo/skin/Cheese")
		cheese.position = at + Vector3(0.0, 0.085, 0.0)
		cheese.rotation.y = at.y * 9.0 + at.x
		home.add_child(cheese)


func _panes() -> ShaderMaterial:
	return Materials.shader("res://scenery/village/panes.gdshader", {"lit": 1.0 if lit else 0.0})


func _petals() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	return m


func _plume(at: Vector3) -> GPUParticles3D:
	var p := Dust.puffs(Color(0.78, 0.79, 0.82), 0.16, 1.7, 26)
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.visibility_aabb = AABB(Vector3(-8.0, -1.0, -3.0), Vector3(12.0, 12.0, 8.0))
	var m: ParticleProcessMaterial = p.process_material
	m.emission_sphere_radius = 0.10
	m.direction = Vector3.UP
	m.spread = 9.0
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.1
	m.damping_min = 0.0
	m.damping_max = 0.05
	m.gravity = Vector3(-0.10, 0.02, 0.04)
	add_child(p)
	p.position = at
	p.amount_ratio = 1.0
	p.emitting = false
	return p


## People by the road, in small groups, and one behind each stall.
func _gather(luck: RandomNumberGenerator) -> void:
	for crowd: Array in CROWDS:
		for i: int in crowd[1]:
			folk.append(_spot(crowd[0] + (i - (crowd[1] - 1) * 0.5) * 0.85 + luck.randf_range(-0.14, 0.14), -3.75 - 0.45 * (i % 2) - luck.randf_range(0.0, 0.35)))
	for home in homes:
		if home.name.begins_with("Stall"):
			var at := home.transform * Vector3(0.1, 0.0, -0.25)
			folk.append(_spot(at.x - _end, at.z))
	var models := Materials.meshes("res://scenery/village/folk.glb")
	_coat = Materials.shader("res://scenery/village/folk.gdshader", {"noise": Materials.noise()})
	var men := []
	var women := []
	for i in folk.size():
		var child := i % 5 == 3
		var tall := luck.randf_range(0.60, 0.74) if child else luck.randf_range(0.93, 1.05)
		(men if luck.randf() < 0.48 else women).append([Transform3D(Basis.from_scale(Vector3(lerpf(tall, 1.0, 0.25) if child else luck.randf_range(0.95, 1.08), tall, lerpf(tall, 1.0, 0.25) if child else 1.0)), folk[i]),
			Color(luck.randf(), 1.0 if child or luck.randf() < 0.3 else 0.0, luck.randf(), luck.randf())])
	for kind: Array in [["Man", men], ["Woman", women]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = models[kind[0]]
		many.instance_count = kind[1].size()
		for i: int in kind[1].size():
			many.set_instance_transform(i, kind[1][i][0])
			many.set_instance_custom_data(i, kind[1][i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = _coat
		node.visibility_range_end = 170.0
		# Raised arms reach further than the model.
		node.extra_cull_margin = 1.0
		add_child(node)


## Lines of small flags from the gate to the houses.
func _bunting(luck: RandomNumberGenerator) -> void:
	var gate := Vector3(_end - 26.0, _ground.road.height(_end - 26.0) + 4.9, -2.75)
	var spots: Array[Transform3D] = []
	var marks: Array[Color] = []
	var line := SurfaceTool.new()
	line.begin(Mesh.PRIMITIVE_LINES)
	for to: Vector3 in [homes[0].transform * Vector3(4.2, 5.2, 5.0), homes[1].transform * Vector3(-5.2, 5.0, 4.2)]:
		var n := int(gate.distance_to(to) / 0.36)
		var last := gate
		for k in range(1, n + 1):
			var f := float(k) / n
			var at := gate.lerp(to, f) - Vector3(0.0, sin(PI * f) * 0.75, 0.0)
			line.add_vertex(last)
			line.add_vertex(at)
			if k < n:
				spots.append(Transform3D(Basis(Vector3.UP, atan2(gate.z - to.z, to.x - gate.x)), at))
				marks.append(Color(luck.randf(), (k % 3) / 2.0, 0.0, 0.0))
			last = at
	var rope := MeshInstance3D.new()
	rope.mesh = line.commit()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.045, 0.04)
	rope.material_override = dark
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rope)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Vector3 in [Vector3(-0.11, 0.0, 0.0), Vector3(0.11, 0.0, 0.0), Vector3(0.0, -0.26, 0.0)]:
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(at)
	var flags := MultiMesh.new()
	flags.transform_format = MultiMesh.TRANSFORM_3D
	flags.use_custom_data = true
	flags.mesh = tool.commit()
	flags.instance_count = spots.size()
	for i in spots.size():
		flags.set_instance_transform(i, spots[i])
		flags.set_instance_custom_data(i, marks[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = flags
	node.material_override = Materials.shader("res://scenery/village/pennant.gdshader", {})
	node.visibility_range_end = 90.0
	add_child(node)


func reset() -> void:
	cheer = 0.0
	_strokes = 0
	follow(0.0)


## A good load has come in.
func greet() -> void:
	cheer = 1.0
	_strokes = STROKES
	_wait = 0.35
	_coat.set_shader_parameter("cheer", cheer)
	clapped.emit()


func _physics_process(dt: float) -> void:
	if _strokes == 0:
		return
	_wait -= dt
	if _wait < 0.0:
		_wait = BEAT
		_strokes -= 1
		tolled.emit()


## Tells them where the truck is.
func follow(x: float) -> void:
	var near := _end - 24.0 - x
	joy = smoothstep(SIGHT, SIGHT * 0.45, near)
	_coat.set_shader_parameter("joy", joy)
	_coat.set_shader_parameter("truck", x)
	for plume in _smoke:
		plume.emitting = near < 130.0
	for lamp in _lamps:
		lamp.visible = near < 110.0
