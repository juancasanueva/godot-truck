extends SceneTree
## What all hauls together came to, and how it reads on paper: godot --headless -s tests/logbook.gd

const FILE := "user://logbook_test.cfg"

var _t := Check.new()


func _init() -> void:
	_empty()
	_adds()
	_reads()
	_t.finish(self)


func _run(more := {}) -> Dictionary:
	var run := {"name": "Hayloft Run", "delivered": false, "over": false, "metres": 100.0, "seconds": 10.0,
		"aloft": 0.0, "flights": 0, "farthest": 0.0, "lost": {}}
	run.merge(more, true)
	return run


## The text beside a label.
func _row(book: Logbook, label: String) -> String:
	for r: Array in book.rows():
		if r[0] == label:
			return r[1]
	return ""


func _lost(book: Logbook) -> Dictionary:
	var all := {}
	for line: Array in book.lost():
		all[line[0]] = line[1]
	return all


func _empty() -> void:
	var saved := ConfigFile.new()
	saved.set_value("Hayloft Run", "medal", 3)
	saved.set_value("Milk Round", "medal", 1)
	saved.set_value("Scree Pass", "medal", 3)
	var book := Logbook.new(saved)
	_t.that(book.since() == "", "a new logbook has no first day, not " + book.since())
	_t.that(not saved.has_section(Logbook.CHAPTER), "reading it writes nothing")
	_t.that(_row(book, "Medals") == "3 of %d: 2 gold, 1 bronze" % Hauls.ALL.size(), "medals from before count, " + _row(book, "Medals"))
	for label: String in ["Hauls", "On the road", "In the air", "Longest flight"]:
		_t.that(_row(book, label) == "None yet", "but nothing else does, %s: %s" % [label, _row(book, label)])
	_t.that(_lost(book).values().all(func(n: String) -> bool: return n == "0"), "and nothing is lost")
	_t.that(_row(Logbook.new(ConfigFile.new()), "Medals") == "None yet, of %d" % Hauls.ALL.size(), "nobody starts with medals")


func _adds() -> void:
	var saved := ConfigFile.new()
	var book := Logbook.new(saved)
	book.add(_run({"delivered": true, "over": true, "metres": 520.0, "seconds": 61.5, "aloft": 4.5, "flights": 5, "farthest": 17.4, "lost": {"cheese": 2, "churn": 1}}))
	book.add(_run({"name": "Scree Pass", "over": true, "metres": 300.0, "seconds": 40.0, "aloft": 2.0, "flights": 1, "farthest": 21.6, "lost": {"cheese": 8, "goat": 3}}))
	book.add(_run({"name": "Moon Milk", "farthest": 12.0, "flights": 1, "aloft": 0.8, "lost": {"milk": 1240}}))
	saved.save(FILE)
	var again := ConfigFile.new()
	again.load(FILE)
	DirAccess.remove_absolute(FILE)
	book = Logbook.new(again)
	_t.that(_row(book, "Hauls") == "1 delivered, 1 lost, 1 given up", "every haul ends one way, " + _row(book, "Hauls"))
	_t.that(_row(book, "On the road") == "920 m in 1 min 51 s", "metres and seconds add up, " + _row(book, "On the road"))
	_t.that(_row(book, "In the air") == "7 s, in 7 flights", "so do flights, " + _row(book, "In the air"))
	_t.that(_row(book, "Longest flight") == "22 m, on Scree Pass", "the longest one keeps its place, " + _row(book, "Longest flight"))
	_t.that(_lost(book) == {"Cheese wheels": "10", "Milk churns": "1", "Crates of eggs": "0", "Goats": "3", "Logs": "0", "Litres of milk": "1,240"}, "what was lost adds up by its kind, %s" % _lost(book))
	var today := Time.get_date_dict_from_system()
	_t.that(book.since().begins_with("%d " % today.day) and book.since().ends_with(" %d" % today.year), "the first day is kept, " + book.since())
	var first: String = again.get_value(Logbook.CHAPTER, "since")
	again.set_value(Logbook.CHAPTER, "since", "2026-03-07")
	book.add(_run())
	_t.that(book.since() == "7 March 2026" and first != "", "and stays the first, " + book.since())


## Small and large numbers, as a person would write them.
func _reads() -> void:
	for pair: Array in [[0.0, "0 m"], [999.4, "999 m"], [999.8, "1.0 km"], [12_440.0, "12.4 km"], [99_960.0, "100 km"], [1_234_567.0, "1,235 km"]]:
		_t.that(Logbook.way(pair[0]) == pair[1], "%.1f m reads %s, not %s" % [pair[0], pair[1], Logbook.way(pair[0])])
	for pair: Array in [[0.0, "0 s"], [59.9, "59 s"], [60.0, "1 min 0 s"], [3599.0, "59 min 59 s"], [3600.0, "1 h 0 min"], [90_061.0, "25 h 1 min"]]:
		_t.that(Logbook.span(pair[0]) == pair[1], "%.1f s reads %s, not %s" % [pair[0], pair[1], Logbook.span(pair[0])])
	for pair: Array in [[7, "7"], [999, "999"], [1000, "1,000"], [1_234_567, "1,234,567"]]:
		_t.that(Logbook.many(pair[0]) == pair[1], "%d reads %s, not %s" % [pair[0], pair[1], Logbook.many(pair[0])])
	var book := Logbook.new(ConfigFile.new())
	book.add(_run({"flights": 1, "aloft": 0.6, "farthest": 6.0}))
	_t.that(_row(book, "In the air") == "0 s, in 1 flight", "one flight is one flight, " + _row(book, "In the air"))
