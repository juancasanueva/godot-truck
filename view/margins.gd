class_name Margins
extends RefCounted
## The part of the screen that no notch, round corner or home indicator gets in the way of.

## Shares of the screen that are taken: left, top, right, bottom. Tests and previews put those of a phone here.
static var pretend := Vector4.ZERO


static func of(view: Viewport) -> Rect2:
	var all := view.get_visible_rect()
	var taken := pretend
	if OS.has_feature("mobile"):
		var window := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
		var safe := window.intersection(Rect2(DisplayServer.get_display_safe_area()))
		if safe.has_area():
			var from := (safe.position - window.position) / window.size
			var to := (window.end - safe.end) / window.size
			taken = Vector4(from.x, from.y, to.x, to.y)
	return Rect2(all.position + all.size * Vector2(taken.x, taken.y), all.size * Vector2(1.0 - taken.x - taken.z, 1.0 - taken.y - taken.w))
