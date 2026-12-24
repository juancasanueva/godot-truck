class_name Flock
extends Node3D
## Birds that sit together by the road until something startles them.

## Where along the road, and the tick at which they took off, or INF.
var x := 0.0
var went := INF
## Seconds since then, less than nothing while they sit.
var since := -1.0

var _drawn: Array[MultiMeshInstance3D] = []


func _init(x_: float, count: int, seed_: int, ground: RouteGround, plumage: Dictionary) -> void:
	x = x_
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_
	var spots: Array[Transform3D] = []
	var moods: Array[Color] = []
	for i in count:
		# Most on the far side of the road, a few on it.
		var z := -absf(luck.randfn(1.9, 1.0)) if luck.randf() < 0.8 else luck.randf_range(0.8, 2.4)
		var size := luck.randf_range(1.1, 1.4)
		var along := x + luck.randfn(0.0, 1.7)
		var at := Vector3(along, RouteTerrain.lie(ground, along, z).y + 0.095 * size, z)
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * size), at))
		moods.append(Color(absf(luck.randfn(0.0, 0.22)), luck.randf(), luck.randf(), 0.0))
	for name: String in ["Sitting", "Flying"]:
		_drawn.append(draw(name, spots, moods, plumage.merged({"flying": name == "Flying"}), 45.0 if name == "Sitting" else 0.0))
		_drawn[-1].custom_aabb = AABB(Vector3(x - 8.0, spots[0].origin.y - 4.0, -8.0), Vector3(16.0, 8.0, 14.0)) if name == "Sitting" else AABB(Vector3(x - 90.0, spots[0].origin.y - 10.0, -90.0), Vector3(180.0, 40.0, 180.0))
		add_child(_drawn[-1])
	place(0.0)


static func draw(name: String, spots: Array[Transform3D], moods: Array[Color], values: Dictionary, end: float) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = Materials.meshes("res://scenery/birds/bird.glb")[name]
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_custom_data(i, moods[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = Materials.shader("res://scenery/birds/bird.gdshader", values)
	node.visibility_range_end = end
	return node


func place(tick: float) -> void:
	since = (tick - went) / Reel.RATE if went < INF else -1.0
	_drawn[0].visible = since < 2.0
	_drawn[1].visible = since >= 0.0 and since < 12.0
	for d in _drawn:
		d.set_instance_shader_parameter("since", since)
