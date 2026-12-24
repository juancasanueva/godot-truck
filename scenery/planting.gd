class_name Planting
extends Node3D
## Puts grass, flowers, stones, rocks and trees on the land. Every kind is drawn in batches per
## stretch of road, so that only what is near the camera costs anything.

const PATCH := 8.0
const STRETCH := 32.0
## Metres one cell of the distant tree sheet covers in width; its height is twice that.
const FAR_CELL := [8.066, 5.438, 2.751, 9.627]
## Trees further from the road than this are always pictures.
const DEEP := 30.0
const TREES := ["SpruceTall", "SpruceMid", "SpruceYoung", "SpruceOld"]

var ground: RouteGround
var massif: Massif
var look: Dictionary
var grass: ShaderMaterial
var density := 1.0
var far_material: Material
## Ground that belongs to somebody, as (x, z) and its size: no tree, rock or flower grows there.
var taken: Array[Rect2] = []

## Models and skins by file, gathered before the jobs start: they run on many threads, and loading is not safe there.
var _models := {}
var _skins := {}
var _plant_kinds: Array = []
var _rock_kinds: Array = []
var _jobs: Array[Callable] = []
var _results: Array = []


func build(ground_: RouteGround, massif_: Massif, look_: Dictionary, density_: float) -> void:
	ground = ground_
	massif = massif_
	look = look_
	density = density_
	grass = Materials.shader("res://scenery/plants/grass.gdshader", {
		"low": look.low, "fresh": look.fresh, "dry": look.dry, "noise": Materials.noise()})
	var tufts := Materials.meshes("res://scenery/plants/grass.glb")
	_gather()
	var from := -RouteTerrain.RUN_IN
	var to := ground.road.length + RouteTerrain.RUN_IN * 2.0
	var x := from
	while x < to:
		for side: float in [-1.0, 1.0]:
			_jobs.append(_grass.bind(x, side, tufts))
		x += PATCH
	x = from
	while x < to:
		_jobs.append(_stones.bind(x))
		_jobs.append(_plants.bind(x))
		_jobs.append(_rocks.bind(x))
		_jobs.append(_trees.bind(x))
		x += STRETCH
	for part in 8:
		_jobs.append(_forest.bind(part))
	_results.resize(_jobs.size())
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void: _results[i] = _jobs[i].call(), _jobs.size(), -1, true, "planting")
	WorkerThreadPool.wait_for_group_task_completion(work)
	for batches: Array in _results:
		for b: Dictionary in batches:
			_show(b)
	_jobs.clear()
	_results.clear()


func _is_taken(x: float, z: float, room := 0.0) -> bool:
	for place in taken:
		if place.grow(room).has_point(Vector2(x, z)):
			return true
	return false


func _gather() -> void:
	_plant_kinds = [["dandelion", "Dandelion", 3, 46.0 * look.flowers, 1.5, 7.0, 1.25, 0.0], ["periwinkle", "Periwinkle", 3, 60.0 * look.flowers, 1.9, 9.0, 1.1, 0.5],
		["fern", "Fern", 4, 34.0 * look.ferns, 2.6, 16.0, 1.0, 0.0]]
	for kind: Array in _plant_kinds:
		_models[kind[0]] = Materials.meshes("res://scenery/plants/%s.glb" % kind[0])
		_skins[kind[0]] = Materials.scan("res://scenery/plants/%s" % kind[0], Color(1.15, 1.2, 1.0), true)
	_rock_kinds = [["grey", "Grey%d", 7, 5.0 * look.rocks, 0.35, 1.5, Color(1.32, 1.27, 1.18)], ["boulder", "Boulder", 1, 2.0 * look.rocks, 0.9, 2.6, Color(1.05, 1.08, 1.08)]]
	if look.look_name == "forest" or look.look_name == "winter":
		_rock_kinds.append(["stump", "Stump", 1, 4.0, 0.7, 1.15, Color(1.1, 1.05, 1.0)])
	elif look.look_name == "scree":
		_rock_kinds.append(["warm", "Warm%d", 6, 4.0, 0.4, 1.6, Color(1.15, 1.12, 1.08)])
		_rock_kinds.append(["cliff", "Cliff", 1, 1.0, 1.0, 1.7, Color(1.1, 1.08, 1.04)])
	for kind: Array in _rock_kinds:
		var at := "res://scenery/rocks/" + String(kind[0])
		_models[kind[0]] = Materials.meshes(at + ".glb")
		_skins[kind[0]] = Materials.scan(at, kind[6]) if look.snowed == 0.0 else Materials.frosted(at, kind[6])
	_skins.stones = Materials.scan("res://scenery/rocks/grey", Color(1.75, 1.62, 1.46) * look.trail_tint)
	_models.trees = Materials.meshes("res://scenery/trees/trees.glb")


func _show(b: Dictionary) -> void:
	var rows: PackedFloat32Array = b.rows
	if rows.is_empty():
		return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = b.mesh
	m.instance_count = rows.size() / 16
	m.buffer = rows
	var node := MultiMeshInstance3D.new()
	node.multimesh = m
	node.material_override = far_material if b.get("material") is String else b.get("material")
	node.custom_aabb = b.box
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if b.get("shadow", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_begin = b.get("begin", 0.0)
	node.visibility_range_end = b.get("end", 0.0)
	node.lod_bias = b.get("lod", 1.0)
	add_child(node)


static func _row(rows: PackedFloat32Array, t: Transform3D, a := 0.0, b := 0.0, c := 0.0) -> void:
	rows.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
		t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, a, b, c, 0.0])


func _luck(x: float, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(x), salt, ground.road.length])
	return r


func _grass(x0: float, side: float, tufts: Dictionary) -> Array:
	var r := _luck(x0, 1 if side > 0.0 else 2)
	var names := ["Lawn", "Short", "Meadow", "Tall"]
	var rows: Array[PackedFloat32Array] = []
	for k in 8:
		rows.append(PackedFloat32Array())
	var reach := 15.0 if side > 0.0 else 32.0
	var low := INF
	var high := -INF
	var count := int(PATCH * 185.0 * look.grass * density)
	for i in count:
		# Dense beside the road, thinner and larger further away.
		var f := r.randf()
		var off := 1.75 + pow(f, 1.75) * reach
		var x := x0 + r.randf() * PATCH
		var z := side * off
		var bare := ground.bare(x, z)
		var patch := ground.patch(x, z) * 0.5 + 0.5
		if look.snowed > 0.0:
			# Only a few dead stalks reach through deep snow.
			if off < 2.5 or patch < 0.46 or r.randf() > 0.16:
				continue
		elif ground.snow(x, z) > 0.25 or r.randf() < bare * 1.15 + maxf(0.42 - patch, 0.0) * 1.6 or ground.road.height(x) - ground.road.bed(x) > 0.8:
			continue
		var lie := RouteTerrain.lie(ground, x, z)
		var y := lie.y
		var lush := patch + r.randf_range(-0.2, 0.2) + clampf((off - 4.0) * 0.02, 0.0, 0.18)
		if look.snowed > 0.0:
			lush = r.randf_range(0.66, 0.9)
		var kind := 0 if lush < 0.42 else (1 if lush < 0.56 else (2 if lush < 0.74 else 3))
		var n := Vector3(-lie.x, 1.0, -lie.z).normalized()
		if n.y < 0.74:
			continue
		var size := r.randf_range(0.75, 1.3) * (1.0 + off * 0.022) * (0.6 if bare > 0.05 else 1.0)
		if side < 0.0 and _is_taken(x, z):
			# Mown, or grazed.
			kind = mini(kind, 1)
			size *= 0.7
		var basis := Basis(Quaternion(Vector3.UP, n.slerp(Vector3.UP, 0.5))) * Basis(Vector3.UP, r.randf() * TAU)
		_row(rows[kind + (4 if off > 9.0 else 0)], Transform3D(basis.scaled_local(Vector3(size, size * r.randf_range(0.8, 1.2), size)), Vector3(x, y - 0.012, z)),
			r.randf(), clampf(look.dryness + (0.5 - patch) * 0.9 + bare * 0.4 + r.randf_range(-0.12, 0.12), 0.0, 1.0), 0.0)
		low = minf(low, y)
		high = maxf(high, y)
	var box := AABB(Vector3(x0 - 0.5, low - 0.2, minf(side * 1.7, side * (reach + 2.0))), Vector3(PATCH + 1.0, high - low + 1.2, reach + 0.4))
	var out := []
	for k in 8:
		out.append({"mesh": tufts[names[k % 4]], "rows": rows[k], "material": grass, "box": box, "end": 60.0 if k < 4 else 46.0})
	return out


## Loose stones on the shoulders, small enough to drive past.
func _stones(x0: float) -> Array:
	var r := _luck(x0, 3)
	var rocks: Dictionary = _models.grey
	var out := []
	for k in 3:
		var rows := PackedFloat32Array()
		for i in int(150 * (0.6 + 0.5 * look.rocks) * (0.12 if look.snowed > 0.0 else 1.0)):
			var x := x0 + r.randf() * STRETCH
			var side := -1.0 if r.randf() < 0.55 else 1.0
			var z := side * (0.2 + absf(r.randfn(1.75, 0.75)))
			var on_road := absf(z) < 1.5
			var size := r.randf_range(0.012, 0.030) if on_road else r.randf_range(0.02, 0.055) * (2.4 if r.randf() < 0.13 else 1.0)
			if ground.road.height(x) - ground.road.bed(x) > 0.3:
				continue
			_row(rows, Transform3D(Basis(Vector3(r.randf(), r.randf(), r.randf()).normalized(), r.randf() * TAU).scaled_local(Vector3.ONE * size),
				Vector3(x, RouteTerrain.lie(ground, x, z).y + size * 0.1, z)))
		out.append({"mesh": rocks["Grey%d" % (k * 2)], "rows": rows, "material": _skins.stones, "box": _box(x0, 4.0), "end": 48.0, "lod": 0.03})
	return out


func _box(x0: float, wide: float) -> AABB:
	var low := INF
	var high := -INF
	for i in 9:
		for z: float in [-wide, 0.0, wide]:
			var y := ground.height(x0 + STRETCH * i / 8.0, z)
			low = minf(low, y)
			high = maxf(high, y)
	return AABB(Vector3(x0 - 2.0, low - 8.0, -wide - 3.0), Vector3(STRETCH + 4.0, high - low + 32.0, wide * 2.0 + 6.0))


func _plants(x0: float) -> Array:
	var r := _luck(x0, 4)
	var out := []
	for kind: Array in _plant_kinds:
		var models: Dictionary = _models[kind[0]]
		for k: int in kind[2]:
			var rows := PackedFloat32Array()
			var x := 0.0
			var z := 0.0
			for i in int(kind[3]):
				# Flowers and ferns grow in groups.
				if i % 6 == 0:
					x = x0 + r.randf() * STRETCH
					z = (-1.0 if r.randf() < 0.6 else 1.0) * (RouteGround.HALF + kind[4] * r.randf() + pow(r.randf(), 2.0) * kind[5])
				var px := x + r.randfn(0.0, 0.42)
				var pz := z + r.randfn(0.0, 0.42)
				if _is_taken(px, pz) or ground.bare(px, pz) > 0.3 or ground.snow(px, pz) > 0.3 or ground.road.height(px) - ground.road.bed(px) > 0.3:
					continue
				var size: float = kind[6] * r.randf_range(0.7, 1.25)
				_row(rows, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled_local(Vector3.ONE * size), Vector3(px, RouteTerrain.lie(ground, px, pz).y, pz)))
			out.append({"mesh": models["%s%d" % [kind[1], k]], "rows": rows, "material": _skins[kind[0]], "box": _box(x0, 20.0), "end": 42.0, "lod": 0.4, "shadow": kind[0] == "fern"})
	return out


func _rocks(x0: float) -> Array:
	var r := _luck(x0, 5)
	var out := []
	for kind: Array in _rock_kinds:
		var models: Dictionary = _models[kind[0]]
		for k: int in kind[2]:
			var rows := PackedFloat32Array()
			for i in int(ceilf(kind[3])):
				var x := x0 + r.randf() * STRETCH
				var side := -1.0 if r.randf() < 0.72 else 1.0
				var size := lerpf(kind[4], kind[5], pow(r.randf(), 2.2))
				var z := side * (RouteGround.HALF + 0.75 + size * 0.75 + pow(r.randf(), 1.6) * 24.0)
				# Nothing tall between the camera and the truck.
				if side > 0.0:
					size = minf(size, 0.55 + maxf(z - 20.0, 0.0) * 0.1)
				if kind[0] == "cliff":
					z = -r.randf_range(24.0, 40.0)
				if _is_taken(x, z, size):
					continue
				var n := ground.normal(x, z, 0.8) if kind[0] != "stump" else Vector3.UP
				var basis := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, r.randf() * TAU)
				_row(rows, Transform3D(basis.scaled_local(Vector3(size, size * r.randf_range(0.8, 1.25), size)), Vector3(x, ground.height(x, z) - size * 0.13, z)))
			out.append({"mesh": models[kind[1] % k if "%" in kind[1] else kind[1]], "rows": rows, "material": _skins[kind[0]], "box": _box(x0, 28.0), "shadow": true, "end": 150.0, "lod": 0.7})
	return out


## Trees near the road, in full; the same ones turn into pictures further off.
func _trees(x0: float) -> Array:
	var r := _luck(x0, 6)
	var near_ := {}
	var far := PackedFloat32Array()
	var back_rows := PackedFloat32Array()
	for name: String in TREES:
		near_[name] = PackedFloat32Array()
	near_["Snag"] = PackedFloat32Array()
	var placed: Array[Vector3] = []
	for i in int(120 * look.trees) + int(6 * look.snags):
		var x := x0 + r.randf() * STRETCH
		var back := r.randf() < 0.74
		var z := -(6.4 + pow(r.randf(), 1.15) * 62.0) if back else 31.0 + r.randf() * 38.0
		if look.look_name != "forest" and ground.patch(x * 0.12, z * 0.12) < 0.02 + (0.2 if z > -13.0 else 0.0):
			continue
		var kind := r.randi_range(0, 3)
		if z > -11.0 and back:
			kind = 2 if r.randf() < 0.7 else 1
		elif kind == 3 and look.look_name != "forest":
			kind = 0
		var size := r.randf_range(0.72, 1.18)
		var room: float = [2.1, 1.8, 0.9, 1.7][kind] * size
		var free := true
		for p in placed:
			if Vector2(p.x - x, p.y - z).length() < (p.z + room) * 0.72:
				free = false
				break
		if not free or _is_taken(x, z, room) or ground.normal(x, z, 1.0).y < 0.72:
			continue
		placed.append(Vector3(x, z, room))
		var at := Vector3(x, ground.height(x, z) - 0.06, z)
		var basis := (Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randfn(0.0, 0.018))).scaled_local(Vector3(size, size * r.randf_range(0.92, 1.1), size))
		if r.randf() < 0.05 * look.snags:
			_row(near_["Snag"], Transform3D(basis, at))
			continue
		# From a distance no one can tell a picture from the real tree.
		if z < -DEEP or z > DEEP:
			_far(back_rows, at, kind, size, r)
			continue
		_row(near_[TREES[kind]], Transform3D(basis, at))
		_far(far, at, kind, size, r)
	var out := []
	var models: Dictionary = _models.trees
	for name: String in near_:
		out.append({"mesh": models[name], "rows": near_[name], "box": _box(x0, DEEP), "shadow": true, "end": 80.0})
	out.append({"mesh": _card(), "rows": far, "material": "far", "box": _box(x0, DEEP), "begin": 80.0})
	out.append({"mesh": _card(), "rows": back_rows, "material": "far", "box": _box(x0, 72.0)})
	return out


static func _far(rows: PackedFloat32Array, at: Vector3, kind: int, size: float, r: RandomNumberGenerator) -> void:
	var wide: float = FAR_CELL[kind] * size
	_row(rows, Transform3D(Basis.from_scale(Vector3(wide, wide, wide)), at), kind, r.randi_range(0, 1), r.randf())


static var _quad: ArrayMesh


## One cell: 1 wide, 2 tall, with the ground 3 % above its lower edge.
static func _card() -> ArrayMesh:
	return _quad


static func _make_card() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, -0.06, 0), Vector3(0.5, -0.06, 0), Vector3(0.5, 1.94, 0), Vector3(-0.5, 1.94, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	_quad = ArrayMesh.new()
	_quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Woods on the hills between the meadows and the peaks.
func _forest(part: int) -> Array:
	var r := _luck(part, 7)
	var rows := PackedFloat32Array()
	var wood := FastNoiseLite.new()
	wood.seed = int(ground.road.length)
	wood.frequency = 0.0042
	wood.fractal_octaves = 3
	var low := Vector3.INF
	var high := -Vector3.INF
	var arc := TAU / 8.0
	var middle := massif.middle
	for i in 2600:
		var a := (part + r.randf()) * arc
		var d := 80.0 + pow(r.randf(), 0.72) * 780.0
		var x := middle + cos(a) * (d + massif.middle)
		var z := sin(a) * d
		if massif.away(x, z) < 72.0 or wood.get_noise_2d(x, z) < 0.10 - 0.34 * look.trees:
			continue
		var y := massif.height(x, z)
		if absf(massif.height(x + 6.0, z) - y) + absf(massif.height(x, z + 6.0) - y) > 7.5:
			continue
		var kind: int = [0, 0, 1, 3][r.randi_range(0, 3)]
		var at := Vector3(x, y - 0.3, z)
		_far(rows, at, kind, r.randf_range(0.8, 1.35), r)
		low = low.min(at)
		high = high.max(at)
	return [{"mesh": _card(), "rows": rows, "material": "far", "box": AABB(low - Vector3(8, 4, 8), high - low + Vector3(16, 34, 16))}]
