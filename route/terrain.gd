class_name RouteTerrain
extends Node3D
## Builds the visible ground and its collision in chunks, on worker threads.

const CHUNK := 16.0
const DX := 0.2
const RUN_IN := 48.0
const SOLID_REACH := 30.0

var ground: RouteGround
var material: Material

static var _lanes := PackedFloat32Array()


func build(ground_: RouteGround, material_: Material) -> void:
	ground = ground_
	material = material_
	if _lanes.is_empty():
		_lanes = _spread()
	var from := int(floorf(-RUN_IN / CHUNK))
	var to := int(ceilf((ground.road.length + RUN_IN * 2.5) / CHUNK))
	var made := []
	made.resize(to - from)
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void:
		made[i] = _chunk((from + i) * CHUNK), made.size(), -1, true, "terrain")
	WorkerThreadPool.wait_for_group_task_completion(job)
	for parts: Array in made:
		add_child(parts[0])
		add_child(parts[1])


## Lines along the road: every 14 cm on it, wider and wider away from it.
static func _spread() -> PackedFloat32Array:
	var side := PackedFloat32Array()
	var z := 0.0
	while z < RouteGround.REACH:
		side.append(z)
		z += 0.14 if z < 3.2 else minf(0.14 + (z - 3.2) * 0.085, 3.4)
	var all := PackedFloat32Array()
	for i in range(side.size() - 1, 0, -1):
		all.append(-side[i])
	all.append_array(side)
	return all


## Height and slope of the drawn ground, which is coarser than the land's own formula.
static func lie(land: RouteGround, x: float, z: float) -> Vector3:
	var j := clampi(_lanes.bsearch(z) - 1, 0, _lanes.size() - 2)
	var x0 := floorf(x / DX) * DX
	var wide := _lanes[j + 1] - _lanes[j]
	var u := (x - x0) / DX
	var v := clampf((z - _lanes[j]) / wide, 0.0, 1.0)
	var a := land.height(x0, _lanes[j])
	var b := land.height(x0 + DX, _lanes[j])
	var c := land.height(x0, _lanes[j + 1])
	var d := land.height(x0 + DX, _lanes[j + 1])
	return Vector3((b - a + d - c) * 0.5 / DX, lerpf(lerpf(a, b, u), lerpf(c, d, u), v), (c - a + d - b) * 0.5 / wide)


func _chunk(x0: float) -> Array:
	var nx := int(CHUNK / DX) + 1
	var nz := _lanes.size()
	# One extra line on every side, so normals match across chunks.
	var h := PackedFloat32Array()
	h.resize((nx + 2) * nz)
	for i in nx + 2:
		for j in nz:
			h[i * nz + j] = ground.height(x0 + (i - 1) * DX, _lanes[j])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(nx * nz)
	normals.resize(nx * nz)
	colors.resize(nx * nz)
	for i in nx:
		var x := x0 + i * DX
		for j in nz:
			var k := (i + 1) * nz + j
			var v := i * nz + j
			var a := maxi(j - 1, 0)
			var b := mini(j + 1, nz - 1)
			var z := _lanes[j]
			var n := Vector3((h[k - nz] - h[k + nz]) / (2.0 * DX), 1.0,
				(h[k - j + a] - h[k - j + b]) / (_lanes[b] - _lanes[a])).normalized()
			verts[v] = Vector3(x, h[k], z)
			normals[v] = n
			colors[v] = Color(ground.bare(x, z), ground.patch(x, z) * 0.5 + 0.5,
				smoothstep(0.86, 0.6, n.y), ground.snow(x, z))
	var faces := PackedInt32Array()
	var solid := PackedVector3Array()
	for i in nx - 1:
		for j in nz - 1:
			var p := i * nz + j
			var quad := [p, p + nz, p + nz + 1, p, p + nz + 1, p + 1]
			faces.append_array(quad)
			if absf(_lanes[j]) < SOLID_REACH:
				for q: int in quad:
					solid.append(verts[q])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var lods := ImporterMesh.new()
	lods.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material)
	lods.generate_lods(25.0, 60.0, [])
	var shown := MeshInstance3D.new()
	shown.mesh = lods.get_mesh()
	shown.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.9
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(solid)
	shape.backface_collision = true
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	return [shown, body]
