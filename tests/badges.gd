extends SceneTree
## What wins a badge, and what only just does not: godot --headless -s tests/badges.gd

const FILE := "user://badges_test.cfg"

var _t := Check.new()


func _init() -> void:
	_list()
	_runs()
	_sums()
	_keeps()
	_t.finish(self)


func _run(more := {}) -> Dictionary:
	var run := {"name": "Hayloft Run", "delivered": true, "over": true, "metres": 100.0, "seconds": 60.0, "aloft": 0.0, "flights": 0,
		"farthest": 0.0, "lost": {}, "aboard": 14, "total": 14, "carried": {"cheese": 10, "churn": 4}, "windy": false, "fright": 0.0}
	run.merge(more, true)
	return run


## The badges a run wins for somebody who has none.
func _wins(run: Dictionary) -> Array:
	var saved := ConfigFile.new()
	return Badges.new(saved, Logbook.new(saved)).award(run)


func _list() -> void:
	_t.that(Badges.ALL.size() == 12, "there are twelve badges, not %d" % Badges.ALL.size())
	var keys := {}
	var names := {}
	for b: Dictionary in Badges.ALL:
		keys[b.key] = true
		names[b.name] = true
	_t.that(keys.size() == 12 and names.size() == 12, "no two are the same")
	_t.that(_wins({}).is_empty(), "nobody starts with one")
	for b: Dictionary in Badges.ALL:
		_t.that(Pin.FACES.has(b.key) and Pin.new().has_method("_" + b.key), "there is a pin for " + b.name)
		_t.that(Ink.medium.get_multiline_string_size(b.what, HORIZONTAL_ALIGNMENT_LEFT, 168.0, 19).y < Ink.medium.get_height(19) * 2.5, "what it is for fits on two lines: " + b.what)


func _runs() -> void:
	_t.that(_wins(_run()) == ["full"], "a full load wins its badge, %s" % [_wins(_run())])
	_t.that(_wins(_run({"aboard": 13, "lost": {"cheese": 1}})).is_empty(), "with one piece less there is none")
	_t.that(_wins(_run({"delivered": false})).is_empty(), "nor for a load that did not arrive")
	_t.that(_wins(_run({"over": false, "delivered": false})).is_empty(), "nor for giving up")

	_t.that("jump" in _wins(_run({"farthest": 12.6})), "13 m on the note is a long jump")
	_t.that(not "jump" in _wins(_run({"farthest": 12.4})), "12 m is not")
	_t.that(not "jump" in _wins(_run({"farthest": 21.0, "aboard": 13})), "nor is any that costs a piece")

	var herd := {"carried": {"goat": 10}, "aboard": 10, "total": 10}
	_t.that("calm" in _wins(_run(herd.merged({"fright": 0.3}))), "a calm herd wins its badge")
	_t.that(not "calm" in _wins(_run(herd.merged({"fright": 0.34}))), "not once a goat has bleated")
	_t.that(not "calm" in _wins(_run(herd.merged({"aboard": 9, "lost": {"goat": 1}}))), "nor when one is missing")
	_t.that("calm" in _wins(_run({"carried": {"goat": 5, "churn": 3}, "aboard": 7, "total": 8, "lost": {"churn": 1}})), "goats do not care about a churn")
	_t.that(not "calm" in _wins(_run()), "and there have to be goats")

	_t.that("eggs" in _wins(_run({"carried": {"crate": 8, "churn": 4}, "aboard": 11, "total": 12, "lost": {"churn": 1}})), "every crate whole wins its badge")
	_t.that(not "eggs" in _wins(_run({"carried": {"crate": 8, "churn": 4}, "aboard": 11, "total": 12, "lost": {"crate": 1}})), "one broken crate does not")
	_t.that(not "eggs" in _wins(_run()), "and there have to be eggs")

	var vat := {"carried": {"milk": 900}, "aboard": 90, "total": 90}
	_t.that("milk" in _wins(_run(vat)), "all the milk wins its badge")
	_t.that(not "milk" in _wins(_run(vat.merged({"aboard": 89, "lost": {"milk": 10}}, true))), "ten litres less do not")
	_t.that(not "milk" in _wins(_run()), "and there has to be milk")

	_t.that("wind" in _wins(_run({"windy": true})), "a full load over a windy bridge wins its badge")
	_t.that(not "wind" in _wins(_run({"windy": true, "aboard": 13})), "one piece in the river does not")

	_t.that("one" in _wins(_run({"aboard": 1})), "a single piece wins its badge")
	_t.that(not "one" in _wins(_run({"aboard": 2})) and not "one" in _wins(_run({"aboard": 0, "delivered": false})), "two do not, and none does not")
	_t.that(not "one" in _wins(_run(vat.merged({"aboard": 1}, true))), "ten litres of milk are no piece")


## Badges that take more than one haul.
func _sums() -> void:
	for kind: Array in [["night", "hour", "night"], ["winter", "look", "winter"]]:
		var saved := ConfigFile.new()
		var badges := Badges.new(saved, Logbook.new(saved))
		var hauls := Hauls.ALL.filter(func(h: Dictionary) -> bool: return h[kind[1]] == kind[2])
		_t.that(hauls.size() >= 4, "%d hauls for %s" % [hauls.size(), kind[0]])
		for h: Dictionary in hauls.slice(1):
			saved.set_value(h.name, "medal", 1)
		_t.that(badges.award().is_empty(), "one haul is missing for " + kind[0])
		_t.that(badges.note(kind[0]) == "%d of %d hauls" % [hauls.size() - 1, hauls.size()], "and the page says so: " + badges.note(kind[0]))
		saved.set_value(hauls[0].name, "medal", 1)
		_t.that(badges.award() == [kind[0]], "any medal on all of them wins " + kind[0])
	var file := ConfigFile.new()
	var book := Logbook.new(file)
	var all := Badges.new(file, book)
	for h in Hauls.ALL:
		file.set_value(h.name, "medal", 3)
	file.set_value("Scree Pass", "medal", 2)
	_t.that(not "gold" in all.award() and all.note("gold") == "20 of 21 hauls", "one silver is not all gold, " + all.note("gold"))
	file.set_value("Scree Pass", "medal", 3)
	_t.that(all.award() == ["gold"], "gold on every haul is")
	book.add(_run({"aloft": 599.0, "flights": 300, "lost": {"goat": 99}}))
	_t.that(all.award().is_empty() and all.note("flyer") == "9 min 59 s of 10 min" and all.note("goats") == "99 of 100", "ten minutes and a hundred goats are what it takes, %s, %s" % [all.note("flyer"), all.note("goats")])
	book.add(_run({"over": false, "delivered": false, "aloft": 1.0, "flights": 1, "lost": {"goat": 3}}))
	_t.that(all.award() == ["flyer", "goats"], "and a haul that was given up counts too")


## A badge is won once, and stays.
func _keeps() -> void:
	var saved := ConfigFile.new()
	var badges := Badges.new(saved, Logbook.new(saved))
	badges.award()
	_t.that(not saved.has_section(Badges.CHAPTER) and badges.count() == 0, "nothing is written before the first one")
	_t.that(badges.note("full") == "", "a badge for one haul has nothing to count")
	_t.that(badges.award(_run()) == ["full"] and badges.award(_run()).is_empty(), "nobody wins the same one twice")
	saved.save(FILE)
	var again := ConfigFile.new()
	again.load(FILE)
	DirAccess.remove_absolute(FILE)
	badges = Badges.new(again, Logbook.new(again))
	_t.that(badges.has("full") and not badges.has("jump") and badges.count() == 1, "it is still there the next day")
	_t.that(badges.note("full").ends_with(str(Time.get_date_dict_from_system().year)), "with the day it was won, " + badges.note("full"))
	again.set_value(Badges.CHAPTER, "gold", "2026-03-07")
	_t.that(badges.has("gold") and badges.note("gold") == "7 March 2026", "even if there are more hauls by now")
