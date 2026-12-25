class_name Logbook
extends RefCounted
## What all hauls together came to. It has a chapter of its own in the file with the medals.

const CHAPTER := "logbook"
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const NONE := "None yet"

var _file: ConfigFile


func _init(file: ConfigFile) -> void:
	_file = file


## Everything of one kind so far.
func sum(what: String) -> float:
	return _file.get_value(CHAPTER, what, 0.0)


func _add(what: String, more: float) -> void:
	_file.set_value(CHAPTER, what, sum(what) + more)


## Writes down one run, as told by Haul.account.
func add(run: Dictionary) -> void:
	if since() == "":
		_file.set_value(CHAPTER, "since", Time.get_date_string_from_system())
	_add("driven", 1)
	if run.over:
		_add("delivered" if run.delivered else "lost", 1)
	for what: String in ["metres", "seconds", "aloft", "flights"]:
		_add(what, run[what])
	if run.farthest > sum("farthest"):
		_file.set_value(CHAPTER, "farthest", run.farthest)
		_file.set_value(CHAPTER, "farthest_on", run.name)
	for kind: String in run.lost:
		_add("lost_" + kind, run.lost[kind])


## The day of the first line, or nothing.
func since() -> String:
	return date(str(_file.get_value(CHAPTER, "since", "")))


## A day as it is kept, 2026-03-07, in words.
static func date(kept: String) -> String:
	var day := kept.split("-")
	if day.size() != 3:
		return ""
	return "%d %s %d" % [int(day[2]), MONTHS[clampi(int(day[1]), 1, 12) - 1], int(day[0])]


## The lines of the page, each a label and what it says.
func rows() -> Array:
	var driven := int(sum("driven"))
	var ends := [int(sum("delivered")), int(sum("lost"))]
	var flights := int(sum("flights"))
	return [
		["Hauls", "%s delivered, %s lost, %s given up" % [many(ends[0]), many(ends[1]), many(driven - ends[0] - ends[1])] if driven else NONE],
		["Medals", _medals()],
		["On the road", "%s in %s" % [way(sum("metres")), span(sum("seconds"))] if driven else NONE],
		["In the air", "%s, in %s flight%s" % [span(sum("aloft")), many(flights), "" if flights == 1 else "s"] if flights else NONE],
		["Longest flight", "%.0f m, on %s" % [sum("farthest"), _file.get_value(CHAPTER, "farthest_on", "")] if flights else NONE],
	]


## What fell off, broke, ran over or jumped out, each a name and a number.
func lost() -> Array:
	var all := []
	for kind: String in Cargo.NAMES:
		all.append([Cargo.NAMES[kind], many(int(sum("lost_" + kind)))])
	all.append(["Litres of milk", many(int(sum("lost_milk")))])
	return all


## The medals are those of the hauls, so the ones from before there was a logbook count as well.
func _medals() -> String:
	var won := [0, 0, 0, 0]
	for h in Hauls.ALL:
		won[clampi(_file.get_value(h.name, "medal", 0), 0, 3)] += 1
	var parts := PackedStringArray()
	for medal in [Manifest.Medal.GOLD, Manifest.Medal.SILVER, Manifest.Medal.BRONZE]:
		if won[medal] > 0:
			parts.append("%d %s" % [won[medal], Ink.MEDAL_NAMES[medal].to_lower()])
	if parts.is_empty():
		return "%s, of %d" % [NONE, Hauls.ALL.size()]
	return "%d of %d: %s" % [Hauls.ALL.size() - won[0], Hauls.ALL.size(), ", ".join(parts)]


## A distance in words.
static func way(metres: float) -> String:
	if metres < 999.5:
		return "%.0f m" % metres
	if metres < 99_950.0:
		return "%.1f km" % (metres / 1000.0)
	return many(roundi(metres / 1000.0)) + " km"


## A length of time in words.
static func span(seconds: float) -> String:
	var s := int(seconds)
	if s < 60:
		return "%d s" % s
	if s < 3600:
		return "%d min %d s" % [s / 60, s % 60]
	return "%s h %d min" % [many(s / 3600), s / 60 % 60]


## A number with a comma at every thousand.
static func many(n: int) -> String:
	var text := str(n)
	for i in range(text.length() - 3, 0, -3):
		text = text.insert(i, ",")
	return text
