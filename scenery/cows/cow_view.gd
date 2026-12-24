class_name CowView
extends Node3D
## What a cow looks like, and what she does with her head and tail when nothing happens.

## Set from outside: metres walked, how fast, and whether she eats, from 0 to 1.
var stride := 0.0
var pace := 0.0
var grazing := 0.0
## What she looks at, if it is near.
var truck: Node3D

var _parts: Array[MeshInstance3D] = []
var _luck := RandomNumberGenerator.new()
var _look := Vector2.ZERO
var _aim := Vector2.ZERO
var _wait := 0.0
var _swish := 0.0
var _chew := 0.0
var _bow := 0.0
var _swing := 0.0
var _clock := 0.0


func _init(number: int) -> void:
	_luck.seed = 91 + number * 13
	_clock = _luck.randf() * 9.0
	var skin := Materials.shader("res://scenery/cows/cow.gdshader", {"noise": Materials.noise()})
	for mesh: Mesh in Materials.meshes("res://scenery/cows/cow.glb").values():
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = skin
		m.extra_cull_margin = 0.6
		add_child(m)
		_parts.append(m)
		m.set_instance_shader_parameter("who", fposmod(number * 0.618 + 0.21, 1.0))
		m.set_instance_shader_parameter("spotted", 1.0 if number % 3 == 1 else 0.0)
	scale = Vector3.ONE * _luck.randf_range(0.95, 1.05)


## Out of sight from this many metres on, for cows that are only there to be looked at.
func far(metres: float) -> void:
	for part in _parts:
		part.visibility_range_end = metres


func _process(dt: float) -> void:
	_clock += dt
	_wait -= dt
	if _wait < 0.0:
		_wait = _luck.randf_range(1.5, 5.0)
		_aim = Vector2(_luck.randf_range(-0.5, 0.5), _luck.randf_range(-0.15, 0.12))
		_swish = 1.0
	var aim := _aim * (1.0 - grazing * 0.6)
	if truck and is_instance_valid(truck) and grazing < 0.5:
		var way := to_local(truck.global_position + Vector3(1.6, 2.0, 0.0)) - Vector3(0.52, 1.1, 0.0)
		if way.length() < 26.0:
			aim = Vector2(clampf(atan2(-way.z, way.x), -1.1, 1.1), 0.05)
	_look = _look.lerp(aim, 1.0 - exp(-dt * 2.2))
	_bow = lerpf(_bow, grazing * (0.90 + 0.10 * sin(_clock * 0.7)), 1.0 - exp(-dt * 1.6))
	_swing = lerpf(_swing, clampf(pace * 0.30, 0.0, 0.42), 1.0 - exp(-dt * 6.0))
	_swish = maxf(_swish - dt * 0.55, 0.0)
	_chew += dt * (7.0 if fmod(_clock, 9.0) < 6.5 else 0.6)
	for part in _parts:
		part.set_instance_shader_parameter("gait", Vector4(stride * 0.62, _swing, _bow, sin(_clock * 1.9)))
		part.set_instance_shader_parameter("look", Vector4(-_look.x, _look.y, sin(_swish * 9.0) * _swish * 0.9 + 0.06 * sin(_clock * 1.3), _chew))
