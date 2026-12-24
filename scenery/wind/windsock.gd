class_name Windsock
extends Node3D
## A striped windsock on a mast. It hangs limp in a calm and stands out straight in a gust.

const LONG := 1.9
const WIDE := 0.27
const RINGS := 26
const SIDES := 18
## Where the ring at the top of the mast in the model file is.
const TOP := Vector3(0.12, 4.9, 0.0)

static var _tube: ArrayMesh

var filled := 0.0

var _skin: ShaderMaterial


func _init(mast: Node3D) -> void:
	# The model looks down the wind along its own x.
	rotation.y = atan2(-Gusts.SEEN.z, Gusts.SEEN.x)
	if mast:
		add_child(mast)
	_skin = Materials.shader("res://scenery/wind/windsock.gdshader", {"long": LONG, "wide": WIDE})
	var cloth := MeshInstance3D.new()
	cloth.mesh = _cloth()
	cloth.material_override = _skin
	cloth.position = TOP
	cloth.custom_aabb = AABB(Vector3(-0.5, -LONG, -LONG), Vector3(LONG + 1.0, LONG * 1.6, LONG * 2.0))
	add_child(cloth)


## How much wind is in it, from 0 to 1.
func fill(amount: float) -> void:
	filled = amount
	_skin.set_shader_parameter("fill", amount)


## A tube whose points say how far along it (x) and round it (y) they are; the shader gives it its shape.
static func _cloth() -> ArrayMesh:
	if _tube == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in RINGS + 1:
			for k in SIDES + 1:
				tool.set_uv(Vector2(float(i) / RINGS, float(k) / SIDES))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(float(i) / RINGS * LONG, 0.0, 0.0))
		for i in RINGS:
			for k in SIDES:
				var a := i * (SIDES + 1) + k
				for n: int in [a, a + 1, a + SIDES + 1, a + 1, a + SIDES + 2, a + SIDES + 1]:
					tool.add_index(n)
		_tube = tool.commit()
	return _tube
