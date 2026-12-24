class_name Splash
extends CPUParticles3D
## Yolk and bits of shell that fly out of a crate as it breaks.

static var _drop: SphereMesh


func _init() -> void:
	if _drop == null:
		_drop = SphereMesh.new()
		_drop.radius = 0.016
		_drop.height = 0.028
		_drop.radial_segments = 8
		_drop.rings = 4
		var wet := StandardMaterial3D.new()
		wet.vertex_color_use_as_albedo = true
		wet.roughness = 0.12
		_drop.material = wet
	mesh = _drop
	amount = 34
	lifetime = 0.9
	one_shot = true
	explosiveness = 0.95
	local_coords = false
	position.y = 0.10
	emission_shape = EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(0.26, 0.02, 0.16)
	direction = Vector3.UP
	spread = 38.0
	initial_velocity_min = 1.2
	initial_velocity_max = 3.2
	scale_amount_min = 0.4
	scale_amount_max = 1.3
	var tones := Gradient.new()
	tones.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tones.set_color(0, Color(0.95, 0.42, 0.02))
	tones.set_color(1, Color(0.80, 0.66, 0.50))
	tones.set_offset(1, 0.68)
	color_initial_ramp = tones
	finished.connect(queue_free)


func _ready() -> void:
	emitting = true
