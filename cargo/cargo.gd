class_name Cargo
extends Node3D
## Loose freight: puts it in the bed, and notices when a piece has left the truck.

signal dropped(item: int, body: RigidBody3D)

const WHEEL_R := 0.32
const WHEEL_H := 0.2
const CHURN_R := 0.19
const CHURN_H := 0.62
const GRACE := 0.55

var manifest: Manifest
var items: Array[RigidBody3D] = []
var truck: Truck
var counting := false

var _away := PackedFloat32Array()


## What can be loaded: cheese stacks as (x, z, how many), and churns as (x, z, on how many cheeses).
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
}


static func radius(kind: String) -> float:
	return WHEEL_R if kind == "cheese" else CHURN_R


static func tall(kind: String) -> float:
	return WHEEL_H if kind == "cheese" else CHURN_H


## Every piece of a load as (kind, middle), in the truck's own space.
static func plan(kind := "dairy") -> Array:
	var y := Truck.BED.position.y
	var load_ := []
	for stack: Array in LOADS[kind].cheese:
		for k: int in stack[2]:
			load_.append(["cheese", Vector3(stack[0] + 0.015 * k, y + WHEEL_H * (k + 0.5) + 0.004 * k, stack[1])])
	for at: Array in LOADS[kind].churn:
		load_.append(["churn", Vector3(at[0], y + CHURN_H * 0.5 + 0.005 + (0.0 if at.size() < 3 else at[2] * (WHEEL_H + 0.004)), at[1])])
	return load_


func stow(truck_: Truck, make_view: Callable, kind := "dairy") -> void:
	truck = truck_
	for entry: Array in plan(kind):
		var body := RigidBody3D.new()
		var cheese: bool = entry[0] == "cheese"
		var shape := CylinderShape3D.new()
		shape.radius = WHEEL_R if cheese else CHURN_R
		shape.height = WHEEL_H if cheese else CHURN_H
		shape.margin = 0.012
		var holder := CollisionShape3D.new()
		holder.shape = shape
		body.add_child(holder)
		body.mass = 38.0 if cheese else 30.0
		body.collision_layer = 4
		body.collision_mask = 1 | 2 | 4
		body.continuous_cd = true
		body.physics_material_override = PhysicsMaterial.new()
		body.physics_material_override.friction = 0.7 if cheese else 0.5
		body.physics_material_override.bounce = 0.12
		body.angular_damp = 0.3
		body.contact_monitor = true
		body.max_contacts_reported = 2
		body.set_meta("kind", entry[0])
		var view: Node3D = make_view.call(entry[0], items.size())
		if view:
			body.add_child(view)
		add_child(body)
		body.global_transform = truck.global_transform * Transform3D(Basis(Vector3.UP, items.size() * 1.3), entry[1])
		items.append(body)
	manifest = Manifest.new(items.size())
	_away.resize(items.size())


func _physics_process(dt: float) -> void:
	if not counting:
		return
	var home := truck.global_transform.affine_inverse()
	# A little room above the rails, since a bouncing load may still come back down.
	var room := Truck.BED.grow(0.12)
	room.size.y += 1.4
	for i in items.size():
		var body := items[i]
		if _away[i] < 0.0:
			if body.global_position.x < truck.global_position.x - 90.0:
				body.freeze = true
			continue
		_away[i] = 0.0 if room.has_point(home * body.global_position) else _away[i] + dt
		if _away[i] > GRACE:
			_away[i] = -1.0
			manifest.drop(i)
			dropped.emit(i, body)
