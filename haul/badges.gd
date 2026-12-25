class_name Badges
extends RefCounted
## Twelve badges for things worth trying. Which ones are won, and when, has a chapter in the file with the medals.

const CHAPTER := "badges"
const ALL: Array[Dictionary] = [
	{"key": "full", "name": "Full load", "what": "Deliver a haul with nothing lost"},
	{"key": "jump", "name": "Long jump", "what": "Fly 13 m in one go and lose nothing"},
	{"key": "calm", "name": "Calm herd", "what": "Bring the goats home without frightening one"},
	{"key": "eggs", "name": "Fresh eggs", "what": "Deliver every crate of eggs whole"},
	{"key": "milk", "name": "Not a drop", "what": "Bring home all 900 litres of milk"},
	{"key": "wind", "name": "Head wind", "what": "Deliver a full load over a windy bridge"},
	{"key": "night", "name": "Night shift", "what": "Win a medal on every haul at night"},
	{"key": "winter", "name": "Winter tyres", "what": "Win a medal on every haul in the snow"},
	{"key": "gold", "name": "Gold standard", "what": "Win gold on every haul"},
	{"key": "flyer", "name": "Frequent flyer", "what": "Spend ten minutes in the air, all told"},
	{"key": "one", "name": "Better than nothing", "what": "Deliver a single piece"},
	{"key": "goats", "name": "Goats at large", "what": "Lose a hundred goats"},
]
## Metres, as rounded on the delivery note. The longest jump a full load is known to have survived was 13.6 m.
const JUMP := 13
## The fear at which a goat first bleats.
const BLEAT := 1.0 / 3.0
const ALOFT := 600.0
const GOATS := 100

var _file: ConfigFile
var _book: Logbook


func _init(file: ConfigFile, book: Logbook) -> void:
	_file = file
	_book = book


func has(key: String) -> bool:
	return _file.has_section_key(CHAPTER, key)


func count() -> int:
	return ALL.filter(func(b: Dictionary) -> bool: return has(b.key)).size()


## Looks what a run, as told by Haul.account, and all that came before it have won. Returns the new ones.
func award(run := {}) -> Array:
	var fresh := []
	for b in ALL:
		if has(b.key):
			continue
		var sum := _sum(b.key)
		if sum[0] >= sum[1] if sum else _earns(b.key, run):
			_file.set_value(CHAPTER, b.key, Time.get_date_string_from_system())
			fresh.append(b.key)
	return fresh


## The day a badge was won, or how far one has come with it.
func note(key: String) -> String:
	if has(key):
		return Logbook.date(str(_file.get_value(CHAPTER, key)))
	var sum := _sum(key)
	if sum.is_empty():
		return ""
	if key == "flyer":
		return "%s of 10 min" % Logbook.span(sum[0])
	return "%d of %d%s" % [sum[0], sum[1], "" if key == "goats" else " hauls"]


## Whether one delivery alone is enough.
static func _earns(key: String, run: Dictionary) -> bool:
	if not run.get("delivered", false):
		return false
	var all: bool = run.aboard == run.total
	match key:
		"full":
			return all
		"jump":
			return all and roundi(run.farthest) >= JUMP
		"calm":
			return run.carried.has("goat") and not run.lost.has("goat") and run.fright < BLEAT
		"eggs":
			return run.carried.has("crate") and not run.lost.has("crate")
		"milk":
			return all and run.carried.has("milk")
		"wind":
			return all and run.windy
		"one":
			return run.aboard == 1 and not run.carried.has("milk")
	return false


## For badges that take more than one haul: how much there is, and how much it takes.
func _sum(key: String) -> Array:
	match key:
		"night":
			return _medals(func(h: Dictionary) -> bool: return h.hour == "night")
		"winter":
			return _medals(func(h: Dictionary) -> bool: return h.look == "winter")
		"gold":
			return _medals(func(_h: Dictionary) -> bool: return true, Manifest.Medal.GOLD)
		"flyer":
			return [_book.sum("aloft"), ALOFT]
		"goats":
			return [_book.sum("lost_goat"), GOATS]
	return []


func _medals(which: Callable, least := Manifest.Medal.BRONZE) -> Array:
	var hauls := Hauls.ALL.filter(which)
	return [hauls.filter(func(h: Dictionary) -> bool: return _file.get_value(h.name, "medal", 0) >= least).size(), hauls.size()]
