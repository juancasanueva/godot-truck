class_name Pools
extends RefCounted
## Where rain stands on the road: one puddle in every level place. They are seen and heard, but do
## not hold a truck back.

const STEP := 0.25
## One in every so many metres, if the road has a place for it.
const APART := 15.0
## The steepest road that still holds water.
const LEVEL := 0.13

## The middle of each puddle along the road, and half its length.
var spots: Array[Vector2] = []
var from := 0.0
var span := 1.0


func _init(road: RouteProfile, seed_: int, start: float) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_ + 11
	span = road.length
	var x := start
	while x < road.length - 6.0:
		var best := NAN
		var low := INF
		var at := x
		while at < minf(x + APART - 5.0, road.length - 6.0):
			var dip := road.height(at) - (road.height(at - 3.0) + road.height(at + 3.0)) * 0.5
			if dip < low and holds(road, at):
				low = dip
				best = at
			at += 0.5
		var half := luck.randf_range(1.1, 2.2)
		if not is_nan(best):
			spots.append(Vector2(best, half))
		x += APART + luck.randf_range(-2.0, 5.0)


static func holds(road: RouteProfile, x: float) -> bool:
	for i in range(-2, 3):
		var at := x + i * 0.5
		if absf(road.slope(at)) > LEVEL or road.height(at) - road.bed(at) > 0.05 or road.mire(at) > 0.0 or road.broken(at):
			return false
	return true


## How deep the water is, from 0 at the edge to 1 in the middle.
func depth(x: float) -> float:
	for spot in spots:
		var off := absf(x - spot.x) / spot.y
		if off < 1.0:
			return minf((1.0 - off) * 2.0, 1.0)
	return 0.0


## The same along the whole road, for the ground to look up.
func strip() -> ImageTexture:
	var image := Image.create(int(span / STEP), 1, false, Image.FORMAT_R8)
	for i in image.get_width():
		image.set_pixel(i, 0, Color(depth(from + (i + 0.5) * STEP), 0.0, 0.0))
	return ImageTexture.create_from_image(image)
