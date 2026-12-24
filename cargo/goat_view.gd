class_name GoatView
extends Node3D
## What a goat looks like: its coat, its gait, and where it looks.

const LAYERS := 13

static var _coat: ArrayMesh

var goat: Goat
var who := 0.0

var _parts: Array[GeometryInstance3D] = []
var _look := Vector2.ZERO
var _aim := Vector2.ZERO
var _glance := 0.0
var _swing := 0.0
var _reach := 0.0
var _low := 0.0
var _flick := 0.0
var _speed := Vector3.ZERO
var _pull := Vector3.DOWN


func _init(number: int) -> void:
	who = fposmod(number * 0.618, 1.0)
	var skin := Materials.shader("res://cargo/coat.gdshader", {"noise": Materials.noise()})
	var shade := Materials.shader("res://cargo/coat.gdshader", {"noise": Materials.noise(), "swell": 0.6})
	var meshes := Materials.meshes("res://cargo/goat.glb")
	if _coat == null:
		_coat = _layered(meshes.Coat)
	_part(_coat, skin).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_part(meshes.Coat, shade).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_part(meshes.Horns, Materials.shader("res://cargo/horn.gdshader", {}))


func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.extra_cull_margin = 0.4
	add_child(m)
	_parts.append(m)
	m.set_instance_shader_parameter("who", who)
	return m


## The skin again and again, each copy knowing which layer it is.
static func _layered(mesh: Mesh) -> ArrayMesh:
	var one := mesh.surface_get_arrays(0)
	var all := one.duplicate(true)
	var count: int = one[Mesh.ARRAY_VERTEX].size()
	for k in LAYERS:
		var paint: PackedColorArray = one[Mesh.ARRAY_COLOR].duplicate()
		for i in count:
			paint[i].b = k / float(LAYERS - 1)
		if k == 0:
			all[Mesh.ARRAY_COLOR] = paint
			continue
		all[Mesh.ARRAY_COLOR].append_array(paint)
		for part: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]:
			if one[part] != null:
				all[part].append_array(one[part])
		var faces: PackedInt32Array = one[Mesh.ARRAY_INDEX].duplicate()
		for i in faces.size():
			faces[i] += count * k
		all[Mesh.ARRAY_INDEX].append_array(faces)
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return made


func _ready() -> void:
	goat = get_parent() as Goat
	_glance = randf_range(0.2, 2.0)


func _process(dt: float) -> void:
	if goat == null:
		return
	var soft := 1.0 - exp(-dt * 9.0)
	_swing = lerpf(_swing, clampf(goat.pace * 0.42, 0.0, 0.62), soft)
	_low = lerpf(_low, 1.0 if goat.state == Goat.CROUCHING else 0.0, soft)
	# In the air the legs stretch out, or paddle when it did not mean to fly.
	_reach = lerpf(_reach, 1.0 if goat.state == Goat.LEAPING and not goat.standing else 0.0, soft)
	_glance -= dt * (1.0 + goat.fear * 3.0)
	if _glance < 0.0:
		_glance = randf_range(0.8, 3.6)
		_aim = Vector2(randf_range(-0.9, 0.9), randf_range(-0.35, 0.15))
		if goat.state == Goat.FREE and goat.pace < 0.2:
			_aim = Vector2(randf_range(-0.4, 0.4), -1.25)
		_flick = 1.0
	var aim := _aim + Vector2(0.0, 0.28 * goat.fear)
	_look = _look.lerp(aim, 1.0 - exp(-dt * (4.0 + goat.fear * 6.0)))
	_flick = maxf(_flick - dt * 1.4, 0.0)
	# The coat lags behind every jolt.
	var speed := goat.linear_velocity
	var jerk := (speed - _speed) / maxf(dt, 0.004)
	_speed = speed
	var goal := goat.global_basis.inverse() * (Vector3.DOWN - (jerk * 0.05).limit_length(1.6))
	_pull = _pull.lerp(goal, 1.0 - exp(-dt * 14.0))
	var step := goat.stride * 1.15
	var tremble := sin(Time.get_ticks_msec() * 0.06 + who * 9.0) * 0.018 * smoothstep(0.55, 1.0, goat.fear)
	for part in _parts:
		part.set_instance_shader_parameter("gait", Vector4(step, _swing, _reach, _low))
		part.set_instance_shader_parameter("look", Vector3(_look.x + tremble, _look.y, sin(_flick * 22.0) * _flick * 0.8))
		part.set_instance_shader_parameter("pull", _pull)
