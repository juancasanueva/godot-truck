class_name Herd
extends Node3D
## The cows on the road of a haul, and what makes them go: a horn, a truck that waits, or a bump.

signal mooed(cow: int, force: float)

## How far a horn is heard.
const HEAR := 34.0
## A truck this close, and slower than this, is waiting.
const NEAR := 8.5
const SLOW := 1.2
const PATIENCE := 2.2
## From the middle of the truck to its nose, and half a cow.
const NOSE := 2.5
const HALF := 1.1

var cows: Array[Cow] = []
var clock := 0

var _waited := 0.0


func build(spots: Array, ground: RouteGround, dressed := true) -> void:
	for at: float in spots:
		var cow := Cow.new(cows.size(), at, ground, dressed)
		add_child(cow)
		cows.append(cow)


## All of them back on the road.
func reset() -> void:
	clock = 0
	_waited = 0.0
	for cow in cows:
		cow.went = INF
		cow.place(0.0)
		cow.reset_physics_interpolation()


func look_at_truck(truck: Truck) -> void:
	for cow in cows:
		if cow.view:
			cow.view.truck = truck


## One tick of the run.
func tick(truck: Truck, dt: float) -> void:
	clock += 1
	var waiting := false
	for i in cows.size():
		var cow := cows[i]
		if cow.gone():
			cow.place(clock)
			continue
		var gap := cow.spot.x - truck.global_position.x - NOSE - HALF
		if gap < 0.12 and gap > -6.0:
			_go(i, 0, 1.0)
		elif gap > -1.0 and gap < NEAR and absf(truck.speed) < SLOW:
			waiting = true
			if _waited > PATIENCE:
				_go(i, i * 20, 0.5)
	_waited = _waited + dt if waiting else 0.0


## The horn: those ahead and near enough set out, one after the other.
func honk(x: float) -> void:
	var turn := 0
	for i in cows.size():
		if not cows[i].gone() and cows[i].spot.x > x - 3.0 and cows[i].spot.x < x + HEAR:
			_go(i, turn * 24, 0.6)
			turn += 1


func _go(i: int, later: int, force: float) -> void:
	cows[i].went = clock + later
	mooed.emit(i, force)


## Shows them as they were at a tick of the run.
func show_at(at: float) -> void:
	for cow in cows:
		cow.place(at)


## Metres from the nose of a truck at x to the next cow in its way, or INF.
func ahead(x: float) -> float:
	var least := INF
	for cow in cows:
		if cow.blocks() and cow.position.x > x:
			least = minf(least, cow.position.x - x - NOSE - HALF)
	return least
