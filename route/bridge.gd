class_name Bridge
extends RefCounted
## Log bridges over the gaps in a road.

const PLANK := 0.3


static func span_all(parent: Node3D, road: RouteProfile, make_view: Callable) -> void:
	for gap in road.gaps:
		_span(parent, road, gap, make_view)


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
	x = gap.x + 0.4
	while x < gap.y:
		var trestle: Node3D = make_view.call("trestle")
		if trestle:
			trestle.transform = Transform3D(Basis(Vector3.BACK, atan(road.slope(x))), Vector3(x, road.height(x) - 0.12, 0.0))
			parent.add_child(trestle)
		x += 3.0
