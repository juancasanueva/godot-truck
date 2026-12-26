class_name Farewell
extends Control
## What is written over the closing scene, page by page: what all the hauls came to, what was won, and who made
## the game.

enum {TITLE, TOTALS, LOST, WON, CREDITS, THANKS}

const LEFT := 96.0
## How wide the text may be, and where the second column begins.
const WIDE := 640.0
const COLUMN := 176.0
const ACROSS := 3
## Coins and pins, from middle to middle.
const COIN := Vector2(50, 46)
const PIN := 86.0
const PINS_IN_ROW := 6
const NIGHT := Color(0.055, 0.065, 0.075)
## The letters come up between these seconds of a page. The pins follow them, one every STEP seconds.
const COMING := [1.2, 2.4]
const STEP := 0.16

## A badge has been stuck on.
signal pinned

## Where the pages begin: further in when there is a notch.
var left := LEFT
## Which page is up, for how many seconds, and how dark the picture is.
var page := -1
var age := 0.0
var dark := 1.0

var _title := ""
var _lead := ""
var _rows: Array = []
var _counts: Array = []
## The medal of every haul, and the badges that are won.
var _medals: Array[int] = []
var _pins: Array = []
var _book: Logbook
var _badges: Badges


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func open(book: Logbook, badges: Badges, medals: Array[int]) -> void:
	_book = book
	_badges = badges
	_medals = medals
	dark = 1.0
	turn(TITLE)
	show()


## Puts up another page.
func turn(page_: int) -> void:
	page = page_
	age = 0.0
	_rows = []
	_counts = []
	_lead = ""
	match page:
		TITLE:
			_title = "The Way Home"
			_lead = "Everything is delivered.\nOne goat would not get off."
		TOTALS:
			_title = "All told"
			_rows = _book.rows().filter(func(r: Array) -> bool: return r[0] != "Medals")
		LOST:
			_title = "Lost on the way"
			_counts = _book.lost()
			_lead = "Whoever finds any of it may keep it."
			if _counts.all(func(c: Array) -> bool: return c[1] == "0"):
				_lead = "Not one piece. The dairy can hardly believe it."
		WON:
			_title = "Won on the way"
			_lead = "%d of %d medals" % [_medals.filter(func(m: int) -> bool: return m > 0).size(), _medals.size()]
			_pins = Badges.ALL.filter(func(b: Dictionary) -> bool: return _badges.has(b.key)).map(func(b: Dictionary) -> String: return b.key)
		CREDITS:
			_title = "Runaway Rind"
			_rows = Board.credits()
		THANKS:
			_title = "Thank you for driving"
	queue_redraw()


## The scene goes on.
func tick(dt: float, dark_: float) -> void:
	if page == WON:
		for i in _pins.size():
			if age < _stuck(i) and age + dt >= _stuck(i):
				pinned.emit()
	age += dt
	dark = clampf(dark_, 0.0, 1.0)
	queue_redraw()


## When a pin is on.
func _stuck(i: int) -> float:
	return COMING[1] + 0.2 + i * STEP


## How much of the letters is seen.
func seen() -> float:
	return smoothstep(COMING[0], COMING[1], age)


## Everything the page says, as plain text.
func words() -> String:
	var all := PackedStringArray([_title, _lead])
	for r: Array in _rows + _counts:
		all.append("%s: %s" % r)
	if page == WON:
		all.append(_so_many())
	return "\n".join(all)


func _so_many() -> String:
	return "%d of %d badges" % [_pins.size(), Badges.ALL.size()]


func _draw() -> void:
	if seen() > 0.0:
		_shade()
		var y := 186.0
		_line(Ink.bold, Vector2(left - 3, y), _title, 82 if page in [TITLE, THANKS] else 62)
		y += 24.0
		match page:
			LOST:
				y = _tally(y + 74.0)
			WON:
				y = _won(y)
			_:
				for r: Array in _rows:
					y += 20.0
					_line(Ink.semi, Vector2(left, y + 27), r[0], 25, 0.8)
					y += maxf(_block(Vector2(left + COLUMN, y), r[1], WIDE - COLUMN, 27), 30.0)
		if _lead and page != WON:
			_block(Vector2(left, y + 14.0), _lead, WIDE, 31)
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(NIGHT, dark))


## Evening on the left side, so that the letters stand out from the sky.
func _shade() -> void:
	var edge := WIDE + left * 3.0
	var tone := Color(0.03, 0.03, 0.05, 0.50 * seen())
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(edge * 0.55, 0), Vector2(edge * 0.55, size.y), Vector2(0, size.y)]),
		PackedColorArray([tone, Color(tone, tone.a * 0.62), Color(tone, tone.a * 0.62), tone]))
	draw_polygon(PackedVector2Array([Vector2(edge * 0.55, 0), Vector2(edge, 0), Vector2(edge, size.y), Vector2(edge * 0.55, size.y)]),
		PackedColorArray([Color(tone, tone.a * 0.62), Color(tone, 0.0), Color(tone, 0.0), Color(tone, tone.a * 0.62)]))


func _line(font: Font, at: Vector2, text: String, tall: int, strong := 1.0) -> void:
	Ink.write(self, font, at, text, tall, Color(Ink.CREAM, seen() * strong), seen())


## Text that wraps, from its upper left corner. Returns how tall it became.
func _block(at: Vector2, text: String, wide: float, tall: int) -> float:
	var y := 0.0
	for part in text.split("\n"):
		var line := ""
		for word in part.split(" "):
			var more := word if line == "" else line + " " + word
			if line and Ink.semi.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x > wide:
				_line(Ink.semi, at + Vector2(0, y + Ink.semi.get_ascent(tall)), line, tall)
				y += Ink.semi.get_height(tall)
				more = word
			line = more
		_line(Ink.semi, at + Vector2(0, y + Ink.semi.get_ascent(tall)), line, tall)
		y += Ink.semi.get_height(tall)
	return y


## Large numbers with small names below them, in columns. Returns where they end.
func _tally(y: float) -> float:
	for i in _counts.size():
		var at := Vector2(left + WIDE / ACROSS * (i % ACROSS), y + 116.0 * (i / ACROSS))
		_line(Ink.bold, at, _counts[i][1], 66, 0.55 if _counts[i][1] == "0" else 1.0)
		_line(Ink.semi, at + Vector2(1, 32), _counts[i][0], 25, 0.85)
	return y + 116.0 * ceilf(_counts.size() / float(ACROSS)) - 46.0


## A coin for every haul, one column to a region, and the pins below them.
func _won(y: float) -> float:
	for i in _medals.size():
		var at := Vector2(left + 20.0 + COIN.x * (i / Hauls.PER_REGION), y + 34.0 + COIN.y * (i % Hauls.PER_REGION))
		if _medals[i] == 0:
			draw_arc(at, 14.0, 0.0, TAU, 40, Color(Ink.CREAM, 0.55 * seen()), 2.0, true)
			continue
		var metal: Color = Ink.MEDALS[_medals[i]]
		draw_circle(at + Vector2(0, 2), 18.0, Color(0, 0, 0, 0.35 * seen()), true, -1, true)
		draw_circle(at, 17.0, Color(metal.lightened(0.12), seen()), true, -1, true)
		draw_circle(at, 11.5, Color(metal.darkened(0.25), seen()), false, 2.2, true)
	y += 34.0 + COIN.y * Hauls.PER_REGION
	_line(Ink.semi, Vector2(left, y + 16.0), _lead, 31)
	y += 54.0
	for i in _pins.size():
		var on := clampf((age - _stuck(i)) / 0.14 + 1.0, 0.0, 1.0)
		if on > 0.0:
			Pin.draw(self, Vector2(left + 38.0 + PIN * (i % PINS_IN_ROW), y + 40.0 + PIN * (i / PINS_IN_ROW)), lerpf(54.0, 36.0, on), _pins[i], true)
	y += PIN * ceilf(_pins.size() / float(PINS_IN_ROW))
	_line(Ink.semi, Vector2(left, y + 34.0), _so_many(), 31)
	return y + 50.0
