class_name Rain
extends MultiMeshInstance3D
## Rain in a box that travels with the truck, and the splashes it makes on the ground. `amount` is how
## thickly it falls, 1 being a downpour.

const DROPS := [2600, 4200, 6000]
const ROOM := Vector3(18.0, 8.0, 9.0)
const SPLASHES := 340
## Seconds a splash is seen.
const LIFE := 0.26
const FALL := Vector3(-1.4, -10.5, 0.4)

var _skin: ShaderMaterial
var _ground: RouteGround
var _spots := MultiMesh.new()
var _next := 0
var _due := 0.0
var _clock := 0.0
var _splash: ShaderMaterial
var _luck := RandomNumberGenerator.new()


func begin(amount: float, quality: int, ground: RouteGround) -> void:
	_ground = ground
	_skin = Materials.shader("res://scenery/rain.gdshader", {"room": ROOM, "fall": FALL})
	var drop := QuadMesh.new()
	drop.size = Vector2.ONE
	drop.material = _skin
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = drop
	many.instance_count = int(DROPS[quality] * clampf(amount, 0.0, 1.0))
	_luck.seed = 9
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(_luck.randf(), _luck.randf(), _luck.randf(), _luck.randf()))
	multimesh = many
	custom_aabb = AABB(-ROOM, ROOM * 2.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_splash = Materials.shader("res://scenery/splash.gdshader", {"life": LIFE})
	var crown := QuadMesh.new()
	crown.size = Vector2(0.19, 0.17)
	crown.center_offset = Vector3(0.0, 0.066, 0.0)
	crown.material = _splash
	_spots.transform_format = MultiMesh.TRANSFORM_3D
	_spots.use_custom_data = true
	_spots.mesh = crown
	_spots.instance_count = int(SPLASHES * clampf(amount, 0.0, 1.0))
	for i in _spots.instance_count:
		_spots.set_instance_custom_data(i, Color(-9.0, 0.0, 0.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _spots
	node.top_level = true
	# A splash jumps to its next spot. It must not glide there.
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-100.0, -200.0, -20.0), Vector3(1400.0, 400.0, 40.0))
	add_child(node)


func follow(at: Vector3) -> void:
	var middle := at + Vector3(4.0, 3.0, 0.5)
	global_position = middle
	_skin.set_shader_parameter("middle", middle)


func _process(dt: float) -> void:
	if _spots.instance_count == 0:
		return
	_clock += dt
	_splash.set_shader_parameter("now", _clock)
	_due = minf(_due + dt * _spots.instance_count / LIFE, 40.0)
	while _due >= 1.0:
		_due -= 1.0
		var x := global_position.x + _luck.randf_range(-13.0, 13.0)
		# Mostly on the road, where they can be seen.
		var z := _luck.randf_range(-2.0, 2.0) if _luck.randf() < 0.7 else _luck.randf_range(-6.0, 5.0)
		var road := _ground.road
		var y := RouteTerrain.lie(_ground, x, z).y if road.height(x) - road.bed(x) < 0.1 else road.height(x)
		_spots.set_instance_transform(_next, Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
		_spots.set_instance_custom_data(_next, Color(_clock, _luck.randf(), smoothstep(2.6, 1.8, absf(z)), 0.0))
		_next = (_next + 1) % _spots.instance_count
