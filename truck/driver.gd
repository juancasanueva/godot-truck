class_name Driver
extends Node3D
## The man at the wheel. The model shows him driving; here he gets a chest, arms and a head that move,
## and opinions about what happens to his load.

const HIP := Vector3(1.24, 1.36, 0.50)
const HEAD := Vector3(1.32, 1.84, 0.50)
## Joints of the arms as the model holds them, the near arm first.
const SHOULDERS := [Vector3(1.27, 1.71, 0.705), Vector3(1.27, 1.71, 0.295)]
const ELBOWS := [Vector3(1.43, 1.50, 0.755), Vector3(1.43, 1.50, 0.245)]
const HANDS := [Vector3(1.837, 1.50, 0.705), Vector3(1.87, 1.521, 0.295)]
## Where the hand rests on the brow, seen from the neck.
const BROW := Vector3(0.14, 0.145, 0.05)

enum {SEAT, CHEST, UPPER, FORE = 4}

## Middles of the pieces in the model that belong to him, and what each of them is.
const PIECES := [[Vector3(1.245, 1.57, 0.50), CHEST, 0], [Vector3(1.505, 1.61, 0.725), UPPER, 0], [Vector3(1.52, 1.61, 0.275), UPPER, 1],
	[Vector3(1.815, 1.505, 0.70), FORE, 0], [Vector3(1.85, 1.525, 0.30), FORE, 1]]

## Seconds in which that many losses are a disaster.
const MEMORY := 4.0
const DISASTER := 3

static var _body: ArrayMesh
static var _found := []

var truck: Truck
var head := Node3D.new()
## How many points of the model each of his pieces has.
var parts := []

var _bones := Skeleton3D.new()
var _nod := Vector2.ZERO
var _nod_speed := Vector2.ZERO
var _last := Vector3.ZERO
var _hands := [HANDS[0], HANDS[1]]
## Seconds since each thing he reacts to; what is not in here did not happen.
var _since := {}
var _brace := 0.0
var _losses := []
var _time := 0.0
var _idle := 4.0
var _aim := 0.0
var _gaze := Vector2.ZERO


func dress(models: Dictionary, truck_: Truck) -> void:
	truck = truck_
	if _body == null:
		_body = _jointed(models["Crew"])
	parts = _found
	add_child(_bones)
	for at: Vector3 in [Vector3.ZERO, HIP, SHOULDERS[0], SHOULDERS[1], ELBOWS[0], ELBOWS[1]]:
		var bone := _bones.add_bone("b%d" % _bones.get_bone_count())
		_bones.set_bone_rest(bone, Transform3D(Basis.IDENTITY, at))
	_bones.reset_bone_poses()
	var man := MeshInstance3D.new()
	man.mesh = _body
	man.material_override = Materials.skin("res://truck/skin/Crew")
	man.extra_cull_margin = 0.6
	_bones.add_child(man)
	man.skin = _bones.create_skin_from_rest_transforms()
	man.skeleton = NodePath("..")
	add_child(head)
	head.position = HEAD
	var face_ := MeshInstance3D.new()
	face_.mesh = models["Head"]
	face_.material_override = Materials.skin("res://truck/skin/Head")
	face_.position = -HEAD
	head.add_child(face_)


## The model with the weights that tie every point to a joint. What is not him stays with the seat.
static func _jointed(mesh: Mesh) -> ArrayMesh:
	var all := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
	var faces: PackedInt32Array = all[Mesh.ARRAY_INDEX]
	var piece := _pieces(points, faces)
	var boxes := {}
	for i in points.size():
		boxes[piece[i]] = boxes[piece[i]].expand(points[i]) if boxes.has(piece[i]) else AABB(points[i], Vector3.ZERO)
	var kind := {}
	_found = PIECES.map(func(_p: Array) -> int: return 0)
	for root: int in boxes:
		for k in PIECES.size():
			if (boxes[root] as AABB).get_center().distance_to(PIECES[k][0]) < 0.03:
				kind[root] = k
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in points.size():
		var k: int = kind.get(piece[i], -1)
		if k < 0:
			bones.append_array([SEAT, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
			continue
		_found[k] += 1
		var side: int = PIECES[k][2]
		if PIECES[k][1] == UPPER:
			var along: float = (points[i] - ELBOWS[side]).dot((HANDS[side] - SHOULDERS[side]).normalized())
			var low := smoothstep(-0.05, 0.05, along)
			bones.append_array([UPPER + side, FORE + side, 0, 0])
			weights.append_array([1.0 - low, low, 0.0, 0.0])
		else:
			bones.append_array([CHEST if PIECES[k][1] == CHEST else FORE + side, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return made


## For every point the piece it belongs to, that is, the first point it hangs together with.
static func _pieces(points: PackedVector3Array, faces: PackedInt32Array) -> PackedInt32Array:
	var root := PackedInt32Array()
	root.resize(points.size())
	var known := {}
	for i in points.size():
		var key := Vector3i((points[i] * 20000.0).round())
		if not known.has(key):
			known[key] = i
		root[i] = known[key]
	for k in range(0, faces.size(), 3):
		var a := _root(root, faces[k])
		for j: int in [1, 2]:
			var b := _root(root, faces[k + j])
			root[b] = a
	for i in points.size():
		root[i] = _root(root, i)
	return root


static func _root(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		i = root[i]
	return i


## Where elbow and hand go when a hand reaches for something, with the elbow towards the pole.
static func bend(side: int, shoulder: Vector3, goal: Vector3, pole: Vector3) -> Array:
	var a: float = SHOULDERS[side].distance_to(ELBOWS[side])
	var b: float = ELBOWS[side].distance_to(HANDS[side])
	var far := clampf(shoulder.distance_to(goal), absf(a - b) + 0.01, a + b - 0.002)
	var way := shoulder.direction_to(goal)
	var out := pole.slide(way).normalized()
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	return [shoulder + way * a * c + out * a * sqrt(1.0 - c * c), shoulder + way * far]


## The hand, seen from the truck.
func hand(side: int) -> Vector3:
	return _hands[side]


## Where a hand goes to hold his head, seen from the truck.
func face() -> Vector3:
	return head.transform * BROW


## Something happens: "thump", "lost", "glad" or "sorry".
func react(what: String, force := 1.0) -> void:
	match what:
		"thump":
			_brace = maxf(_brace, force)
		"lost":
			_losses = _losses.filter(func(at: float) -> bool: return _time - at < MEMORY)
			_losses.append(_time)
			if _losses.size() >= DISASTER:
				if _since.get("despair", INF) > 2.0:
					_since.despair = 0.0
			elif _since.get("glance", INF) > 0.9:
				_since.glance = 0.0
		"glad", "sorry":
			_since.erase("glance")
			_since[what] = 0.0


## Forgets everything, as at the start of a run.
func calm() -> void:
	_since.clear()
	_losses.clear()
	_brace = 0.0


## His head and chest lag behind the cab like weights on springs.
func _physics_process(dt: float) -> void:
	if truck == null:
		return
	var push := (truck.linear_velocity - _last) / maxf(dt, 0.0001)
	_last = truck.linear_velocity
	var local := truck.global_basis.inverse() * push
	var pull := Vector2(clampf(local.x, -30.0, 30.0) * 0.55, clampf(local.y, -40.0, 40.0) * 0.012)
	_nod_speed += (-_nod * 190.0 - _nod_speed * 15.0 + pull) * dt
	_nod += _nod_speed * dt


## Comes up within `rise` seconds after `from`, and goes again after `to`.
func _wave(what: String, from: float, rise: float, to: float, fall: float) -> float:
	var age: float = _since.get(what, INF)
	if age == INF:
		return 0.0
	return smoothstep(from, from + rise, age) * (1.0 - smoothstep(to, to + fall, age))


func _process(dt: float) -> void:
	if truck == null:
		return
	_time += dt
	for what: String in _since:
		_since[what] += dt
	_brace = maxf(_brace - dt * 2.4, 0.0)
	var back := maxf(_wave("glance", 0.0, 0.24, 0.85, 0.40), _wave("despair", 0.0, 0.24, 0.62, 0.30))
	var bad := _wave("despair", 0.62, 0.35, 2.3, 0.45)
	var glad := _wave("glad", 0.25, 0.40, 4.2, 0.60)
	var sorry := _wave("sorry", 0.30, 0.80, INF, 1.0)
	# On a quiet road he looks about a little.
	_idle -= dt
	if _idle < 0.0:
		_idle = randf_range(1.2, 6.0)
		_aim = 0.0 if absf(_aim) > 0.1 else randf_range(-0.45, 0.30)
	var brace := _brace * _brace
	var look := Vector2(_aim, 0.0)
	look = look.lerp(Vector2(-2.05, -0.10), back)
	look = look.lerp(Vector2(sin(_time * 8.0) * 0.26, -0.30), bad)
	look = look.lerp(Vector2(-1.25, 0.05), glad)
	look = look.lerp(Vector2(-0.12 + sin(_time * 1.7) * 0.10, -0.55), sorry)
	_gaze = _gaze.lerp(look, 1.0 - exp(-dt * 16.0))
	var lean := clampf(_nod.x * 0.45, -0.16, 0.10) + sin(_time * 1.5) * 0.006 - 0.16 * brace - 0.10 * bad - 0.50 * sorry
	var chest := Transform3D(Basis(Vector3.UP, -0.42 * back - 0.15 * glad) * Basis(Vector3.BACK, lean), HIP) * Transform3D(Basis.IDENTITY, -HIP)
	head.position = chest * HEAD - Vector3(0.0, clampf(_nod.y * 4.0, -0.02, 0.03) + 0.05 * brace, 0.0)
	head.basis = Basis(Vector3.UP, _gaze.x) * Basis(Vector3.BACK, _gaze.y + clampf(_nod.x, -0.35, 0.35) - 0.20 * brace)
	_bones.set_bone_pose_position(CHEST, chest * HIP)
	_bones.set_bone_pose_rotation(CHEST, chest.basis.get_rotation_quaternion())
	for side in 2:
		var goal: Vector3 = HANDS[side]
		var pole: Vector3 = ELBOWS[side] - SHOULDERS[side].lerp(HANDS[side], 0.45)
		if side == 0:
			goal = goal.lerp(face(), bad)
			goal = goal.lerp(Vector3(1.66 + sin(_time * 11.0) * 0.07, 1.99, 0.80), glad)
			pole = pole.lerp(Vector3(0.25, -0.35, 0.22), maxf(bad, glad))
		_reach(side, chest * SHOULDERS[side], goal, pole)


func _reach(side: int, shoulder: Vector3, goal: Vector3, pole: Vector3) -> void:
	var joints := bend(side, shoulder, goal, pole)
	_hands[side] = joints[1]
	_bones.set_bone_pose_position(UPPER + side, shoulder)
	_bones.set_bone_pose_rotation(UPPER + side, Quaternion(SHOULDERS[side].direction_to(ELBOWS[side]), shoulder.direction_to(joints[0])))
	_bones.set_bone_pose_position(FORE + side, joints[0])
	_bones.set_bone_pose_rotation(FORE + side, Quaternion(ELBOWS[side].direction_to(HANDS[side]), (joints[0] as Vector3).direction_to(joints[1])))
