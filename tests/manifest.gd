extends SceneTree


func _init() -> void:
	var t := Check.new()
	var m := Manifest.new(12)
	t.that(m.aboard() == 12 and m.lost() == 0, "starts full")
	m.drop(3)
	m.drop(3)
	t.that(m.aboard() == 11, "an item is lost once")
	t.that(m.medal(90.0, 100.0) == Manifest.Medal.GOLD, "eleven of twelve in time is gold")
	t.that(m.medal(130.0, 100.0) == Manifest.Medal.SILVER, "slow deliveries miss gold")
	for i in 4:
		m.drop(i + 4)
	t.that(m.aboard() == 7 and m.medal(90.0, 100.0) == Manifest.Medal.BRONZE, "seven of twelve is bronze")
	for i in 5:
		m.drop(i)
	t.that(m.medal(90.0, 100.0) == Manifest.Medal.NONE, "under a third earns nothing")
	t.that(m.score(90.0, 100.0) < Manifest.new(12).score(90.0, 100.0), "cargo is worth points")
	t.that(Manifest.new(12).score(80.0, 100.0) > Manifest.new(12).score(95.0, 100.0), "time is worth points")
	t.that(Manifest.new(12).score(200.0, 100.0) == Manifest.new(12).score(300.0, 100.0), "no penalty beyond par")
	t.that(m.tell(11, 12) == "11 of 12", "pieces are counted")
	t.that(Manifest.new(90, 10, 14).tell(87, 90) == "870 of 900 litres", "milk is counted in litres")
	t.finish(self)
