class_name MilkView
extends Node3D
## What the milk looks like: the vat, a surface that follows the levels, the sheet that runs over the
## rim, and the drops that fly off.

const RINGS := 14
const TURNS := 84
## Rows of the sheet that runs over the rim and down the outside.
const SHEET := 9
const MOST := 360
## Litres a second at which every drop there is flies.
const TORRENT := 260.0
const LAG := 0.25

var _was := PackedFloat32Array()
var _now := PackedFloat32Array()
var _skin: ShaderMaterial
var _drops: Array[GPUParticles3D] = []
var _stir := 0.0


func _init() -> void:
	var models := Materials.meshes("res://cargo/loads.glb")
	var vat := MeshInstance3D.new()
	vat.mesh = models["Vat"]
	vat.material_override = Materials.skin("res://cargo/skin/Vat")
	add_child(vat)
	_skin = Materials.shader("res://cargo/milk.gdshader", {"noise": Materials.noise(), "radius": Milk.RADIUS, "rim": Milk.RIM})
	var surface := MeshInstance3D.new()
	surface.mesh = _sheet()
	surface.material_override = _skin
	surface.custom_aabb = AABB(Vector3(-1.3, -0.2, -1.3), Vector3(2.6, 2.4, 2.6))
	add_child(surface)
	for way: float in [-1.0, 1.0]:
		var p := _spray(way)
		add_child(p)
		_drops.append(p)


## A flat disc that carries on over the rim. UV2 says how far down the outside a point is.
static func _sheet() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + SHEET + 1:
		for turn in TURNS + 1:
			var a := TAU * turn / TURNS
			# Closer together towards the wall, where it climbs.
			var r := Milk.RADIUS * minf(sin(PI * 0.5 * ring / RINGS), 1.0) if ring < RINGS else Milk.RADIUS
			s.set_uv2(Vector2(maxf(float(ring - RINGS) / SHEET, 0.0), float(turn) / TURNS))
			s.set_normal(Vector3.UP)
			s.add_vertex(Vector3(cos(a) * r, 0.0, sin(a) * r))
	var wide := TURNS + 1
	for ring in RINGS + SHEET:
		for turn in TURNS:
			var at := ring * wide + turn
			for k: int in [0, 1, wide, 1, wide + 1, wide]:
				s.add_index(at + k)
	return s.commit()


func _spray(way: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = MOST
	p.lifetime = 0.9
	p.local_coords = false
	p.fixed_fps = 0
	p.interpolate = false
	p.position = Vector3(way * 0.78, Milk.RIM + 0.06, 0.0)
	p.visibility_aabb = AABB(Vector3(-8, -5, -4), Vector3(16, 9, 8))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.10, 0.05, 0.50)
	m.direction = Vector3(way, 0.7, 0.0)
	m.spread = 32.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 2.4
	m.inherit_velocity_ratio = 1.0
	m.gravity = Vector3.DOWN * 9.8
	m.scale_min = 0.25
	m.scale_max = 1.6
	m.particle_flag_align_y = true
	p.process_material = m
	var drop := SphereMesh.new()
	drop.radius = 0.016
	drop.height = 0.055
	drop.radial_segments = 8
	drop.rings = 4
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.93, 0.90, 0.83)
	wet.roughness = 0.2
	drop.material = wet
	p.draw_pass_1 = drop
	p.amount_ratio = 0.0
	return p


func _physics_process(dt: float) -> void:
	var milk := get_parent() as Milk
	if milk == null:
		return
	_was = _now if _now.size() == Milk.CELLS else milk.levels.duplicate()
	_now = milk.levels.duplicate()
	var moved := 0.0
	for i in Milk.CELLS:
		moved += absf(_now[i] - _was[i])
	_stir += (clampf(moved / Milk.CELLS / dt * 2.2, 0.0, 1.0) - _stir) * (1.0 - exp(-dt / LAG))
	for i in 2:
		_drops[i].amount_ratio = clampf(sqrt(milk.over[i] / TORRENT), 0.0, 1.0)


func _process(_dt: float) -> void:
	if _was.size() != Milk.CELLS:
		return
	var part := Engine.get_physics_interpolation_fraction()
	var shown := PackedFloat32Array()
	shown.resize(Milk.CELLS)
	for i in Milk.CELLS:
		shown[i] = lerpf(_was[i], _now[i], part)
	_skin.set_shader_parameter("levels", shown)
	_skin.set_shader_parameter("stir", _stir)
