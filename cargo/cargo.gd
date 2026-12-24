class_name Cargo
extends Node3D
## Loose freight: puts it in the bed, and notices when a piece has left the truck.

signal dropped(item: int, body: RigidBody3D)
signal broke(item: int, body: RigidBody3D)

## Round freight has a radius and a height, the rest a size (long, high, wide). "breaks" is the knock in
## m/s that ruins the contents of a common piece; the weakest takes a seventh less, the strongest half as much again.
const KINDS := {
	"cheese": {"r": 0.32, "tall": 0.2, "mass": 38.0, "friction": 0.7},
	"churn": {"r": 0.19, "tall": 0.62, "mass": 30.0, "friction": 0.5},
	"crate": {"size": Vector3(0.60, 0.27, 0.40), "mass": 17.0, "friction": 0.8, "breaks": 3.3},
	"goat": {"size": Goat.SIZE},
}
const GRACE := 0.55
## A knock is the speed a piece loses or gains within this many seconds.
const BLINK := 0.04

var manifest: Manifest
var items: Array[RigidBody3D] = []
## Those of the items that are alive.
var herd: Array[Goat] = []
var truck: Truck
var counting := false
## How hard every piece is being knocked right now, in m/s.
var knocks := PackedFloat32Array()

var _away := PackedFloat32Array()
var _before := PackedVector3Array()
var _limits := PackedFloat32Array()


## What can be loaded, by kind. Cheese stacks are (x, z, how many), churns (x, z, on how many cheeses),
## crates (x, z, how many on top of each other), goats (x, z, facing back).
const LOADS := {
	# Ten wheels in leaning stacks and four churns behind them.
	"dairy": {"cheese": [[0.30, -0.42, 3], [0.30, 0.42, 3], [-0.40, -0.44, 2], [-0.40, 0.40, 2]],
		"churn": [[-1.02, -0.5], [-1.04, 0.42], [-1.52, -0.3], [-1.54, 0.5]]},
	# Churns only: tall, light and quick to topple.
	"churns": {"cheese": [], "churn": [[0.36, -0.62], [0.34, 0.0], [0.36, 0.62], [-0.16, -0.60], [-0.18, 0.02], [-0.16, 0.62],
		[-0.68, -0.62], [-0.70, 0.0], [-0.68, 0.60], [-1.20, -0.60], [-1.22, 0.02], [-1.20, 0.62]]},
	# A feast: churns balanced on top of the cheese.
	"feast": {"cheese": [[0.30, -0.42, 2], [0.30, 0.42, 2], [-0.40, -0.44, 2], [-0.40, 0.40, 2]],
		"churn": [[0.32, -0.42, 2], [0.32, 0.42, 2], [-0.38, -0.44, 2], [-0.38, 0.40, 2], [-1.04, -0.5], [-1.06, 0.42]]},
	# Market day: every stack stands well above the sides.
	"market": {"cheese": [[0.30, -0.42, 5], [0.30, 0.42, 5], [-0.40, -0.44, 4], [-0.40, 0.40, 4]],
		"churn": []},
	# Eggs only, stacked where the headboard holds them.
	"eggs": {"crate": [[0.32, -0.66, 3], [0.32, 0.0, 3], [0.32, 0.66, 3], [-0.36, -0.66, 1], [-0.36, 0.0, 1], [-0.36, 0.66, 1]]},
	# From farm to farm: milk behind, eggs in front.
	"farm": {"crate": [[0.32, -0.66, 3], [0.32, 0.0, 2], [0.32, 0.66, 3]],
		"churn": [[-0.32, -0.5], [-0.34, 0.42], [-0.82, -0.3], [-0.84, 0.5]]},
	"goats": {"goat": [[0.22, -0.62, 0], [0.24, 0.0, 1], [0.20, 0.62, 0], [-0.56, -0.36, 1], [-0.58, 0.36, 0],
		[-1.35, -0.62, 1], [-1.36, 0.0, 0], [-1.34, 0.62, 1], [-2.12, -0.36, 0], [-2.10, 0.36, 1]]},
	# A bit of everything, and the goats have no respect for the cheese.
	"ark": {"cheese": [[0.30, -0.42, 3], [0.30, 0.42, 3]], "churn": [[-2.24, -0.5], [-2.24, 0.0], [-2.24, 0.5]],
		"goat": [[-0.55, -0.5, 0], [-0.55, 0.5, 1], [-1.40, -0.55, 1], [-1.38, 0.05, 0], [-1.40, 0.62, 1]]},
}


static func tall(kind: String) -> float:
	return KINDS[kind].tall if KINDS[kind].has("r") else KINDS[kind].size.y


## Half the room a piece takes, along the truck and across it.
static func reach(kind: String) -> Vector2:
	var k: Dictionary = KINDS[kind]
	return Vector2(k.r, k.r) if k.has("r") else Vector2(k.size.x, k.size.z) * 0.5


## Every piece of a load as (kind, middle, turn), in the truck's own space.
static func plan(kind := "dairy") -> Array:
	var y := Truck.BED.position.y
	var load_ := []
	for stack: Array in LOADS[kind].get("cheese", []):
		for k: int in stack[2]:
			load_.append(["cheese", Vector3(stack[0] + 0.015 * k, y + tall("cheese") * (k + 0.5) + 0.004 * k, stack[1]), load_.size() * 1.3])
	for stack: Array in LOADS[kind].get("crate", []):
		for k: int in stack[2]:
			load_.append(["crate", Vector3(stack[0], y + tall("crate") * (k + 0.5) + 0.004 * k, stack[1]), 0.0])
	for at: Array in LOADS[kind].get("churn", []):
		load_.append(["churn", Vector3(at[0], y + tall("churn") * 0.5 + 0.005 + (0.0 if at.size() < 3 else at[2] * (tall("cheese") + 0.004)), at[1]), load_.size() * 1.3])
	for at: Array in LOADS[kind].get("goat", []):
		load_.append(["goat", Vector3(at[0], y + tall("goat") * 0.5 + 0.01, at[1]), at[2] * PI])
	return load_


func stow(truck_: Truck, make_view: Callable, kind := "dairy") -> void:
	truck = truck_
	for entry: Array in plan(kind):
		var body := Goat.new(truck, herd) if entry[0] == "goat" else _piece(KINDS[entry[0]])
		body.set_meta("kind", entry[0])
		var view: Node3D = make_view.call(entry[0], items.size())
		if view:
			body.add_child(view)
		add_child(body)
		body.global_transform = truck.global_transform * Transform3D(Basis(Vector3.UP, entry[2]), entry[1])
		items.append(body)
		_limits.append(KINDS[entry[0]].get("breaks", INF) * (0.85 + 0.75 * fposmod(items.size() * 0.618, 1.0)))
	manifest = Manifest.new(items.size())
	_away.resize(items.size())
	knocks.resize(items.size())
	_before.resize(items.size())


func _piece(k: Dictionary) -> RigidBody3D:
	var body := RigidBody3D.new()
	var shape: Shape3D
	if k.has("r"):
		shape = CylinderShape3D.new()
		shape.radius = k.r
		shape.height = k.tall
	else:
		shape = BoxShape3D.new()
		shape.size = k.size
	shape.margin = 0.012
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	body.mass = k.mass
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4 | 8
	body.continuous_cd = true
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = k.friction
	body.physics_material_override.bounce = 0.12
	body.angular_damp = 0.3
	body.contact_monitor = true
	body.max_contacts_reported = 2
	return body


func _physics_process(dt: float) -> void:
	_feel(dt)
	if not counting:
		return
	var home := truck.global_transform.affine_inverse()
	# A little room above the rails, since a bouncing load may still come back down.
	var room := Truck.BED.grow(0.12)
	room.size.y += 1.4
	for i in items.size():
		var body := items[i]
		if knocks[i] > _limits[i]:
			_limits[i] = INF
			var fresh := not manifest.fell(i)
			manifest.spoil(i)
			broke.emit(i, body)
			if not fresh:
				continue
		if _away[i] < 0.0:
			if body.global_position.x < truck.global_position.x - 90.0:
				body.freeze = true
			continue
		_away[i] = 0.0 if room.has_point(home * body.global_position) else _away[i] + dt
		if _away[i] > GRACE:
			_away[i] = -1.0
			if not manifest.fell(i):
				manifest.drop(i)
				dropped.emit(i, body)


## How fast every piece moves compared with a blink ago.
func _feel(dt: float) -> void:
	var follow := 1.0 - exp(-dt / BLINK)
	for i in items.size():
		var going := items[i].linear_velocity
		_before[i] += (going - _before[i]) * follow
		knocks[i] = going.distance_to(_before[i])
		if items[i] is Goat:
			(items[i] as Goat).startle(knocks[i], dt)
