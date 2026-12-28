class_name Board
extends Control
## A sheet of paper beside the signs: what the game is, who made what, the licenses, the logbook, or the badges.

const PAGE := "https://github.com/juancasanueva/godot-truck"
const PRIVACY := "https://runaway-rind.juancasanueva.com/privacy"
const LICENSE := "res://LICENSE"
const FONT_LICENSE := "res://view/fonts/OFL.txt"
const ABOUT := Vector2(640, 660)
const LOG := Vector2(640, 700)
const PINS := Vector2(820, 812)
const READER := Vector2(820, 740)
const INK := Color(0.13, 0.14, 0.20)
const EDGE := 54.0
## Where the second column begins, and how wide it is.
const COLUMN := 214.0
## How fast held keys move the text.
const PACE := 900.0
## Numbers side by side below the rows.
const ACROSS := 3
## Badges side by side, and how tall each row is.
const IN_ROW := 4
const ROW := 202.0

## Whether it shows the licenses.
var reading := false
## Whether a finger can move it.
var fingers := false
## Whether the hint below the licenses names the finger, or the keys.
var by_hand := false:
	set(on):
		if on != by_hand:
			by_hand = on
			queue_redraw()
## How low its lower end may hang on the screen.
var floor_ := INF
## The small line on top, the name of the page, and what it is about.
var _top := ""
var _title := ""
var _lead := ""
var _rows: Array = []
## Numbers with their names, and what they have in common.
var _counts: Array = []
var _counted := ""
var _top_edge := 0.0
## Set while the page shows badges.
var _badges: Badges
var _text := RichTextLabel.new()
## How fast the text still slides after a finger has pushed it.
var _slide := 0.0
## How fast the finger on it is moving it now.
var _flick := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.position = Vector2(EDGE, 40)
	_text.size = READER - Vector2(EDGE + 30.0, 40 + 78)
	_text.focus_mode = Control.FOCUS_NONE
	_text.add_theme_font_override("normal_font", Ink.medium)
	_text.add_theme_font_size_override("normal_font_size", 21)
	_text.add_theme_color_override("default_color", INK)
	var bar := _text.get_v_scroll_bar()
	for look: Array in [["scroll", 0.10], ["grabber", 0.45], ["grabber_highlight", 0.60], ["grabber_pressed", 0.75]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(INK, look[1])
		box.set_corner_radius_all(4)
		box.content_margin_left = 4.0
		box.content_margin_right = 4.0
		bar.add_theme_stylebox_override(look[0], box)
	add_child(_text)


func tell() -> void:
	reading = false
	size = ABOUT
	_badges = null
	_text.hide()
	_top = "Version " + str(ProjectSettings.get_setting("application/config/version", ""))
	_title = "Runaway Rind"
	_lead = "A tired dairy truck, a load that nobody tied down, and %d hauls over the Alps." % Hauls.ALL.size()
	_counts = []
	_rows = credits()
	show()
	queue_redraw()


## Who made what, each a label and what it says.
static func credits() -> Array:
	return [
		["Made by", "Juan Casanueva"],
		["Made with", "Godot Engine %d.%d and Blender 5.3" % [Engine.get_version_info().major, Engine.get_version_info().minor]],
		["Photographs", "Ground, bark, rocks, plants and skies are scans and photographs from Poly Haven, who give them to everyone (CC0)"],
		["Lettering", "Barlow Condensed, by The Barlow Project Authors"],
		["All the rest", "Truck, driver, loads, animals, village, mountains, music and sounds were made for this game"],
	]


func open(book: Logbook) -> void:
	reading = false
	size = LOG
	_badges = null
	_text.hide()
	_top = "Kept since " + book.since() if book.since() else "Still empty"
	_title = "Logbook"
	_lead = "What all your hauls together came to."
	_rows = book.rows()
	_counts = book.lost()
	_counted = "Lost on the way"
	show()
	queue_redraw()


func pin_up(badges: Badges) -> void:
	reading = false
	size = PINS
	_badges = badges
	_text.hide()
	_top = "%d of %d won" % [badges.count(), Badges.ALL.size()]
	_title = "Badges"
	_lead = "Things worth trying at least once."
	_rows = Badges.ALL.map(func(b: Dictionary) -> Array: return [b.name, "%s. %s" % [b.what, badges.note(b.key)]])
	_counts = []
	show()
	queue_redraw()


func read_licenses() -> void:
	reading = true
	size = READER
	if _text.get_parsed_text() == "":
		_write_licenses()
	_text.scroll_to_line(0)
	_text.show()
	show()
	queue_redraw()


## The game's own license, and every other that has to come along with it: the engine's, those of its parts, and the typeface's.
func _write_licenses() -> void:
	_part(ProjectSettings.get_setting("application/config/name"), _read(LICENSE))
	_part("Godot Engine", Engine.get_license_text())
	_part("Barlow Condensed", _read(FONT_LICENSE))
	var parts := PackedStringArray()
	for p: Dictionary in Engine.get_copyright_info():
		var owners := {}
		for part: Dictionary in p.parts:
			for owner_: String in part.copyright:
				owners["© %s (%s)" % [owner_, part.license]] = true
		parts.append(p.name + "\n" + "\n".join(owners.keys()))
	_part("Parts of Godot Engine", "\n\n".join(parts))
	var texts: Dictionary = Engine.get_license_info()
	for name: String in texts:
		_part("The license " + name, texts[name])


## Text files are only in a build when its export filter names them.
func _read(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("A license is missing: " + path)
	return text


func _part(title: String, text: String) -> void:
	_text.push_font(Ink.bold, 31)
	_text.add_text(title + "\n")
	_text.pop()
	_text.add_text(text.strip_edges() + "\n\n\n")


## Everything the sheet says, as plain text.
func words() -> String:
	if reading:
		return _text.get_parsed_text()
	var all := PackedStringArray([_top, _title, _lead])
	for r: Array in _rows + _counts:
		all.append("%s: %s" % r)
	return "\n".join(all)


func scroll() -> float:
	return _text.get_v_scroll_bar().value


## How much of the sheet hangs below the screen.
func drop() -> float:
	return maxf(position.y + size.y * scale.y - floor_, 0.0)


## A finger moves the text of the licenses, and any other sheet that is longer than the screen.
func _input(event: InputEvent) -> void:
	if not fingers or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_slide = 0.0 if event.pressed else _flick
		_flick = 0.0
	elif event is InputEventScreenDrag and get_global_rect().has_point(event.position):
		if reading:
			_text.get_v_scroll_bar().value -= event.relative.y / scale.y
			_flick = -event.velocity.y / scale.y
		else:
			_pull(event.relative.y)


## Moves a sheet that is longer than the screen.
func _pull(far: float) -> void:
	position.y = clampf(position.y + far, minf(_top_edge, floor_ - size.y * scale.y), _top_edge)


## Hangs the sheet up, between a ceiling and a floor.
func hang(right: float, ceiling: float, floor__: float) -> void:
	floor_ = floor__
	var tall := size.y * scale.y
	_top_edge = maxf(ceiling, (ceiling + floor_ - tall) * 0.5)
	position = Vector2(right - size.x * scale.x, _top_edge)


func _process(dt: float) -> void:
	if not visible:
		return
	if not reading:
		# The badges are the one sheet whose signs leave these keys free.
		if fingers and _badges:
			_pull(-Input.get_axis("ui_up", "ui_down") * PACE * dt)
		return
	var bar := _text.get_v_scroll_bar()
	bar.value += (Input.get_axis("ui_up", "ui_down") * PACE + _slide) * dt
	_slide = 0.0 if absf(_slide) < 20.0 else _slide * exp(-dt * 2.6)
	# A finger that rests before it lifts does not flick.
	_flick *= exp(-dt * 15.0)
	for step: Array in [["ui_page_up", -0.9], ["ui_page_down", 0.9]]:
		if Input.is_action_just_pressed(step[0]):
			bar.value += bar.page * step[1]


func _draw() -> void:
	Ink.paper(self, size)
	if reading:
		draw_line(Vector2(EDGE, size.y - 66), Vector2(size.x - 44, size.y - 66), Color(INK, 0.25), 1.0)
		if by_hand:
			Ink.write(self, Ink.medium, Vector2(EDGE, size.y - 24), "Slide to read on", 25, INK)
			return
		# A cream key on cream paper needs an edge.
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color(INK, 0.45)
		edge.set_corner_radius_all(7)
		draw_style_box(edge, Rect2(EDGE, size.y - 50, Ink.key_width("↑ ↓"), 36).grow(1.5))
		var wide := Ink.key(self, Vector2(EDGE, size.y - 24), "↑ ↓", 1.0)
		Ink.write(self, Ink.medium, Vector2(EDGE + wide + 14, size.y - 24), "Read on", 25, INK)
		return
	Ink.write(self, Ink.semi, Vector2(EDGE, 58), _top, 25, Color(INK, 0.72))
	Ink.write(self, Ink.bold, Vector2(EDGE - 2, 114), _title, 62, INK)
	var y := 134.0 + _block(Vector2(EDGE, 134), _lead, size.x - EDGE - 190.0, 27)
	_seal(Vector2(size.x - 104, 100))
	if _badges:
		_pins(y + 16.0)
		return
	y += 22.0
	for r: Array in _rows:
		draw_line(Vector2(EDGE, y), Vector2(size.x - 44, y), Color(INK, 0.25), 1.0)
		Ink.write(self, Ink.semi, Vector2(EDGE, y + 35), r[0], 25, Color(INK, 0.72))
		y += 9.0 + _block(Vector2(COLUMN, y + 9.0), r[1], size.x - COLUMN - 44.0, 25) + 11.0
	if _counts:
		_tally(y)


## Every badge with its name, what it is for, and how far it is or when it was won.
func _pins(y: float) -> void:
	var wide := (size.x - EDGE - 44.0) / IN_ROW
	for i in Badges.ALL.size():
		var b := Badges.ALL[i]
		var won := _badges.has(b.key)
		var at := Vector2(EDGE + wide * (i % IN_ROW), y + ROW * (i / IN_ROW))
		Pin.draw(self, at + Vector2(wide * 0.5, 44), 42.0, b.key, won)
		draw_string(Ink.bold, at + Vector2(0, 114), b.name, HORIZONTAL_ALIGNMENT_CENTER, wide, 25, Color(INK, 1.0 if won else 0.72))
		draw_multiline_string(Ink.medium, at + Vector2(6, 136), b.what, HORIZONTAL_ALIGNMENT_CENTER, wide - 12.0, 19, 2, Color(INK, 0.85))
		var lines := roundi(Ink.medium.get_multiline_string_size(b.what, HORIZONTAL_ALIGNMENT_CENTER, wide - 12.0, 19).y / Ink.medium.get_height(19))
		draw_string(Ink.semi, at + Vector2(0, 137 + lines * 22), _badges.note(b.key), HORIZONTAL_ALIGNMENT_CENTER, wide, 19, Ink.RED.darkened(0.12) if won else Color(INK, 0.6))


## Large numbers with small names below them, in columns.
func _tally(y: float) -> void:
	draw_line(Vector2(EDGE, y), Vector2(size.x - 44, y), Color(INK, 0.25), 1.0)
	Ink.write(self, Ink.semi, Vector2(EDGE, y + 35), _counted, 25, Color(INK, 0.72))
	var wide := (size.x - EDGE - 44.0) / ACROSS
	for i in _counts.size():
		var at := Vector2(EDGE + wide * (i % ACROSS), y + 95.0 + 88.0 * (i / ACROSS))
		var none: bool = _counts[i][1] == "0"
		Ink.write(self, Ink.bold, at, _counts[i][1], 50, Color(INK, 0.35) if none else Ink.RED.darkened(0.12))
		Ink.write(self, Ink.medium, at + Vector2(0, 26), _counts[i][0], 23, INK)


## Text that wraps, from its upper left corner. Returns how tall it became.
func _block(at: Vector2, text: String, wide: float, tall: int) -> float:
	draw_multiline_string(Ink.medium, at + Vector2(0, Ink.medium.get_ascent(tall)), text, HORIZONTAL_ALIGNMENT_LEFT, wide, tall, -1, INK)
	return Ink.medium.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, tall).y


## The dairy's stamp: a mountain with snow on it, inside two rings.
func _seal(at: Vector2) -> void:
	draw_set_transform(at, 0.16)
	var ink := Color(Ink.RED.darkened(0.12), 0.85)
	draw_arc(Vector2.ZERO, 66, 0, TAU, 72, ink, 4.0, true)
	draw_arc(Vector2.ZERO, 58, 0, TAU, 72, ink, 1.6, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-44, 12), Vector2(-20, -18), Vector2(-9, -6), Vector2(8, -40), Vector2(44, 12)]), ink)
	draw_colored_polygon(PackedVector2Array([Vector2(8, -34), Vector2(19, -18), Vector2(12, -21), Vector2(6, -13), Vector2(0, -18)]), Ink.CREAM)
	for line: Array in [["MURMELHORN", 32.0, 19], ["No 7", 49.0, 16]]:
		var w := Ink.bold.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2]).x
		Ink.write(self, Ink.bold, Vector2(-w * 0.5, line[1]), line[0], line[2], ink)
	draw_set_transform(Vector2.ZERO)
