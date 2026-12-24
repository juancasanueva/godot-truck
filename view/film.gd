class_name Film
extends Control
## The frame around a moment that is shown again: dark bars, what was lost, and the key that ends it.

const BAR := 74.0

var caption := ""
var pad := false

var _on := false
## How far the bars are in, and how dark the cut between two pictures still is.
var _in := 0.0
var _dark := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func roll(caption_: String, pad_: bool) -> void:
	caption = caption_
	pad = pad_
	_on = true
	_dark = 1.0
	show()


func close() -> void:
	_on = false
	_dark = 1.0


func _process(dt: float) -> void:
	if not visible:
		return
	# The film runs slowly, its frame does not.
	var real := dt / maxf(Engine.time_scale, 0.01)
	_in = move_toward(_in, 1.0 if _on else 0.0, real / 0.35)
	_dark = maxf(_dark - real / 0.30, 0.0)
	if not _on and _in <= 0.0 and _dark <= 0.0:
		hide()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.02, _dark))
	var bar := BAR * smoothstep(0.0, 1.0, _in)
	draw_rect(Rect2(0, 0, size.x, bar), Color(0.02, 0.02, 0.02))
	draw_rect(Rect2(0, size.y - bar, size.x, bar), Color(0.02, 0.02, 0.02))
	var y := size.y - bar + 48.0
	Ink.write(self, Ink.bold, Vector2(44, y), caption, 32, Color(Ink.CREAM, _in))
	var word := "Skip"
	var key := "A" if pad else "Enter"
	var x := size.x - 44 - Ink.semi.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	Ink.write(self, Ink.semi, Vector2(x, y - 1), word, 25, Color(Ink.CREAM, _in))
	Ink.key(self, Vector2(x - 12 - Ink.key_width(key), y - 1), key, _in)
