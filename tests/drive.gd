extends SceneTree
## Lets a simple driver take every haul, to prove that each one can be finished.
## Pass haul numbers to pick some. "hasty" drives like someone after gold, which is how the hauls are put
## in order of difficulty. "x1.1" sets the haste.
## "reckless" never lets go of the gas and does nothing else, which must not earn any medal.
## "flying" takes every hill at one speed, fast enough to leave the ground, and has to earn gold that way.
## "clumsy" is faster still and corrects the truck too late in the air, which has to cost gold.
## "badges" wins every badge that takes skill on a single haul.

const LIMIT := 260.0
## How fast an open vat goes at most, in m/s.
const SMOOTH := 7.0
## Speeds to try for a gold medal by air, in m/s.
const FLIGHTS := {"timber": [14.0, 13.2, 12.4, 11.6, 10.8], "milk": [11.4, 12.0, 10.8, 12.6, 10.2, 9.6], "": [12.0, 12.6, 11.4, 13.2, 10.8]}
## How often the truck has to leave the ground on the way to gold. Logs are heavy, and milk wants a smooth ride.
const HOPS := {"timber": 2, "milk": 1}
## Starts for reckless and clumsy drivers, in metres apart. One run alone is luck.
const STARTS := [0.0, 0.17, 0.41]

var reckless := false
## For the long jump: how fast to run up to the last big drop, in m/s.
var sprint := 0.0
var haste := 1.0
## One speed for the whole haul, if it is not 0.
var steady := 0.0
## What clumsy hands wanted to do lately, because they are a quarter of a second behind.
var clumsy := false
var _late := []
var _start := 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var t := Check.new()
	await process_frame
	var wanted := OS.get_cmdline_user_args()
	reckless = "reckless" in wanted
	wanted.erase("reckless")
	if "hasty" in wanted:
		haste = 1.4
		wanted.erase("hasty")
	var flying := "flying" in wanted
	wanted.erase("flying")
	if "badges" in wanted:
		await _badges(t)
		t.finish(self)
		return
	clumsy = "clumsy" in wanted
	wanted.erase("clumsy")
	if clumsy:
		haste = 1.4
		steady = 14.0
	for word in wanted.duplicate():
		if word.begins_with("x"):
			haste = float(word.substr(1))
			wanted.erase(word)
	for i in Hauls.ALL.size():
		if wanted.is_empty() or str(i) in wanted or Hauls.ALL[i].name in wanted:
			if reckless:
				await _abuse(t, Hauls.ALL[i], Manifest.Medal.BRONZE, "the gas pedal alone earns nothing")
			elif clumsy:
				await _abuse(t, Hauls.ALL[i], Manifest.Medal.GOLD, "clumsy flying costs gold")
			elif flying:
				await _fly(t, Hauls.ALL[i])
			else:
				await _drive(t, Hauls.ALL[i])
	t.finish(self)


## The badges that take one haul, each on a haul and in a manner that wins it: haste, steady speed, run-up.
func _badges(t: Check) -> void:
	for try: Array in [["calm", "Late Milking", [[1.0, 0.0, 0.0], [0.8, 0.0, 0.0]]], ["milk", "Morning Milk", [[0.8, 0.0, 0.0], [0.7, 0.0, 0.0]]],
			["eggs", "Corduroy Road", [[1.0, 0.0, 0.0], [0.9, 0.0, 0.0]]], ["wind", "Broken Span", [[1.0, 0.0, 0.0], [0.9, 0.0, 0.0]]],
			["jump", "First Snow", [[1.4, 12.0, 14.0], [1.4, 12.0, 13.5], [1.4, 12.0, 13.0]]]]:
		var badge: String = try[0]
		var won := false
		for manner: Array in try[2]:
			haste = manner[0]
			steady = manner[1]
			sprint = manner[2]
			var run := await _drive(t, Hauls.ALL[Hauls.index_of(try[1])])
			won = Badges._earns(badge, run)
			if won:
				break
		t.that(won, "%s wins the badge %s" % [try[1], badge])


## A few runs with bad manners. What arrives on average must not be worth the medal.
func _abuse(t: Check, haul: Dictionary, medal: Manifest.Medal, what: String) -> void:
	var share := 0.0
	for i in STARTS.size():
		_start = STARTS[i]
		share += (await _drive(t, haul)).share / STARTS.size()
		# Even perfect runs from here on would not be enough.
		if _worth(share + 1.0 - (i + 1.0) / STARTS.size()) < medal:
			break
	t.that(_worth(share) < medal, "%s: %s, %.0f %% of the load" % [haul.name, what, share * 100.0])


## The medal for this share of a load, brought in time.
func _worth(share: float) -> Manifest.Medal:
	var note := Manifest.new(1000)
	for i in roundi((1.0 - share) * 1000.0):
		note.drop(i)
	return note.medal(0.0, 1.0)


## Tries a few speeds, as anyone would who wants gold.
func _fly(t: Check, haul: Dictionary) -> void:
	haste = 1.4
	for pace: float in FLIGHTS.get(haul.get("load", ""), FLIGHTS[""]):
		steady = pace
		var run := await _drive(t, haul)
		if run.medal == Manifest.Medal.GOLD and run.flights >= HOPS.get(haul.get("load", ""), 4):
			t.that(true, haul.name + ": gold can be flown")
			return
	t.that(false, haul.name + ": gold can be flown")


## Drives one haul and tells the medal it was worth, how many real flights there were, and what share of
## the load arrived.
func _drive(t: Check, haul: Dictionary) -> Dictionary:
	var world := Node3D.new()
	root.add_child(world)
	var road := RouteProfile.of(haul)
	var land := RouteTerrain.new()
	world.add_child(land)
	var ground := RouteGround.new(road, haul.seed, haul.look)
	land.build(ground, null)
	Bridge.span_all(world, road, func(_kind: String) -> Node3D: return null)
	var gusts := Gusts.new()
	world.add_child(gusts)
	gusts.build(road)
	var truck := Truck.new()
	world.add_child(truck)
	truck.road = road
	truck.contact_monitor = true
	truck.max_contacts_reported = 24
	truck.hold(Vector3(8.0 + _start, road.height(8.0) + 0.06, 0.0))
	var cargo := Cargo.new()
	world.add_child(cargo)
	cargo.stow(truck, func(_kind: String, _i: int) -> Node3D: return null, haul.get("load", "dairy"))
	for i in 180:
		await physics_frame
	t.near(truck.global_position.y, road.height(8.0), 0.16, haul.name + ": settles on its wheels")
	t.that(truck.linear_velocity.length() < 0.05, "%s: stands still, moves %s" % [haul.name, truck.linear_velocity])
	cargo.counting = true
	truck.parked = false
	var clock := 0.0
	var top := 0.0
	var stuck := 0.0
	var fell := []
	var flights := 0
	var aloft := 0.0
	var fright := 0.0
	var farthest := 0.0
	var lift_off := 0.0
	var last_drop := _last_drop(haul)
	cargo.dropped.connect(func(i: int, _b: RigidBody3D) -> void: fell.append("%d@%.0f" % [i, truck.global_position.x]))
	cargo.poured.connect(func(_unit: int) -> void:
		var at := "%.0f" % snappedf(truck.global_position.x, 10.0)
		var more := cargo.manifest.unit
		if not fell.is_empty() and fell[-1].get_slice("@", 1) == at:
			more += fell.pop_back().get_slice(" ", 0).to_int()
		fell.append("%d l@%s" % [more, at]))
	cargo.broke.connect(func(i: int, _b: RigidBody3D) -> void: fell.append("%d broke@%.0f" % [i, truck.global_position.x]))
	while clock < LIMIT and truck.global_position.x < road.length - 26.0 and stuck < 12.0 and truck.global_position.y > road.height(truck.global_position.x) - 2.0:
		var x := truck.global_position.x
		var pace := _pace(road, x, truck.speed)
		gusts.tick(cargo)
		if sprint > 0.0 and x > last_drop - 40.0 and x < last_drop + 20.0:
			pace = sprint
		pace = minf(pace, _lull(gusts, x, truck.speed))
		if haul.get("load", "") == "timber" and not reckless:
			pace = _charge(road, x, pace)
		if cargo.milk and not reckless:
			truck.pedal = _roll(truck, pace) if steady > 0.0 else _soft(truck, minf(pace, SMOOTH * haste))
		else:
			truck.pedal = clampf((pace - truck.speed) * 0.6, -0.6, 1.0)
			if steady > 0.0 and not clumsy and truck.airborne > 0.0:
				truck.pedal = 0.0
		truck.lean = _lean(road, truck)
		if reckless:
			truck.pedal = 1.0
		await physics_frame
		clock += 1.0 / 120.0
		top = maxf(top, truck.speed)
		if aloft > 0.0 and truck.on_ground():
			flights += int(aloft > Haul.HOP)
		aloft = truck.airborne
		if aloft == 0.0:
			lift_off = truck.global_position.x
		elif aloft > Haul.HOP:
			farthest = maxf(farthest, truck.global_position.x - lift_off)
		for goat in cargo.herd:
			fright = maxf(fright, goat.fear)
		stuck = stuck + 1.0 / 120.0 if absf(truck.speed) < 0.4 else 0.0
	if stuck >= 12.0:
		_touching(truck)
		print("stuck: y %.2f road %.2f tilt %.2f slope %.2f gear %d rpm %.0f pedal %.2f lean %.2f %s" % [truck.global_position.y, road.height(truck.global_position.x),
			truck.global_rotation.z, road.slope(truck.global_position.x), truck.drive.gear, truck.drive.rpm, truck.pedal, truck.lean,
			truck.wheels.map(func(w: Dictionary) -> String: return "%.2f/%.0f/%.1f" % [w.drop, w.load, w.slip])])
	print("%s: %.0f of %.0f m in %.1f s, top %.0f km/h, %d of %d aboard, %d flights %s" % [haul.name, truck.global_position.x,
		road.length, clock, top * 3.6, cargo.manifest.aboard(), cargo.manifest.total, flights, fell])
	var there := truck.global_position.x >= road.length - 26.5
	if not reckless and not clumsy:
		t.that(there, haul.name + ": can be finished")
	if haste == 1.0 and not reckless:
		t.that(cargo.manifest.aboard() >= cargo.manifest.total * 0.7, haul.name + ": a careful driver earns silver")
	var medal := cargo.manifest.medal(clock, haul.par)
	var share := cargo.manifest.aboard() / float(cargo.manifest.total) if there else 0.0
	var lost := {}
	var carried := {}
	for i in cargo.items.size():
		var kind: String = cargo.items[i].get_meta("kind")
		carried[kind] = true
		if cargo.manifest.fell(i):
			lost[kind] = true
	if cargo.milk:
		carried.milk = true
	var run := {"medal": medal, "flights": flights, "share": share, "delivered": there, "aboard": cargo.manifest.aboard(), "total": cargo.manifest.total,
		"farthest": farthest, "fright": fright, "windy": not gusts.spans.is_empty(), "carried": carried, "lost": lost}
	world.queue_free()
	await process_frame
	return run


## Where the last kicker of a road throws the truck off.
func _last_drop(haul: Dictionary) -> float:
	var x := 0.0
	var at := -INF
	for s: Dictionary in haul.sections:
		if s.kind == "kicker":
			at = x + s.len * 0.3
		x += s.len
	return at


## Stops before a windy bridge until there is time to cross it in a lull. Mere haste makes a driver ignore the wind.
func _lull(gusts: Gusts, x: float, speed: float) -> float:
	for i in gusts.spans.size():
		var left := gusts.spans[i].x - 3.6 - x
		if left < -0.4 or left > 16.0 or (haste > 1.0 and steady == 0.0) or reckless:
			continue
		# From here to the far side.
		var there := left / maxf(speed, 3.5)
		var across := (gusts.spans[i].y - gusts.spans[i].x + 6.0) / maxf(speed, 4.6)
		for k in 24:
			if Gusts.blow(gusts.clock / 120.0 + there + across * k / 23.0, i) > 0.1:
				return sqrt(maxf(left - 0.4, 0.0) * 3.0)
	return INF


## Gentle feet for a load that slops over: the pedals move slowly and never far, unless a climb asks for it.
func _soft(truck: Truck, pace: float) -> float:
	var need := maxf(truck.global_basis.x.y, 0.0) * 2.2
	var wish := clampf((pace - truck.speed) * 0.35 * haste, -0.22 * haste * haste, 0.38 * haste + need)
	return move_toward(truck.pedal, clampf(wish, -1.0, 1.0), haste * 1.2 / 120.0)


## Fast with an open vat: a slow foot, no gas in the air, and hardly any brake, so that the truck rolls over the hills.
func _roll(truck: Truck, pace: float) -> float:
	var need := maxf(truck.global_basis.x.y, 0.0) * 2.2
	var least := -0.5 if pace < steady else (-0.06 if truck.speed < pace + 2.5 else -0.3)
	var wish := clampf((pace - truck.speed) * 0.45, least, 0.5 + need) if truck.airborne == 0.0 else 0.0
	return clampf(move_toward(truck.pedal, wish, 1.6 / 120.0), -1.0, 1.0)


## Slows down for logs, and for ice that runs downhill unless there is gold to win.
func _heed(road: RouteProfile, x: float, pace: float) -> float:
	for lie in road.logs:
		if lie.x > x - 3.0 and lie.x < x + 7.0:
			return minf(pace, 6.0 if steady > 0.0 else 3.4)
	for run in road.ice:
		if steady == 0.0 and x > run.x - 14.0 and x < run.y and road.height(run.y) < road.height(run.x):
			return minf(pace, 5.0)
	return pace


## Logs slide out while a truck crawls up a hill, so it wants to be fast at the foot of it.
func _charge(road: RouteProfile, x: float, pace: float) -> float:
	for far in [6.0, 12.0, 18.0]:
		if road.height(x + far + 14.0) - road.height(x + far) > 3.6:
			return maxf(pace, 10.0)
	return pace


## The speed that carries the truck over a hole, needed from some way before it.
func _run_up(road: RouteProfile, x: float) -> float:
	for hole in road.holes:
		if x > hole.x - 34.0 and x < hole.x + 1.0:
			return RouteProfile.leap(hole) + 0.4
	return 0.0


## How fast the driver wants to go here.
func _pace(road: RouteProfile, x: float, speed: float) -> float:
	if reckless:
		return 40.0
	if steady > 0.0:
		return maxf(_heed(road, x, steady), _run_up(road, x))
	var ahead := road.slope(x + 3.0 + speed * 0.5)
	var bend := absf(road.slope(x + 2.0 + speed * 0.7) - road.slope(x + speed * 0.3))
	var pace := clampf(9.5 - bend * 9.0 + maxf(ahead, 0.0) * 9.0, 4.2, 10.5)
	return maxf(_heed(road, x, pace) * haste, _run_up(road, x))


func _lean(road: RouteProfile, truck: Truck) -> float:
	if reckless:
		return 0.0
	var want := Pilot.lean(road, truck)
	if not clumsy:
		return want
	# Full keys or none.
	_late.append(signf(want) if absf(want) > 0.35 else 0.0)
	return _late.pop_front() if _late.size() > 30 else 0.0


## Says what holds a truck that cannot get on: where on the truck, how hard, and against what.
func _touching(truck: Truck) -> void:
	var state := PhysicsServer3D.body_get_direct_state(truck.get_rid())
	var home := truck.global_transform.affine_inverse()
	for c in state.get_contact_count():
		var other := state.get_contact_collider_object(c)
		if other is StaticBody3D:
			print("held at %s, push %s" % [(home * state.get_contact_collider_position(c)).snapped(Vector3.ONE * 0.01),
				(state.get_contact_impulse(c) * 120.0).snapped(Vector3.ONE)])
