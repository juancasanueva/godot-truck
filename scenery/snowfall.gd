class_name Snowfall
extends MultiMeshInstance3D
## Falling snow in a box that travels with the truck. `amount` is how thickly it falls, 1 being a real snowstorm.

const FLAKES := [9000, 15000, 22000]
const ROOM := Vector3(24.0, 9.0, 12.0)

var _skin: ShaderMaterial


func begin(amount: float, quality: int) -> void:
	_skin = Materials.shader("res://scenery/snowfall.gdshader", {"room": ROOM})
	var flake := QuadMesh.new()
	flake.size = Vector2(2.0, 2.0)
	flake.material = _skin
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = flake
	multimesh.instance_count = int(FLAKES[quality] * clampf(amount, 0.0, 1.0))
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(luck.randf(), luck.randf(), luck.randf(), luck.randf()))
	custom_aabb = AABB(-ROOM, ROOM * 2.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func follow(at: Vector3) -> void:
	var middle := at + Vector3(4.0, 3.5, -1.0)
	global_position = middle
	_skin.set_shader_parameter("middle", middle)
