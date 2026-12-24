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

	_dangers(t)
	_hills(t)

	for haul: Dictionary in Hauls.ALL:
		var road := RouteProfile.of(haul)
		t.that(road.length > 350.0, haul.name + " is long enough")
		t.near(road.height(8.0), 0.0, 0.05, haul.name + " starts on a flat yard")
		x = 0.0
		var steep := 0.0
		var sheer := 0.0
		while x < road.length:
			steep = maxf(steep, road.height(x + 1.5) - road.height(x))
			sheer = maxf(sheer, road.height(x) - road.height(x + 1.5))
			x += 0.5
		var run_up := true
		for i in haul.sections.size():
			if haul.sections[i].kind == "jump":
				var before: Dictionary = haul.sections[i - 1]
				run_up = run_up and before.kind == "run" and before.len >= 20.0 and before.rise < 0.0
		t.that(run_up, haul.name + " gives every jump a downhill run-up")
		t.that(steep < 1.75, "%s can be climbed, steepest %.2f m in 1.5 m" % [haul.name, steep])
		t.that(sheer < 1.35, "%s has no cliffs, steepest %.2f m down in 1.5 m" % [haul.name, sheer])
	t.finish(self)


## Logs, sagging and broken bridges, and ice.
func _dangers(t: Check) -> void:
	var p := RouteProfile.new([
		{"kind": "run", "len": 30.0, "rise": 0.0},
		{"kind": "logs", "len": 20.0, "n": 5, "rise": 1.0},
		{"kind": "gap", "len": 20.0, "depth": 5.0, "sag": 1.2},
		{"kind": "jump", "len": 30.0, "hole": 4.0, "lip": 0.8, "depth": 6.0, "rise": -0.5},
		{"kind": "ice", "len": 25.0, "rise": -2.0},
		{"kind": "run", "len": 20.0, "rise": 0.0},
	], 7, 0.0, 0.8)
	t.that(p.logs.size() == 5, "every log is listed")
	var inside := true
	for lie in p.logs:
		inside = inside and lie.x > 31.0 and lie.x < 49.0
	t.that(inside, "logs lie well inside their section")
	t.near(p.height(50.0), 1.0, 0.01, "a road with logs can climb")
	t.near(p.height(60.0), -0.2, 0.02, "a sagging bridge hangs lowest in the middle")
	t.near(p.height(70.0), 1.0, 0.01, "a sagging bridge ends level")
	t.that(p.holes.size() == 1, "a broken bridge has one hole")
	t.near(p.holes[0].y - p.holes[0].x, 4.0, 0.001, "the hole is as wide as asked")
	t.near(p.height(p.holes[0].x), 1.8, 0.03, "the deck rises to a lip before the hole")
	t.near(p.height(p.holes[0].y + 0.1), 0.5, 0.03, "the far side is lower")
	t.that(p.bed(85.0) < -4.0, "there is nothing under the hole")
	t.that(p.gaps.size() == 2, "both bridges are listed as gaps")
	t.near(p.grip(10.0), 0.8, 0.001, "the road has the grip of its season")
	t.that(p.grip(112.0) < 0.35, "ice is slippery")
	t.near(p.grip(140.0), 0.8, 0.001, "ice ends")
	t.near(p.height(125.0), -1.5, 0.01, "ice can slope")
	var told := p.dangers.map(func(d: Dictionary) -> String: return d.kind)
	t.that(told == ["logs", "sag", "jump", "ice"], "every danger is announced, got %s" % [told])
	var early := true
	for d: Dictionary in p.dangers:
		early = early and d.at - d.sign >= 10.0
	t.that(early, "the sign stands well before the danger")


## Round tops that follow each other without a kink.
func _hills(t: Check) -> void:
	var p := RouteProfile.new([
		{"kind": "run", "len": 20.0, "rise": 0.0},
		{"kind": "hill", "len": 20.0, "amp": 3.0, "rise": -1.0},
		{"kind": "hill", "len": 30.0, "amp": 2.0, "top": 0.4},
		{"kind": "run", "len": 20.0, "rise": 0.0},
	], 7, 0.0)
	t.near(p.height(29.2), 3.0, 0.01, "a hill is as high as asked, with its top before the middle")
	t.near(p.peak(20.0, 40.0), 3.0, 0.01, "nothing stands higher than the top")
	t.near(p.height(40.0), -1.0, 0.01, "a hill can end lower than it began")
	t.near(p.height(52.0), 1.0, 0.01, "the top can be moved")
	t.near(p.height(70.0), -1.0, 0.01, "without a rise a hill ends where it began")
	for x: float in [20.0, 29.2, 40.0, 52.0, 70.0]:
		t.near(p.slope(x), 0.0, 0.06, "the road is level at the foot and on the top, at %.0f m" % x)
