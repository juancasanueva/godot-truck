class_name Looks
extends RefCounted
## Weather, light and ground for each haul. Bearings are degrees from straight ahead of the side camera
## (away from it), clockwise: 90 is the way the truck drives.

const ALL := {
	"pasture": {
		"land": Color(0.34, 0.36, 0.18), "scatter": 0.14, "dust": Color(0.72, 0.62, 0.50),
		"sky": "res://scenery/sky/pasture.webp", "sun_at": 214.3 / 360.0, "sky_energy": 1.0,
		"bearing": 118.0, "height": 42.0, "sun": Color(1.0, 0.915, 0.80), "sun_energy": 2.7,
		"haze": Color(0.62, 0.72, 0.84), "haze_energy": 0.95, "haze_height": 0.09, "fog": 0.00010, "mist": 0.0011, "exposure": 1.0,
		"ambient": 1.0,
		"soil": "meadow", "over": "scree", "over_amount": Vector3(0.86, 0.98, 0.0),
		"soil_tint": Color(0.66, 0.82, 0.46), "soil_dry": Color(0.98, 0.95, 0.64), "trail_tint": Color(0.92, 0.88, 0.82), "over_tint": Color(1.1, 1.08, 1.02),
		"grass": 1.0, "low": Color(0.20, 0.27, 0.085), "fresh": Color(0.37, 0.53, 0.145), "dry": Color(0.70, 0.64, 0.36), "dryness": 0.24,
		"flowers": 1.0, "ferns": 0.05, "rocks": 0.7, "trees": 0.5, "tree_tint": Color(1.05, 1.25, 0.99), "snow_line": 640.0, "wet": 0.2, "snags": 0.0,
	},
	"forest": {
		"land": Color(0.24, 0.23, 0.14), "scatter": 0.035, "dust": Color(0.42, 0.35, 0.28),
		"sky": "res://scenery/sky/forest.webp", "sun_at": 215.9 / 360.0, "sky_energy": 0.75,
		"bearing": 122.0, "height": 27.0, "sun": Color(1.0, 0.85, 0.66), "sun_energy": 3.9,
		"haze": Color(0.56, 0.66, 0.72), "haze_energy": 0.75, "haze_height": 0.16, "fog": 0.0006, "mist": 0.0034, "exposure": 1.15,
		"ambient": 0.9,
		"soil": "needles", "over": "scree", "over_amount": Vector3(0.74, 0.86, 0.0),
		"soil_tint": Color(0.66, 0.80, 0.50), "soil_dry": Color(0.80, 0.76, 0.56), "trail_tint": Color(0.62, 0.57, 0.52), "over_tint": Color(0.8, 0.84, 0.78),
		"grass": 0.55, "low": Color(0.11, 0.16, 0.055), "fresh": Color(0.27, 0.41, 0.13), "dry": Color(0.50, 0.42, 0.20), "dryness": 0.22,
		"flowers": 0.2, "ferns": 1.0, "rocks": 0.8, "trees": 1.0, "tree_tint": Color(0.97, 1.19, 0.99), "snow_line": 720.0, "wet": 0.8, "snags": 0.6,
	},
	"scree": {
		"land": Color(0.46, 0.40, 0.32), "scatter": 0.13, "dust": Color(0.70, 0.63, 0.56),
		"sky": "res://scenery/sky/scree.webp", "sun_at": 229.8 / 360.0, "sky_energy": 0.85,
		"bearing": 78.0, "height": 11.0, "sun": Color(1.0, 0.70, 0.44), "sun_energy": 4.2,
		"haze": Color(0.66, 0.64, 0.70), "haze_energy": 0.80, "haze_height": 0.08, "fog": 0.00018, "mist": 0.002, "exposure": 1.1,
		"ambient": 0.95,
		"soil": "meadow", "over": "scree", "over_amount": Vector3(0.42, 0.62, 0.0),
		"soil_tint": Color(0.80, 0.72, 0.52), "soil_dry": Color(1.0, 0.86, 0.62), "trail_tint": Color(0.98, 0.93, 0.86), "over_tint": Color(0.92, 0.94, 0.98),
		"grass": 0.42, "low": Color(0.19, 0.17, 0.07), "fresh": Color(0.38, 0.36, 0.15), "dry": Color(0.66, 0.52, 0.27), "dryness": 0.68,
		"flowers": 0.15, "ferns": 0.0, "rocks": 2.2, "trees": 0.10, "tree_tint": Color(0.99, 1.14, 0.88), "snow_line": 320.0, "wet": 0.35, "snags": 1.0,
	},
}


static func sun_direction(look: Dictionary) -> Vector3:
	var a := deg_to_rad(look.bearing)
	var h := deg_to_rad(look.height)
	return Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h))
