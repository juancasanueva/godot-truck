class_name Birds
extends Node3D
## All the birds of a haul: flocks that take off as the truck comes near, and a few that wheel in the sky.

signal flushed(near: float)

const APART := 62.0
## How near the truck may come, and how far a horn scares them.
const SHY := 9.0
const HEAR := 30.0

const PLUMAGE := {
	"pasture": {"back": Color(0.20, 0.155, 0.115), "belly": Color(0.52, 0.44, 0.34), "bill": Color(0.55, 0.36, 0.10)},
	"forest": {"back": Color(0.030, 0.030, 0.034), "belly": Color(0.055, 0.055, 0.060), "bill": Color(0.05, 0.05, 0.05)},
	# Choughs, black with yellow bills, as on every Alpine summit.
	"scree": {"back": Color(0.018, 0.018, 0.022), "belly": Color(0.022, 0.022, 0.026), "bill": Color(0.85, 0.55, 0.06)},
	"winter": {"back": Color(0.018, 0.018, 0.022), "belly": Color(0.022, 0.022, 0.026), "bill": Color(0.85, 0.55, 0.06)},
}

var flocks: Array[Flock] = []
var clock := 0


func build(haul: Dictionary, ground: RouteGround) -> void:
	if haul.get("hour", "day") == "night" or haul.get("snowfall", 0.0) > 0.0 or haul.get("rain", 0.0) > 0.0:
		return
	var road := ground.road
	var luck := RandomNumberGenerator.new()
	luck.seed = int(haul.seed) * 17 + 5
	var x := 34.0 + luck.randf() * 16.0
	while x < road.length - 62.0:
		var at := x + luck.randf_range(-10.0, 10.0)
		if _free(road, at, haul.get("cows", [])):
			var flock := Flock.new(at, luck.randi_range(6, 13), luck.randi(), ground, PLUMAGE[haul.look])
			add_child(flock)
			flocks.append(flock)
		x += APART
	x = 60.0
	while x < road.length:
		var spots: Array[Transform3D] = []
		var moods: Array[Color] = []
		var middle := Vector3(x + luck.randf_range(-30.0, 30.0), road.soft(x) + luck.randf_range(17.0, 26.0), -luck.randf_range(34.0, 52.0))
		for i in luck.randi_range(4, 7):
			spots.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.5), middle + Vector3(luck.randf_range(-3.0, 3.0), luck.randf_range(-3.0, 3.0), 0.0)))
			moods.append(Color(0.0, luck.randf(), luck.randf(), 0.0))
		var high := Flock.draw("Flying", spots, moods, PLUMAGE[haul.look].merged({"flying": true, "wheeling": true}), 0.0)
		high.custom_aabb = AABB(middle - Vector3(22.0, 8.0, 22.0), Vector3(44.0, 16.0, 44.0))
		high.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(high)
		x += 150.0


## Not on bridges or ice, nor among cows.
static func _free(road: RouteProfile, x: float, cows: Array) -> bool:
	for bad in road.gaps + road.ice:
		if x > bad.x - 4.0 and x < bad.y + 4.0:
			return false
	return not cows.any(func(cow: float) -> bool: return absf(cow - x) < 9.0)


func reset() -> void:
	clock = 0
	for flock in flocks:
		flock.went = INF
		flock.place(0.0)


func tick(truck: Truck) -> void:
	clock += 1
	for flock in flocks:
		if flock.went == INF:
			var gap := flock.x - truck.global_position.x
			if gap < SHY and gap > -SHY:
				_startle(flock)
		elif flock.since < 13.0:
			flock.place(clock)


func honk(x: float) -> void:
	for flock in flocks:
		if flock.went == INF and absf(flock.x - x) < HEAR:
			_startle(flock)


func _startle(flock: Flock) -> void:
	flock.went = clock
	flushed.emit(flock.x)


func show_at(at: float) -> void:
	for flock in flocks:
		flock.place(at)
