extends SceneTree
## The wind on the bridges: when it blows, what it does to a load, and that every try meets the same wind.

const STEP := 1.0 / 120.0
const BRIDGE := [
	{"kind": "run", "len": 30.0, "rise": 0.0},
	{"kind": "gap", "len": 28.0, "depth": 6.0, "wind": 1.0},
	{"kind": "run", "len": 50.0, "rise": 0.0},
]

var _t := Check.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_when()
	_where()
	var calm: Array = await _wait(0, "dairy")
	var windy: Array = await _wait(1, "dairy")
	_t.that(calm[0] == 0, "nothing falls while the wind rests, lost %d" % calm[0])
	_t.that(windy[0] >= 2, "a truck that waits on the bridge loses pieces to the wind, lost %d" % windy[0])
	_t.that(windy[1] > calm[1] + 0.3, "they go the way the wind blows, %.2f m against %.2f m" % [windy[1], calm[1]])
	var still: Array = await _wait(0, "goats")
	var scared: Array = await _wait(1, "goats")
	_t.that(scared[2] > still[2] + 0.2, "the wind frightens goats, fear %.2f against %.2f" % [scared[2], still[2]])
	await _again()
	_t.finish(self)


## Gusts come round evenly, with lulls long enough to cross in.
func _when() -> void:
	var blowing := 0
	var lull := 0.0
	var longest := 0.0
	for i in int(Gusts.CYCLE * 3.0 / STEP):
		var force := Gusts.blow(i * STEP, 0)
		_t.that(force >= 0.0 and force <= 1.0, "a gust has a force of %f" % force) if force < 0.0 or force > 1.0 else null
		if force > 0.02:
			blowing += 1
			lull = 0.0
		else:
			lull += STEP
			longest = maxf(longest, lull)
	_t.that(blowing * STEP / 3.0 > 2.0 and blowing * STEP / 3.0 < 4.5, "it blows for %.1f s of every %.1f" % [blowing * STEP / 3.0, Gusts.CYCLE])
	_t.that(longest > 6.0, "a lull lasts %.1f s" % longest)
	_t.near(Gusts.blow(3.3, 1), Gusts.blow(3.3 + Gusts.CYCLE, 1), 0.0001, "one round is like the next")
	var early := true
	var last := 0.0
	for i in int(Gusts.CYCLE / STEP):
		var force := Gusts.blow(i * STEP, 0)
		if last <= 0.02 and force > 0.02:
			early = Gusts.warn(i * STEP - 0.6, 0) > 0.05
		last = force
	_t.that(early, "the windsock stirs before the gust is there")


func _where() -> void:
	for i in [0, 3, 6]:
		_t.that(RouteProfile.of(Hauls.ALL[i]).winds.is_empty(), Hauls.ALL[i].name + " is as it was, without wind")
	var windy := 0
	for haul: Dictionary in Hauls.ALL:
		var road := RouteProfile.of(haul)
		windy += 1 if road.winds else 0
		for span in road.winds:
			var told := road.dangers.filter(func(d: Dictionary) -> bool: return d.kind == "wind" and d.at == span.x)
			_t.that(told.size() == 1 and told[0].sign < span.x - 10.0, "%s: a sign tells of the wind at %.0f" % [haul.name, span.x])
	_t.that(windy >= 4, "there is wind on the bridges of %d hauls" % windy)


## Parks a truck in the middle of a bridge for two rounds. Says how many pieces it lost, how far
## to the side the load went on average, and the greatest fear.
func _wait(wind: int, load_: String) -> Array:
	var world := Node3D.new()
	root.add_child(world)
	var road := RouteProfile.new(BRIDGE, 3, 0.0)
	var land := RouteTerrain.new()
	world.add_child(land)
	land.build(RouteGround.new(road, 3, "scree"), null)
	Bridge.span_all(world, road, func(_kind: String) -> Node3D: return null)
	var truck := Truck.new()
	world.add_child(truck)
	truck.road = road
	truck.hold(Vector3(44.0, road.height(44.0) + 0.06, 0.0))
	var cargo := Cargo.new()
	world.add_child(cargo)
	cargo.stow(truck, func(_kind: String, _i: int) -> Node3D: return null, load_)
	var gusts := Gusts.new()
	world.add_child(gusts)
	gusts.build(road)
	for i in 120:
		await physics_frame
	cargo.counting = true
	var most := 0.0
	for i in int(Gusts.CYCLE * 2.0 / STEP):
		if wind:
			gusts.tick(cargo)
		await physics_frame
		for goat in cargo.herd:
			most = maxf(most, goat.fear)
	var aside := 0.0
	for body in cargo.items:
		aside += body.global_position.z / cargo.items.size()
	var lost := cargo.manifest.lost()
	world.queue_free()
	await process_frame
	return [lost, aside, most]


## A real haul: the wind starts with the run, starts afresh with every try, and the film shows it as it was.
func _again() -> void:
	var haul := Haul.new()
	root.add_child(haul)
	haul.build(Hauls.index_of("Broken Span"), 0)
	_t.that(haul.gusts.socks.size() == haul.world.road.winds.size(), "a windsock stands at every windy bridge")
	_t.that(haul.account().windy, "and the run knows that there is one")
	await physics_frame
	_t.that(haul.gusts.clock == 0, "the wind waits for the start")
	haul.start()
	var seen := {}
	for i in int(Gusts.CYCLE / STEP):
		await physics_frame
		if i % 60 == 0:
			seen[haul.gusts.clock] = haul.gusts.socks[0].filled
	_t.that(seen.values().max() > 0.8 and seen.values().min() == 0.0, "gusts come and go during the run")
	var same := true
	for tick: int in seen:
		haul.gusts.show_at(tick)
		same = same and is_equal_approx(haul.gusts.socks[0].filled, seen[tick])
	_t.that(same, "the film shows every gust when it was")
	haul.reset()
	_t.that(haul.gusts.clock == 0, "a new try begins with the same wind")
	haul.free()
