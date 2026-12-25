extends SceneTree
## Loads with rules of their own: eggs that break, and goats that walk about, take fright and jump out.

var _t := Check.new()
var _world: Node3D
var _truck: Truck
var _cargo: Cargo
var _said := []
## The greatest fear since the last drop.
var _peak := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await _eggs()
	await _goats()
	await _leaps()
	await _flies()
	await _tossed()
	for kind: String in Cargo.KINDS:
		_t.that(range(3).all(func(i: int) -> bool: return ResourceLoader.exists("res://sound/%s.ogg" % (Racket.KNOCKS.get(kind, "") % i if Racket.KNOCKS.has(kind) else "none"))), "a %s can be heard" % kind)
	_t.finish(self)


## A truck with a load on flat ground.
func _load_up(kind: String) -> void:
	if _world:
		_world.queue_free()
		await process_frame
	_world = Node3D.new()
	root.add_child(_world)
	var floor_ := StaticBody3D.new()
	var holder := CollisionShape3D.new()
	holder.shape = BoxShape3D.new()
	(holder.shape as BoxShape3D).size = Vector3(200.0, 2.0, 60.0)
	holder.position.y = -1.0
	floor_.add_child(holder)
	_world.add_child(floor_)
	_truck = Truck.new()
	_world.add_child(_truck)
	_truck.hold(Vector3(0.0, 0.05, 0.0))
	_cargo = Cargo.new()
	_world.add_child(_cargo)
	_cargo.stow(_truck, func(_kind: String, _i: int) -> Node3D: return null, kind)
	_said.clear()
	_cargo.dropped.connect(func(i: int, _b: RigidBody3D) -> void: _said.append(["dropped", i]))
	_cargo.broke.connect(func(i: int, _b: RigidBody3D) -> void: _said.append(["broke", i]))
	await _wait(1.5)
	_cargo.counting = true


func _wait(seconds: float) -> void:
	for i in int(seconds * 120.0):
		await physics_frame


## Lifts the truck with everything in it, and lets go.
func _drop(height: float, rest := 1.8) -> void:
	for body: RigidBody3D in [_truck] + _cargo.items:
		body.global_position.y += height
		body.linear_velocity = Vector3.ZERO
	_peak = 0.0
	for i in int(rest * 120.0):
		await physics_frame
		_peak = maxf(_peak, _most(_cargo.herd))


func _aboard(body: RigidBody3D) -> bool:
	return Truck.BED.grow(0.12).has_point(_truck.global_transform.affine_inverse() * body.global_position)


func _eggs() -> void:
	await _load_up("eggs")
	var all := _cargo.manifest.total
	_t.that(_cargo.items.all(func(b: RigidBody3D) -> bool: return b.get_meta("kind") == "crate"), "a load of eggs is all crates")
	await _drop(0.15)
	_t.that(_cargo.manifest.aboard() == all, "a soft landing breaks nothing, %d of %d whole" % [_cargo.manifest.aboard(), all])
	await _drop(3.4)
	var broken := range(all).filter(func(i: int) -> bool: return _cargo.manifest.broken(i))
	var here := broken.filter(func(i: int) -> bool: return _aboard(_cargo.items[i]))
	_t.that(here.size() >= 2, "a hard landing breaks crates that stay in the truck, %d of %d" % [here.size(), all])
	_t.that(_cargo.manifest.aboard() == all - range(all).filter(_cargo.manifest.fell).size(), "a broken crate counts as lost")
	_t.that(broken.all(func(i: int) -> bool: return _said.count(["broke", i]) == 1), "every broken crate is told once")
	if here.is_empty():
		return
	var left := _cargo.manifest.aboard()
	_said.clear()
	_cargo.items[here[0]].global_position += Vector3(0.0, 1.0, 4.0)
	await _wait(1.0)
	_t.that(_cargo.manifest.aboard() == left and not ["dropped", here[0]] in _said, "a broken crate that falls off is not lost twice")


## Wherever it stands in the bed, a goat that jumps clears the side.
func _leaps() -> void:
	await _load_up("goats")
	var herd := _cargo.herd
	for goat in herd:
		goat.fear = 1.0
		goat.startle(3.0, 0.01)
		await _wait(0.35)
	await _wait(2.5)
	var out := herd.filter(func(g: Goat) -> bool: return g.state == Goat.FREE).size()
	_t.that(out == herd.size(), "every goat that jumps clears the side, %d of %d" % [out, herd.size()])


## In the air the load stays together, and a level landing keeps all of it.
func _flies() -> void:
	await _load_up("dairy")
	var most := 0.0
	for i in _cargo.items.size():
		_cargo.items[i].linear_velocity = Vector3(9.0, 5.4 + 0.12 * i, 0.0)
	_truck.parked = false
	_truck.linear_velocity = Vector3(9.0, 5.0, 0.0)
	# The shove is no crash.
	_cargo.counting = false
	for i in 480:
		await physics_frame
		_cargo.counting = i > 24
		if _truck.airborne > 0.0:
			for body in _cargo.items:
				most = maxf(most, (_truck.global_transform.affine_inverse() * body.global_position).y - Truck.BED.position.y)
	_t.that(most < 1.15, "in the air the load stays close to the bed, %.2f m above it at most" % most)
	_t.that(_cargo.manifest.aboard() == 14, "a level landing keeps it all, %d of 14" % _cargo.manifest.aboard())


func _goats() -> void:
	await _load_up("goats")
	var herd := _cargo.herd
	var all := herd.size()
	_t.that(all == _cargo.manifest.total and all >= 6, "a load of goats is all goats, %d" % all)
	var before := herd.map(func(g: Goat) -> Vector3: return g.global_position)
	var moved := 0.0
	var upright := true
	for i in 12:
		await _wait(1.0)
		for k in all:
			moved = maxf(moved, herd[k].global_position.distance_to(before[k]))
			upright = upright and herd[k].global_basis.y.y > 0.8
	_t.that(moved > 0.4, "goats walk about, %.2f m" % moved)
	_t.that(upright, "goats stay on their feet")
	_t.that(_cargo.manifest.aboard() == all, "calm goats stay aboard, %d of %d" % [_cargo.manifest.aboard(), all])
	_t.that(herd.all(func(g: Goat) -> bool: return g.fear < 0.05), "nothing frightens goats in a parked truck")
	await _drop(2.4)
	var scared := _peak
	_t.that(scared > 0.2, "a jolt frightens goats, %.2f" % scared)
	_t.that(_cargo.manifest.aboard() == all, "one jolt is not enough to make them jump")
	await _wait(9.0)
	_t.that(_most(herd) < scared * 0.4, "goats calm down when the truck stands still, %.2f" % _most(herd))
	for i in 8:
		await _drop(2.6, 1.1)
	await _wait(4.0)
	var out := range(all).filter(_cargo.manifest.fell)
	_t.that(out.size() >= 2, "goats frightened again and again jump out, %d of %d" % [out.size(), all])
	_t.that(out.all(func(i: int) -> bool: return absf(herd[i].global_position.z) > 1.3 and herd[i].global_basis.y.y > 0.8), "they land on their feet beside the truck")


func _most(herd: Array[Goat]) -> float:
	return herd.reduce(func(m: float, g: Goat) -> float: return maxf(m, g.fear), 0.0)


## How far any piece rises from the bed after a fall from a height.
func _hop(height: float) -> float:
	await _load_up("churns")
	var home := _truck.global_transform.affine_inverse()
	var usual := _cargo.items.map(func(b: RigidBody3D) -> float: return (home * b.global_position).y)
	for body: RigidBody3D in [_truck] + _cargo.items:
		body.global_position.y += height
	var most := 0.0
	for i in 300:
		await physics_frame
		home = _truck.global_transform.affine_inverse()
		for k in _cargo.items.size():
			if _truck.airborne == 0.0:
				most = maxf(most, (home * _cargo.items[k].global_position).y - usual[k])
	return most


## A good landing leaves the load where it is, one as hard as a crash throws it up from the bed.
func _tossed() -> void:
	var soft := await _hop(2.4)
	_t.that(soft < 0.12 and _cargo.manifest.lost() == 0, "after it the load stays down, it rose %.2f m" % soft)
	var hard := await _hop(9.0)
	_t.that(hard > 0.4, "a fall of 9 m throws it up, %.2f m" % hard)
