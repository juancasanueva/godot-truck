class_name Gusts
extends Node3D
## Bridges on which the wind comes in gusts. When it blows depends on nothing but the time of the run,
## so that every try meets the same wind.

## Seconds from one gust to the next, and for how long one rises, blows and falls.
const CYCLE := 11.5
const RISE := 0.6
const HOLD := 2.0
const FALL := 1.0
## The windsock knows it this many seconds before.
const EARLY := 1.1
## The push of a full gust, as an acceleration in m/s2, and where it goes: across the road, a little
## back, and up, as wind does that comes out of a gorge.
const PUSH := 9.0
const WAY := Vector3(-0.34, 0.3, 0.94)
## What the windsock and the dust show is turned further along the road, where the camera sees it better.
const SEEN := Vector3(-0.72, 0.03, 0.69)
## It takes hold of a piece this far above its middle.
const HIGH := 0.2
## How much fear a full gust puts into a goat in a second.
const FRIGHT := 0.22

## From, to, and how strong the wind is there.
var spans: Array[Vector3] = []
var socks: Array[Windsock] = []
var clock := 0

## For every bridge the streaks and the clouds, and their skins.
var _air: Array[MultiMeshInstance3D] = []
var _powder: Array[ShaderMaterial] = []


## How hard it blows on a bridge, from 0 to 1, some seconds into the run.
static func blow(seconds: float, number: int) -> float:
	var at := fposmod(seconds - 4.0 - number * 3.7, CYCLE)
	return smoothstep(0.0, RISE, at) * smoothstep(RISE + HOLD + FALL, RISE + HOLD, at)


## What the windsock shows: the gust, and that one is on its way.
static func warn(seconds: float, number: int) -> float:
	return maxf(blow(seconds, number), 0.55 * blow(seconds + EARLY, number))


## `look` says what the wind carries along, and `make_view` gives the mast. Without a ground there is
## only the push.
func build(road: RouteProfile, ground: RouteGround = null, look := {}, make_view := Callable()) -> void:
	spans = road.winds
	if ground == null:
		return
	for span in spans:
		var sock := Windsock.new(make_view.call("mast"))
		var x := span.x - 2.6
		sock.position = Vector3(x, ground.height(x, -3.3), -3.3)
		add_child(sock)
		socks.append(sock)
		var white: bool = look.snowed > 0.0
		_carry(road, span, {"tint": Color(0.93, 0.96, 1.0) if white else look.dust.lightened(0.25), "strength": 0.8 if white else 0.55}, 900)
		_carry(road, span, {"tint": Color(0.90, 0.94, 1.0) if white else look.dust.lerp(Color(0.8, 0.8, 0.8), 0.4), "strength": 0.30 if white else 0.15, "size": Vector2(2.4, 2.4), "soft": true, "puff": Dust._soft()}, 90)
	show_at(0.0)


## Fills the air over a bridge with streaks or clouds that are only seen when it blows.
func _carry(road: RouteProfile, span: Vector3, values: Dictionary, count: int) -> void:
	var room := Vector3((span.y - span.x) * 0.5 + 7.0, 2.6, 8.0)
	var x := (span.x + span.y) * 0.5
	var middle := Vector3(x, road.height(x) + 1.7, 0.5)
	var skin := Materials.shader("res://scenery/wind/drift.gdshader", values.merged({"room": room, "middle": middle, "wind": SEEN * 15.0}))
	var quad := QuadMesh.new()
	quad.material = skin
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = count
	var luck := RandomNumberGenerator.new()
	luck.seed = count
	for i in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(luck.randf(), luck.randf(), luck.randf(), luck.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.custom_aabb = AABB(middle - room, room * 2.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	_air.append(node)
	_powder.append(skin)


func reset() -> void:
	clock = 0
	show_at(0.0)


## One tick of the run: pushes whatever stands on a windy bridge.
func tick(cargo: Cargo) -> void:
	clock += 1
	for i in spans.size():
		var hard := force(i)
		if hard > 0.0:
			_push(spans[i], hard, cargo)
	show_at(clock)


func _push(span: Vector3, hard: float, cargo: Cargo) -> void:
	var home := cargo.truck.global_transform.affine_inverse()
	for body in cargo.items:
		var at := body.global_position
		if at.x < span.x or at.x > span.y or body.freeze:
			continue
		# The sides of the bed give some shelter, and the higher a piece stands, the more it catches.
		var up := (home * at).y - Truck.BED.position.y
		var open := lerpf(0.65, 1.0, smoothstep(0.1, 0.75, up)) if cargo.truck.global_position.distance_to(at) < 4.0 else 0.6
		body.sleeping = false
		body.apply_force(WAY * PUSH * span.z * hard * open * body.mass, Vector3.UP * HIGH)
	for goat in cargo.herd:
		if goat.global_position.x > span.x and goat.global_position.x < span.y:
			goat.hear(FRIGHT * hard / Engine.physics_ticks_per_second)


## How hard it blows on a bridge right now.
func force(i: int) -> float:
	return blow(clock / Reel.RATE, i)


## How loud the wind is for somebody at this place, a little ahead of the gust.
func roar(x: float) -> float:
	var loud := 0.0
	for i in spans.size():
		var off := maxf(spans[i].x - x, x - spans[i].y)
		loud = maxf(loud, smoothstep(34.0, 4.0, off) * warn(clock / Reel.RATE + 0.3, i))
	return loud


## Shows the wind as it was at a tick of the run.
func show_at(at: float) -> void:
	for i in socks.size():
		var hard := warn(at / Reel.RATE, i)
		socks[i].fill(hard)
		for k in [i * 2, i * 2 + 1]:
			_powder[k].set_shader_parameter("force", hard)
			_air[k].visible = hard > 0.0
