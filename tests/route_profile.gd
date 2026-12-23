extends SceneTree


func _init() -> void:
	var t := Check.new()
	var p := RouteProfile.new([
		{"kind": "run", "len": 20.0, "rise": 0.0},
		{"kind": "run", "len": 30.0, "rise": -6.0},
		{"kind": "whoops", "len": 24.0, "n": 4, "amp": 0.8},
		{"kind": "kicker", "len": 16.0, "amp": 2.0, "drop": 3.0},
		{"kind": "steps", "len": 12.0, "n": 3, "rise": 0.9},
		{"kind": "gap", "len": 14.0, "depth": 5.0},
		{"kind": "run", "len": 20.0, "rise": 0.0},
	], 7, 0.0)
	t.near(p.length, 136.0, 0.001, "sections add up")
	t.near(p.height(0.0), 0.0, 0.001, "starts at zero")
	t.near(p.height(50.0), -6.0, 0.01, "a run reaches its rise")
	t.near(p.height(74.0), -6.0, 0.01, "whoops end where they began")
	t.near(p.height(53.0), -5.2, 0.02, "whoops rise by their amplitude")
	t.near(p.height(90.0), -9.0, 0.01, "a kicker lands lower by its drop")
	t.that(p.peak(74.0, 90.0) > -4.5, "a kicker has a lip")
	t.near(p.height(102.0), -8.1, 0.01, "steps climb")
	t.near(p.height(109.0), -8.1, 0.02, "the deck over a gap is level")
	t.near(p.bed(109.0), -13.1, 0.05, "the ground under a gap drops")
	t.near(p.bed(60.0), p.height(60.0), 0.001, "ground is the road elsewhere")
	t.that(p.gaps.size() == 1 and p.gaps[0] == Vector2(102.0, 116.0), "gaps are listed")
	var worst := 0.0
	var x := 0.0
	while x < p.length:
		worst = maxf(worst, absf(p.height(x + 0.1) - p.height(x)))
		x += 0.1
	t.that(worst < 0.25, "no walls in the road, worst step %f" % worst)
	t.near(p.height(-30.0), 0.0, 0.001, "flat before the start")
	t.near(p.height(400.0), p.height(136.0), 0.001, "flat after the end")

	for haul: Dictionary in Hauls.ALL:
		var road := RouteProfile.new(haul.sections, haul.seed, haul.rough)
		t.that(road.length > 350.0, haul.name + " is long enough")
		t.near(road.height(8.0), 0.0, 0.05, haul.name + " starts on a flat yard")
		x = 0.0
		var steep := 0.0
		var sheer := 0.0
		while x < road.length:
			steep = maxf(steep, road.height(x + 1.5) - road.height(x))
			sheer = maxf(sheer, road.height(x) - road.height(x + 1.5))
			x += 0.5
		t.that(steep < 1.75, "%s can be climbed, steepest %.2f m in 1.5 m" % [haul.name, steep])
		t.that(sheer < 1.35, "%s has no cliffs, steepest %.2f m down in 1.5 m" % [haul.name, sheer])
	t.finish(self)
