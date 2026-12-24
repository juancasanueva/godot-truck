class_name TruckView
extends Node3D
## What the player sees of the truck. The physics in Truck decide where every part goes.

## The lamps in the order the model file holds them, near and far side.
const LENSES := ["Lens", "Amber", "Lens", "Amber", "Fog lens", "Fog lens", "Red lens", "Red lens"]
const HEAD := Vector3(1.32, 1.84, 0.50)

var truck: Truck
var _wheels: Array[MeshInstance3D] = []
var _axles: Array[MeshInstance3D] = []
var _head: Node3D
var _nod := Vector2.ZERO
var _nod_speed := Vector2.ZERO
var _last := Vector3.ZERO
var _lamps: Array[Light3D] = []
var _glows := {}


func dress(truck_: Truck, look: Dictionary) -> void:
	truck = truck_
	var models := Materials.meshes("res://truck/truck.glb")
	for name: String in ["Cab", "Frame", "Bed", "Crew"]:
		_part(models[name], Materials.skin("res://truck/skin/" + name), self)
	var paint := Materials.skin("res://truck/skin/Cab")
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.35
	paint.clearcoat_roughness = 0.25
	_head = Node3D.new()
	_head.position = HEAD
	add_child(_head)
	_part(models["Head"], Materials.skin("res://truck/skin/Head"), _head).position = -HEAD
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.10, 0.12, 0.115, 0.16)
	glass.roughness = 0.06
	glass.metallic = 0.0
	glass.metallic_specular = 0.75
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(models["Glass"], glass, self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lights(models["Lamps"], look.lamps, look.dark or look.veiled)
	for w in truck.wheels:
		var wheel := _part(models["Wheel"], Materials.skin("res://truck/skin/Wheel"), self)
		_wheels.append(wheel)
	for x: float in Truck.AXLES:
		_axles.append(_part(models["Axle"], Materials.skin("res://truck/skin/Axle"), self))
	_place(1.0)


func _part(mesh: Mesh, skin: Material, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = skin
	parent.add_child(node)
	return node


func _lights(mesh: Mesh, on: bool, dark: bool) -> void:
	var node := _part(mesh, null, self)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		var name: String = LENSES[i]
		var tint: Color = {"Amber": Color(0.95, 0.42, 0.05), "Fog lens": Color(0.95, 0.80, 0.38), "Red lens": Color(0.62, 0.03, 0.02)}.get(name, Color(0.86, 0.87, 0.84))
		if _glows.has(name):
			node.set_surface_override_material(i, _glows[name])
			continue
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.roughness = 0.12
		m.metallic_specular = 0.7
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = 0.0
		_glows[name] = m
		node.set_surface_override_material(i, m)
	if not on:
		return
	_glows["Lens"].emission_energy_multiplier = 5.0
	_glows["Red lens"].emission_energy_multiplier = 1.0
	for side: float in [-0.7, 0.7]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(2.52, 1.155, side)
		beam.rotation = Vector3(0.0, -PI / 2.0, 0.0)
		beam.rotate_object_local(Vector3.RIGHT, -0.06)
		beam.light_color = Color(1.0, 0.86, 0.62)
		beam.light_energy = 14.0 if dark else 5.0
		beam.spot_range = 46.0 if dark else 24.0
		beam.spot_angle = 27.0 if dark else 24.0
		beam.spot_attenuation = 0.9 if dark else 1.2
		beam.light_volumetric_fog_energy = 1.6 if dark else 2.0
		# One shadow is enough: the two beams nearly cover each other.
		beam.shadow_enabled = dark and side > 0.0
		beam.shadow_blur = 1.5
		add_child(beam)
		_lamps.append(beam)
	if dark:
		_small_lamps()


## At night a lamp over the bed shows the load, and the tail lights redden the road.
func _small_lamps() -> void:
	for lamp: Array in [[Vector3(0.62, 2.62, 0.0), Color(1.0, 0.78, 0.50), 0.9, 4.2], [Vector3(-2.85, 0.95, 0.0), Color(1.0, 0.10, 0.05), 0.28, 3.2]]:
		var glow := OmniLight3D.new()
		glow.position = lamp[0]
		glow.light_color = lamp[1]
		glow.light_energy = lamp[2]
		glow.omni_range = lamp[3]
		glow.omni_attenuation = 1.3
		glow.light_specular = 0.4
		add_child(glow)


func _physics_process(dt: float) -> void:
	if truck == null:
		return
	_place(1.0 - exp(-28.0 * dt))
	# The driver's head lags behind the cab like a weight on a spring.
	var push := (truck.linear_velocity - _last) / maxf(dt, 0.0001)
	_last = truck.linear_velocity
	var local := truck.global_basis.inverse() * push
	var pull := Vector2(clampf(local.x, -30.0, 30.0) * 0.55, clampf(local.y, -40.0, 40.0) * 0.012)
	_nod_speed += (-_nod * 190.0 - _nod_speed * 15.0 + pull) * dt
	_nod += _nod_speed * dt
	_head.rotation.z = clampf(_nod.x, -0.35, 0.35)
	_head.position.y = HEAD.y - clampf(_nod.y * 4.0, -0.02, 0.03)
	if _glows.has("Red lens"):
		_glows["Red lens"].emission_energy_multiplier = 4.0 if truck.pedal < -0.05 and truck.drive.gear > 0 else (1.0 if _lamps else 0.0)


func _place(ease_: float) -> void:
	for i in _wheels.size():
		var w := truck.wheels[i]
		var drop := clampf(w.drop, -Truck.TRAVEL_DOWN, 0.13)
		var shown: float = lerpf(w.get("shown", drop), drop, ease_)
		w.shown = shown
		_wheels[i].transform = wheel_at(w.at, w.angle, shown)
	for i in _axles.size():
		_axles[i].transform = axle_at(Truck.AXLES[i], truck.wheels[i * 2].shown, truck.wheels[i * 2 + 1].shown)


## The dish faces out: the model is made for the near side.
static func wheel_at(at: Vector3, angle: float, drop: float) -> Transform3D:
	var turn := Basis(Vector3.BACK, -angle)
	if at.z < 0.0:
		turn = turn * Basis(Vector3.UP, PI)
	return Transform3D(turn, at + Vector3.UP * drop)


## An axle hangs between its two wheels, the far one first.
static func axle_at(x: float, a: float, b: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -atan2(b - a, Truck.TRACK * 2.0)), Vector3(x, Truck.HUB + (a + b) * 0.5, 0.0))
