class_name Massif
extends Node3D
## The range around the road, and its height for planting forests on it.

const SIZE := 641
const EDGE := 6396.875

var middle := 0.0
var corridor := Vector2.ZERO
var road: RouteProfile

var _heights: PackedFloat32Array


func _init(road_: RouteProfile) -> void:
	road = road_
	middle = road.length * 0.5
	corridor = Vector2(-RouteTerrain.RUN_IN, road.length + RouteTerrain.RUN_IN * 2.5)
	_heights = FileAccess.get_file_as_bytes("res://scenery/mountains/massif.bin").to_float32_array()


func build(look: Dictionary) -> void:
	var lie := PackedFloat32Array()
	lie.resize(512)
	var span := corridor.y - corridor.x
	for i in 512:
		lie[i] = road.soft(corridor.x + span * i / 511.0)
	var strip := ImageTexture.create_from_image(Image.create_from_data(512, 1, false, Image.FORMAT_RF, lie.to_byte_array()))
	var m := Materials.shader("res://scenery/mountains/massif.gdshader", {
		"detail": load("res://scenery/mountains/massif_detail.webp"), "rock": load("res://scenery/ground/scree_color.webp"),
		"grass": load("res://scenery/ground/meadow_color.webp"), "noise": Materials.noise(), "road": strip,
		"corridor": Vector4(corridor.x, corridor.y, corridor.x, span), "snow_line": look.snow_line,
		"tree_line": 330.0 if look.trees > 0.2 else 120.0,
		"grass_tint": look.soil_tint * Color(0.9, 1.0, 0.75), "rock_tint": look.over_tint,
	})
	var tiles := Materials.meshes("res://scenery/mountains/massif.glb")
	for name: String in tiles:
		var tile := MeshInstance3D.new()
		tile.mesh = tiles[name]
		tile.material_override = m
		tile.position.x = middle
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.extra_cull_margin = 60.0
		add_child(tile)


func away(x: float, z: float) -> float:
	return Vector2(maxf(maxf(corridor.x - x, x - corridor.y), 0.0), z).length()


## Matches the bending in massif.gdshader.
func height(x: float, z: float) -> float:
	var fx := clampf((x - middle + EDGE) / (EDGE * 2.0) * (SIZE - 1), 0.0, SIZE - 1.001)
	var fz := clampf((z + EDGE) / (EDGE * 2.0) * (SIZE - 1), 0.0, SIZE - 1.001)
	var i := int(fx)
	var j := int(fz) * SIZE
	var u := fx - i
	var v := fz - int(fz)
	var h := lerpf(lerpf(_heights[j + i], _heights[j + i + 1], u), lerpf(_heights[j + SIZE + i], _heights[j + SIZE + i + 1], u), v)
	var off := away(x, z)
	var lie := road.soft(x)
	return lerpf(lie - 1.2, h + lie * (1.0 - smoothstep(300.0, 1500.0, off)), smoothstep(70.0, 330.0, off))
