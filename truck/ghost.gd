class_name Ghost
extends Node3D
## The best run so far, as a truck that can be seen through. It touches nothing and hides nothing.

const FILL := preload("res://truck/ghost.gdshader")
const DEPTH := preload("res://truck/ghost_depth.gdshader")

## From 0 to 1; it comes and goes gently.
var shown := 0.0

var _wheels: Array[MeshInstance3D] = []
var _axles: Array[MeshInstance3D] = []
var _gate: Array[MeshInstance3D] = []
var _fills: Array[ShaderMaterial] = []


func _init(look: Dictionary) -> void:
	hide()
	var models := Materials.meshes("res://truck/truck.glb")
	# Drawn first for its depth alone, so that no part of it shows through another.
	var depth := ShaderMaterial.new()
	depth.shader = DEPTH
	depth.render_priority = 1
	for name: String in ["Cab", "Frame", "Bed", "Gate", "Hinges", "Crew", "Head", "Wheel", "Axle"]:
		var fill := ShaderMaterial.new()
		fill.shader = FILL
		fill.render_priority = 2
		fill.set_shader_parameter("skin", load("res://truck/skin/%s_color.webp" % {"Gate": "Bed", "Hinges": "Frame"}.get(name, name)))
		# Pale on grass and in the dark, deep blue and denser on sunlit snow, which outshines anything pale.
		var snow: bool = look.snowed > 0.5
		var white: bool = snow and not look.dark
		fill.set_shader_parameter("tint", Color(0.05, 0.30, 0.75) if white else Color(0.74, 0.88, 1.0))
		fill.set_shader_parameter("glow", 0.14 if white else 0.55 if not look.dark else 0.34 if snow else 0.12)
		fill.set_shader_parameter("body", 0.80 if white else 0.32)
		fill.next_pass = depth
		_fills.append(fill)
		for i: int in {"Wheel": 4, "Axle": 2}.get(name, 1):
			var node := MeshInstance3D.new()
			node.mesh = models[name]
			node.material_override = fill
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			if name == "Wheel":
				_wheels.append(node)
			elif name == "Axle":
				_axles.append(node)
			elif name in ["Gate", "Hinges"]:
				_gate.append(node)


## Stands where the run was at this time. It fades away when the run is over, and is gone without one.
func follow(track: Track, time: float, racing: bool, truck: Truck, dt: float) -> void:
	var there := racing and track != null and time < track.seconds + 1.0
	if track != null:
		var pose := track.pose(time)
		var to := Vector3(pose[0], pose[1], 0.0)
		var jump := not visible or global_position.distance_squared_to(to) > 4.0
		global_transform = Transform3D(Basis(Vector3.BACK, pose[2]), to)
		for i in _wheels.size():
			var w := truck.wheels[i]
			_wheels[i].transform = TruckView.wheel_at(w.at, pose[0] / Truck.RADIUS, clampf(pose[3 + i], -Truck.TRAVEL_DOWN, 0.13))
		for i in _axles.size():
			_axles[i].transform = TruckView.axle_at(Truck.AXLES[i], pose[3 + i * 2], pose[4 + i * 2])
		for node in _gate:
			node.transform = TruckView.gate_at(truck.open)
		if jump:
			reset_physics_interpolation()
			for node in _wheels + _axles:
				node.reset_physics_interpolation()
	shown = move_toward(shown, 1.0 if there else 0.0, dt * 2.5) if track != null else 0.0
	visible = shown > 0.01 and global_position.distance_squared_to(truck.global_position) > 0.02
	for fill in _fills:
		fill.set_shader_parameter("seen", shown)
		fill.set_shader_parameter("driven", truck.global_transform.affine_inverse())
		fill.set_shader_parameter("driven_at", truck.global_position)
		fill.set_shader_parameter("ghost_at", global_position)
