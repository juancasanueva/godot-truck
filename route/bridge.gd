class_name Bridge
extends RefCounted
## Log bridges over the gaps in a road, whole or broken, and the logs that lie across it.

const PLANK := 0.3
## The thickness of the log in the model file.
const LOG_R := 0.17
## How far down the posts of the trestle in the model file reach.
const LEGS := 5.1


static func span_all(parent: Node3D, road: RouteProfile, make_view: Callable) -> void:
	for gap in road.gaps:
		_span(parent, road, gap, make_view)
	for lie in road.logs:
		_log(parent, road, lie.x, lie.y, make_view)


static func _log(parent: Node3D, road: RouteProfile, x: float, up: float, make_view: Callable) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = int(x * 100.0)
	var r := maxf(LOG_R, up * 0.5 + 0.09)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.8
	var round_ := CylinderShape3D.new()
	round_.radius = r
	round_.height = 4.2
	var holder := CollisionShape3D.new()
	holder.shape = round_
	holder.rotation.x = PI / 2.0
	body.add_child(holder)
	body.transform = Transform3D(Basis(Vector3.UP, luck.randf_range(-0.05, 0.05)), Vector3(x, road.height(x) + up - r, luck.randf_range(-0.2, 0.2)))
	parent.add_child(body)
	var view: Node3D = make_view.call("log")
	if view:
		view.transform = body.transform * Transform3D(Basis(Vector3.BACK, luck.randf() * TAU).scaled(Vector3(r / LOG_R, r / LOG_R, 1.0)), Vector3.ZERO)
		parent.add_child(view)


static func _span(parent: Node3D, road: RouteProfile, gap: Vector2, make_view: Callable) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.85
	parent.add_child(body)
	var luck := RandomNumberGenerator.new()
	luck.seed = int(gap.x * 10.0)
	var x := gap.x - 0.6
	while x < gap.y + 0.6:
		if road.broken(x):
			x += PLANK
			continue
		var tilt := atan(road.slope(x))
		var at := Transform3D(Basis(Vector3.BACK, tilt + luck.randf_range(-0.012, 0.012)),
			Vector3(x, road.height(x) - 0.06 + luck.randf_range(-0.014, 0.014), luck.randf_range(-0.07, 0.07)))
		var box := BoxShape3D.new()
		box.size = Vector3(PLANK - 0.012, 0.1, 4.0)
		var holder := CollisionShape3D.new()
		holder.shape = box
		holder.transform = at
		body.add_child(holder)
		var plank: Node3D = make_view.call("plank")
		if plank:
			plank.transform = at
			parent.add_child(plank)
		x += PLANK
	for hole in road.holes:
		if hole.x > gap.x and hole.y < gap.y:
			_tear(parent, road, hole.x, 0.0, make_view)
			_tear(parent, road, hole.y, PI, make_view)
	x = gap.x + 0.4
	while x < gap.y:
		if road.broken(x):
			x += 3.0
			continue
		var trestle: Node3D = make_view.call("trestle")
		if trestle:
			var tall := road.height(x) - road.bed(x) + 0.4
			if tall > LEGS and trestle is MeshInstance3D:
				trestle.mesh = _grown(trestle.mesh, tall / LEGS)
			trestle.transform = Transform3D(Basis(Vector3.BACK, atan(road.slope(x))), Vector3(x, road.height(x) - 0.12, 0.0))
			parent.add_child(trestle)
		x += 3.0


## The same trestle with longer posts, for gorges deeper than the model. The beams under the deck keep their size.
static func _grown(mesh: Mesh, times: float) -> ArrayMesh:
	var parts := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	for i in points.size():
		if points[i].y < -0.6:
			points[i].y = -0.6 + (points[i].y + 0.6) * times
	parts[Mesh.ARRAY_VERTEX] = points
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return made


## Snapped beams and hanging planks at the edge of a hole.
static func _tear(parent: Node3D, road: RouteProfile, x: float, turn: float, make_view: Callable) -> void:
	var view: Node3D = make_view.call("splinters")
	if view:
		var inside := -0.3 if turn == 0.0 else 0.3
		var lean := Basis(Vector3.BACK, atan(road.slope(x + inside)))
		view.transform = Transform3D(lean * Basis(Vector3.UP, turn), Vector3(x, road.height(x + inside) - 0.02, 0.0))
		parent.add_child(view)
