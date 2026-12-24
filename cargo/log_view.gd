class_name LogView
extends MeshInstance3D
## A log, and on one of them the red rag that warns whoever drives behind.

## The log that carries it, in the middle of the upper layer.
const RAGGED := 8
const END := Vector3(-2.512, 0.0, 0.0)
## Seconds the cloth takes to follow.
const LAG := 0.12

var _rag: MeshInstance3D
var _was := Vector3.INF
var _hang := Vector3.DOWN


func _init(number: int) -> void:
	var models := Materials.meshes("res://cargo/loads.glb")
	mesh = models["Log%d" % (number % 3)]
	material_override = Materials.skin("res://cargo/skin/Log")
	# Turned end for end, so that three shapes make six.
	rotation.y = PI * (number / 3 % 2)
	if number != RAGGED:
		return
	_rag = MeshInstance3D.new()
	_rag.mesh = models["Rag"]
	_rag.material_override = Materials.shader("res://cargo/rag.gdshader", {"color": load("res://cargo/skin/Rag_color.webp"), "bump": load("res://cargo/skin/Rag_normal.webp")})
	_rag.top_level = true
	_rag.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rag.extra_cull_margin = 0.3
	add_child(_rag)


## The rag hangs down from the end of the log however that turns, and streams back in the wind.
func _process(dt: float) -> void:
	if _rag == null or dt <= 0.0:
		return
	var body := (get_parent() as Node3D).get_global_transform_interpolated()
	var out := -body.basis.x.normalized()
	var at := body * END
	var going := Vector3.ZERO if _was == Vector3.INF else (at - _was) / dt
	_was = at
	var pull := Vector3.DOWN * 9.8 - going.limit_length(25.0) * 0.55
	# It cannot blow into the wood.
	pull += out * maxf(0.4 - pull.dot(out), 0.0)
	_hang = _hang.lerp(pull.normalized(), 1.0 - exp(-dt / LAG)).normalized()
	var up := (Vector3.UP - out * out.y).normalized() if absf(out.y) < 0.98 else body.basis.y.normalized()
	var side := out.cross(-_hang).normalized()
	_rag.global_transform = Transform3D(Basis(side.cross(_hang), -_hang, side).orthonormalized(), at + up * 0.10)
	_rag.set_instance_shader_parameter("wind", clampf(going.length() / 12.0, 0.08, 1.0))
