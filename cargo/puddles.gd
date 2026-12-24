class_name Puddles
extends Node3D
## Milk on the road, where it ran over. Every puddle knows when it was made, so that a film of the run
## does not show it too early.

const MOST := 40
## Spills closer together than this make one puddle grow.
const NEAR := 0.9

static var _wet: Texture2D

var _all: Array[Decal] = []
var _when := PackedFloat32Array()


## A blot with a ragged edge and drops around it.
static func _blot() -> Texture2D:
	if _wet == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.018
		n.fractal_octaves = 3
		var fine := FastNoiseLite.new()
		fine.seed = 9
		fine.frequency = 0.11
		var image := Image.create(192, 192, true, Image.FORMAT_RGBA8)
		for y in 192:
			for x in 192:
				var d := Vector2(x - 95.5, y - 95.5).length() / 95.5
				var pool := smoothstep(0.62, 0.50, d + n.get_noise_2d(x, y) * 0.50)
				var spots := smoothstep(0.46, 0.52, fine.get_noise_2d(x, y)) * smoothstep(0.98, 0.70, d)
				image.set_pixel(x, y, Color(0.90, 0.87, 0.78, maxf(pool, spots) * 0.86))
		image.generate_mipmaps()
		_wet = ImageTexture.create_from_image(image)
	return _wet


## Pours some milk on the ground at a place, at a tick of the run.
func add(at: Vector3, slope: float, tick: float) -> void:
	if not _all.is_empty() and _all[-1].position.distance_to(at) < NEAR and _all[-1].size.x < 2.2:
		_all[-1].size *= Vector3(1.06, 1.0, 1.05)
		return
	if _all.size() >= MOST:
		_all.pop_front().queue_free()
		_when.remove_at(0)
	var d := Decal.new()
	d.texture_albedo = _blot()
	d.size = Vector3(0.8 + fposmod(_all.size() * 0.37, 0.5), 0.5, 0.7 + fposmod(_all.size() * 0.61, 0.5))
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	d.normal_fade = 0.3
	d.distance_fade_enabled = true
	d.distance_fade_begin = 45.0
	d.distance_fade_length = 15.0
	d.transform = Transform3D(Basis(Vector3.BACK, slope) * Basis(Vector3.UP, _all.size() * 2.4), at)
	d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(d)
	_all.append(d)
	_when.append(tick)


func show_at(tick: float) -> void:
	for i in _all.size():
		_all[i].visible = _when[i] <= tick
