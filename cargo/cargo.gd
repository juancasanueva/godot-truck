class_name Cargo
extends Node3D
## Loose freight: puts it in the bed, and notices when a piece has left the truck.

signal dropped(item: int, body: RigidBody3D)
signal broke(item: int, body: RigidBody3D)
## A hard landing has thrown the load up.
signal tossed
## Another ten litres of milk are gone.
signal poured(unit: int)

## Round freight has a radius and a height, the rest a size (long, high, wide); a log is round and lies
## along the truck. "breaks" is the knock in
## m/s that ruins the contents of a common piece; the weakest takes a seventh less, the strongest half as much again.
const KINDS := {
	"cheese": {"r": 0.32, "tall": 0.2, "mass": 38.0, "friction": 0.7},
	"churn": {"r": 0.19, "tall": 0.62, "mass": 30.0, "friction": 0.5},
	"crate": {"size": Vector3(0.60, 0.27, 0.40), "mass": 17.0, "friction": 0.8, "breaks": 3.3},
	"goat": {"size": Goat.SIZE},
	"log": {"size": Vector3(5.0, 0.31, 0.31), "mass": 70.0, "friction": 0.54, "lies": true},
}
## What they are called on paper.
const NAMES := {"cheese": "Cheese wheels", "churn": "Milk churns", "crate": "Crates of eggs", "goat": "Goats", "log": "Logs"}
const GRACE := 0.55
## Bark bites into the planks and slows a sliding log, by this much of its speed every second. No two are
## equally rough, so that they go one after the other.
const BITE := 4.0
const HOLD := 2.0
## In the air the load is kept to the bed by this much, in m/s² and as a share of its own speed every
## second, and for a moment after the landing. Otherwise no flight would end well, however it was driven.
const CLING := 2.5
const CLING_DRAG := 2.0
const SETTLE := 0.35
## A landing harder than CRASH, in m/s, presses the springs to their stops and throws the load up: by TOSS for
## every m/s over SAFE, and TOSS_MOST at most. For LOOSE seconds nothing holds it then.
const CRASH := 4.2
const SAFE := 3.2
const TOSS := 2.0
const TOSS_MOST := 5.0
## How much of that goes sideways, from one side to the other.
const ASIDE := 1.5
const LOOSE := 0.7
const UNLIKE := 0.12
## A knock is the speed a piece loses or gains within this many seconds.
const BLINK := 0.04

var manifest: Manifest
var items: Array[RigidBody3D] = []
## Those of the items that are alive.
var herd: Array[Goat] = []
## The vat, if the load is milk.
var milk: Milk
var truck: Truck
var counting := false
## How hard every piece is being knocked right now, in m/s.
var knocks := PackedFloat32Array()

var _aloft := 0.0
var _loose := 0.0
var _away := PackedFloat32Array()
var _before := PackedVector3Array()
var _limits := PackedFloat32Array()
## Where along the truck every piece was loaded.
var _loaded := PackedFloat32Array()


## What can be loaded, by kind. Cheese stacks are (x, z, how many), churns (x, z, on how many cheeses),
## crates (x, z, how many on top of each other), goats (x, z, facing back), logs (x, z, layer). Milk comes
## in a vat of its own.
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
	# Eleven logs in two layers against the headboard. They only fit with the tailgate down.
	"timber": {"open": true, "log": [[-1.88, -0.80, 0], [-1.92, -0.48, 0], [-1.86, -0.16, 0], [-1.90, 0.16, 0], [-1.94, 0.48, 0], [-1.87, 0.80, 0],
		[-1.91, -0.64, 1], [-1.86, -0.32, 1], [-1.95, 0.0, 1], [-1.88, 0.32, 1], [-1.90, 0.64, 1]]},
	"milk": {"vat": true},
	# On the way home nothing is left but one passenger, who would not get off.
	"stowaway": {"goat": [[-0.9, 0.1, 0]]},
}
## Milk is counted in tens of litres, and each of them pays this much.
const SCOOP := 10
const SCOOP_PAYS := 15
## How much higher every further layer of logs lies, in the hollows of the one below.
const LAYER := 0.268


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
	for at: Array in LOADS[kind].get("log", []):
		load_.append(["log", Vector3(at[0], y + tall("log") * 0.5 + 0.004 + at[2] * LAYER, at[1]), load_.size() * 2.4])
	return load_


func stow(truck_: Truck, make_view: Callable, kind := "dairy") -> void:
	truck = truck_
	if LOADS[kind].get("open", false):
		truck.open_back()
	for entry: Array in plan(kind):
		var body := Goat.new(truck, herd) if entry[0] == "goat" else _piece(KINDS[entry[0]])
		body.set_meta("kind", entry[0])
		var view: Node3D = make_view.call(entry[0], items.size())
		if view:
			body.add_child(view)
		if entry[0] == "log":
			body.physics_material_override.friction += UNLIKE * (fposmod(items.size() * 0.618, 1.0) - 0.5)
		add_child(body)
		body.global_transform = truck.global_transform * Transform3D(Basis(Vector3.RIGHT if entry[0] == "log" else Vector3.UP, entry[2]), entry[1])
		items.append(body)
		_loaded.append(entry[1].x)
		_limits.append(KINDS[entry[0]].get("breaks", INF) * (0.85 + 0.75 * fposmod(items.size() * 0.618, 1.0)))
	manifest = Manifest.new(items.size())
	if LOADS[kind].has("vat"):
		milk = Milk.new()
		milk.position = Milk.SPOT
		var vat: Node3D = make_view.call("milk", 0)
		if vat:
			milk.add_child(vat)
		truck.add_child(milk)
		manifest = Manifest.new(int(Milk.FULL) / SCOOP, SCOOP, SCOOP_PAYS)
	truck.thumped.connect(_crash)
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
	elif k.has("lies"):
		shape = CylinderShape3D.new()
		shape.radius = k.size.y * 0.5
		shape.height = k.size.x
	else:
		shape = BoxShape3D.new()
		shape.size = k.size
	shape.margin = 0.012
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.rotation.z = PI * 0.5 if k.has("lies") else 0.0
	body.add_child(holder)
	body.mass = k.mass
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4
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
	if milk:
		milk.ride(truck, dt)
	if not counting:
		return
	while milk and manifest.aboard() > 0 and milk.litres <= (manifest.aboard() - 1) * SCOOP:
		var unit := manifest.lost()
		manifest.drop(unit)
		poured.emit(unit)
	_bite()
	_cling(dt)
	var home := truck.global_transform.affine_inverse()
	# A little room above the rails, since a bouncing load may still come back down.
	var room := Truck.BED.grow(0.12)
	room.size.y += 1.4
	if truck.open:
		room = room.expand(room.position + Vector3.LEFT * Truck.FLAP * 0.7)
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


## Throws up what is on the bed when the truck lands too hard, every piece a little differently.
func _crash(_force: float) -> void:
	if not counting or truck.hit < CRASH:
		return
	_loose = LOOSE
	tossed.emit()
	var toss := minf((truck.hit - SAFE) * TOSS, TOSS_MOST)
	if milk:
		milk.crash(toss)
	for i in items.size():
		if _away[i] != 0.0:
			continue
		var luck := fposmod((i + 1) * 0.618 + truck.hit * 7.0, 1.0)
		var aside := fposmod(luck * 5.0, 1.0) - 0.5
		items[i].linear_velocity += truck.global_basis.y * toss * (0.6 + 0.6 * luck) + Vector3.BACK * toss * ASIDE * aside


## Keeps the load together in the air.
func _cling(dt: float) -> void:
	_aloft = SETTLE if truck.airborne > 0.0 else maxf(_aloft - dt, 0.0)
	_loose = maxf(_loose - dt, 0.0)
	if _aloft == 0.0 or _loose > 0.0:
		return
	var share := _aloft / SETTLE
	var up := truck.global_basis.y
	for i in items.size():
		# A goat that has made up its mind is not held back.
		if _away[i] != 0.0 or (items[i] is Goat and (items[i] as Goat).state != Goat.RIDING):
			continue
		var at := items[i].global_position - truck.global_position
		var bed := truck.linear_velocity + truck.angular_velocity.cross(at - truck.global_basis * truck.center_of_mass)
		var pull := -(up * CLING + (items[i].linear_velocity - bed) * CLING_DRAG) * items[i].mass * share
		items[i].apply_central_force(pull)
		truck.apply_force(-pull, at)


## Logs that lie on the bed or on each other do not slide freely.
func _bite() -> void:
	var along := truck.global_basis.x
	for i in items.size():
		if _away[i] != 0.0 or items[i].get_meta("kind") != "log" or items[i].get_contact_count() == 0:
			continue
		var at := items[i].global_position - truck.global_position
		var bed := truck.linear_velocity + truck.angular_velocity.cross(at - truck.global_basis * truck.center_of_mass)
		var slides := (items[i].linear_velocity - bed).dot(along)
		var hold := -(slides * BITE + clampf(slides * 20.0, -HOLD, HOLD)) * items[i].mass
		items[i].apply_central_force(along * hold)
		truck.apply_force(-along * hold, at)


## Where a piece is; what has run out of the vat is thought to be beside it.
func where(item: int) -> Vector3:
	return milk.global_position if milk else items[item].global_position


## How far a log has slid back from where it was loaded, in metres.
func slid(item: int) -> float:
	if items[item].get_meta("kind") != "log":
		return 0.0
	return maxf(_loaded[item] - (truck.global_transform.affine_inverse() * items[item].global_position).x, 0.0)


## How fast every piece moves compared with a blink ago.
func _feel(dt: float) -> void:
	var follow := 1.0 - exp(-dt / BLINK)
	for i in items.size():
		var going := items[i].linear_velocity
		_before[i] += (going - _before[i]) * follow
		knocks[i] = going.distance_to(_before[i])
		if items[i] is Goat:
			(items[i] as Goat).startle(knocks[i], dt)
