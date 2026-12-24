class_name Slip
extends Control
## The delivery note at the end of a haul, with its stamp.

signal stamped

const PAPER := Vector2(470, 560)

var rows: Array = []
var heading := ""
var remark := ""
var medal := 0
var number := ""

var _age := 0.0


func show_note(haul: Haul, delivered: bool, why: String, best: bool) -> void:
	var m := haul.cargo.manifest
	var left := {"cheese": 0, "churn": 0, "crate": 0, "goat": 0, "log": 0}
	var all := left.duplicate()
	for i in haul.cargo.items.size():
		var kind: String = haul.cargo.items[i].get_meta("kind")
		all[kind] += 1
		if not m.fell(i):
			left[kind] += 1
	heading = haul.info.name
	number = "Delivery note %d" % (haul.index + 1)
	rows = []
	for line: Array in [["Cheese wheels", "cheese"], ["Milk churns", "churn"], ["Crates of eggs", "crate"], ["Goats", "goat"], ["Logs", "log"]]:
		if all[line[1]] > 0:
			rows.append([line[0], "%d of %d" % [left[line[1]], all[line[1]]]])
	if haul.cargo.milk:
		rows.append(["Milk", m.tell(m.aboard(), m.total)])
	rows.append(["On the road", Ink.clock(haul.time)])
	medal = 0
	if delivered:
		medal = m.medal(haul.time, haul.info.par)
		rows.append(["Paid", str(m.score(haul.time, haul.info.par))])
		remark = "Best so far" if best else ("Too much was lost on the way" if medal == 0 else "")
	else:
		remark = why
	_age = 0.0
	size = PAPER
	pivot_offset = PAPER * 0.5
	rotation = -0.022
	show()


func _process(dt: float) -> void:
	if visible:
		if medal > 0 and _age < 0.65 and _age + dt >= 0.65:
			stamped.emit()
		_age += dt
		queue_redraw()


func _draw() -> void:
	var slide := pow(1.0 - clampf(_age / 0.35, 0.0, 1.0), 3.0)
	draw_set_transform(Vector2(slide * 640.0, slide * 40.0), slide * 0.12)
	for i in 6:
		draw_rect(Rect2(Vector2(-i * 2.0, 4.0 + i), PAPER + Vector2(i * 4.0, i * 3.0)), Color(0, 0, 0, 0.055))
	var top := Ink.CREAM.lightened(0.25)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(PAPER.x, 0), PAPER, Vector2(0, PAPER.y)]), PackedColorArray([top, Ink.CREAM, Ink.CREAM.darkened(0.05), Ink.CREAM]))
	# Two punched holes and a fold.
	for y: float in [170.0, 390.0]:
		draw_circle(Vector2(24, y), 8.0, Color(0.16, 0.17, 0.15, 0.85), true, -1, true)
		draw_arc(Vector2(24, y), 8.5, 0, TAU, 24, Color(0.6, 0.56, 0.48), 1.0, true)
	draw_line(Vector2(0, 283), Vector2(PAPER.x, 281), Color(0.70, 0.66, 0.56, 0.4), 1.0)
	draw_line(Vector2(0, 284.5), Vector2(PAPER.x, 282.5), Color(1, 1, 1, 0.5), 1.0)
	var ink := Color(0.13, 0.14, 0.20)
	Ink.write(self, Ink.semi, Vector2(54, 58), number, 25, Color(ink, 0.72))
	Ink.write(self, Ink.bold, Vector2(52, 112), heading, 56, ink)
	var y := 172.0
	for r: Array in rows:
		Ink.write(self, Ink.medium, Vector2(54, y), r[0], 29, ink)
		var w := Ink.semi.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		Ink.write(self, Ink.semi, Vector2(PAPER.x - 44 - w, y), r[1], 32, ink)
		draw_line(Vector2(54, y + 12), Vector2(PAPER.x - 44, y + 12), Color(ink, 0.25), 1.0)
		y += 52.0
	if remark:
		Ink.write(self, Ink.semi, Vector2(54, y + 8), remark, 27, Ink.RED)
	if medal > 0:
		_stamp(Vector2(PAPER.x - 118, 452), clampf((_age - 0.55) / 0.12, 0.0, 1.0))
	draw_set_transform(Vector2.ZERO)


func _stamp(at: Vector2, down: float) -> void:
	if down <= 0.0:
		return
	var big := lerpf(1.7, 1.0, down)
	draw_set_transform(at, -0.20, Vector2(big, big))
	var ink := Color(Ink.MEDALS[medal].darkened(0.38 if medal != 2 else 0.5), 0.88 * down)
	draw_arc(Vector2.ZERO, 76, 0, TAU, 72, ink, 5.0, true)
	draw_arc(Vector2.ZERO, 66, 0, TAU, 72, ink, 1.8, true)
	var text: String = Ink.MEDAL_NAMES[medal]
	var w := Ink.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	Ink.write(self, Ink.bold, Vector2(-w * 0.5, 15), text, 46, ink)
	for i in 12:
		var a := i * TAU / 12.0
		draw_line(Vector2.from_angle(a) * 54, Vector2.from_angle(a) * 61, ink, 3.0, true)

