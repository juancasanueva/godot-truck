class_name Herd
extends Node3D
## The cows of a haul: small herds on the meadow, and a few beside the road that watch the truck go by.
## They are only there to be looked at, and nothing can run into them.

signal mooed(cow: int)

## How far a horn is heard.
const HEAR := 34.0
## Out of sight from this many metres on.
const FAR := 85.0

## Those beside the road, and those out on the meadow.
var watchers: Array[CowView] = []
var grazers: Array[CowView] = []
## Where nothing else should grow, as (x, z).
var taken: Array[Rect2] = []


func build(haul: Dictionary, ground: RouteGround) -> void:
	for at: float in haul.get("cows", []):
		var luck := RandomNumberGenerator.new()
		luck.seed = 400 + watchers.size() * 31 + int(at)
		# Most look at what comes along the road.
		var turn := PI + luck.randf_range(-0.55, 0.55) if luck.randf() < 0.7 else luck.randf_range(-0.6, 0.6)
		watchers.append(_stand(watchers.size(), Vector2(at, -luck.randf_range(4.0, 4.8)), turn, ground))
	if haul.look == "pasture":
		_graze(haul.seed, ground)


## Small herds on the meadow behind the road.
func _graze(seed_: int, ground: RouteGround) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_ + 3
	var x := 22.0
	while x < ground.road.length - 70.0:
		var middle := Vector2(x + luck.randf_range(0.0, 20.0), -luck.randf_range(11.0, 17.0))
		for i in luck.randi_range(2, 4):
			var at := middle + Vector2(luck.randfn(0.0, 4.0), clampf(luck.randfn(0.0, 2.4), -6.0, 3.5))
			var turn := luck.randf() * TAU
			var eats := luck.randf() < 0.75
			# Neither in the ravine under a bridge nor in the village.
			if ground.road.height(at.x) - ground.road.bed(at.x) > 0.1 or at.x > ground.road.length - 62.0:
				continue
			var cow := _stand(grazers.size() + 5, at, turn, ground)
			cow.grazing = 1.0 if eats else 0.0
			grazers.append(cow)
		x += luck.randf_range(75.0, 120.0)


## A cow with her feet on the ground, at (x, z).
func _stand(number: int, at: Vector2, turn: float, ground: RouteGround) -> CowView:
	var cow := CowView.new(number)
	var nose := Vector3(cos(turn), 0.0, -sin(turn)) * 0.6
	var ahead := ground.height(at.x + nose.x, at.y + nose.z)
	var behind := ground.height(at.x - nose.x, at.y - nose.z)
	cow.transform = Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.BACK, atan2(ahead - behind, 1.2))).scaled_local(cow.scale), Vector3(at.x, (ahead + behind) * 0.5, at.y))
	cow.far(FAR)
	add_child(cow)
	taken.append(Rect2(at.x - 1.6, at.y - 1.6, 3.2, 3.2))
	return cow


func look_at_truck(truck: Truck) -> void:
	for cow in watchers:
		cow.truck = truck


## The horn: the nearest of those by the road has something to say about it.
func honk(x: float) -> void:
	var nearest := -1
	for i in watchers.size():
		var off := absf(watchers[i].position.x - x)
		if off < HEAR and (nearest < 0 or off < absf(watchers[nearest].position.x - x)):
			nearest = i
	if nearest >= 0:
		mooed.emit(nearest)
