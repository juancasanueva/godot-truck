class_name Looks
extends RefCounted
## Land, weather and light. Every landscape brings its own daylight; the hour of a haul replaces that light. Bearings are degrees from straight ahead of the side camera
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
		"flowers": 0.2, "ferns": 1.0, "rocks": 0.8, "trees": 1.0, "tree_tint": Color(0.97, 1.19, 0.99), "snow_line": 720.0, "wet": 0.8, "snags": 0.6, "lamps": true,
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
	"winter": {
		"land": Color(0.62, 0.66, 0.72), "scatter": 0.12, "dust": Color(0.88, 0.91, 0.96),
		"sky": "res://scenery/sky/pasture.webp", "sun_at": 214.3 / 360.0, "sky_energy": 1.0,
		"bearing": 112.0, "height": 24.0, "sun": Color(1.0, 0.90, 0.78), "sun_energy": 2.5,
		"haze": Color(0.70, 0.79, 0.90), "haze_energy": 1.0, "haze_height": 0.10, "fog": 0.0002, "mist": 0.0014, "exposure": 0.86,
		"ambient": 0.85,
		"soil": "meadow", "over": "scree", "over_amount": Vector3(0.62, 0.80, 0.0),
		"soil_tint": Color(0.66, 0.62, 0.50), "soil_dry": Color(0.86, 0.78, 0.60), "trail_tint": Color(0.66, 0.62, 0.58), "over_tint": Color(0.86, 0.90, 0.96),
		"grass": 0.5, "low": Color(0.27, 0.22, 0.13), "fresh": Color(0.52, 0.45, 0.29), "dry": Color(0.80, 0.74, 0.60), "dryness": 0.7,
		"flowers": 0.0, "ferns": 0.0, "rocks": 1.3, "trees": 0.7, "tree_tint": Color(0.90, 1.05, 0.95), "snow_line": -500.0, "wet": 0.5, "snags": 0.5,
		"snowed": 1.0,
	},
}

## Light by the hour. "day" and "evening" keep the light that belongs to the landscape.
const HOURS := {
	"day": {},
	"evening": {"lamps": true},
	"dawn": {
		"sky": "res://scenery/sky/dawn.webp", "sun_at": 214.8 / 360.0, "sky_energy": 0.80,
		"bearing": 58.0, "height": 9.0, "sun": Color(1.0, 0.76, 0.56), "sun_energy": 3.3,
		"haze": Color(0.86, 0.72, 0.68), "haze_energy": 0.80, "haze_height": 0.12, "fog": 0.0009, "mist": 0.0060, "exposure": 1.10,
		"ambient": 0.95, "lamps": true,
	},
	"dusk": {
		"sky": "res://scenery/sky/dusk.webp", "sun_at": 217.7 / 360.0, "sky_energy": 0.62,
		"bearing": 64.0, "height": 6.5, "sun": Color(1.0, 0.55, 0.32), "sun_energy": 3.0,
		"haze": Color(0.58, 0.49, 0.58), "haze_energy": 0.52, "haze_height": 0.10, "fog": 0.0007, "mist": 0.0042, "exposure": 1.15,
		"ambient": 1.0, "lamps": true,
	},
	"night": {
		"sky": "res://scenery/sky/night.webp", "sun_at": 216.5 / 360.0, "sky_energy": 0.055, "disc": 0.0, "sky_tint": Vector3(0.55, 0.80, 1.25),
		"moon_size": 0.019, "moon_bearing": 17.0, "moon_height": 10.5, "bearing": 122.0, "height": 48.0, "sun": Color(0.60, 0.74, 1.0), "sun_energy": 0.34,
		"haze": Color(0.32, 0.44, 0.72), "haze_energy": 0.055, "haze_height": 0.12, "fog": 0.0004, "mist": 0.0055, "exposure": 1.45,
		"ambient": 1.5, "lamps": true, "dark": true, "scatter": 0.0,
	},
}
## Thick cloud with falling snow hides the sun and swallows the distance.
const SNOWFALL := {
	"sky": "res://scenery/sky/snow.webp", "sun_at": 222.1 / 360.0, "fog": 0.0032, "mist": 0.008, "haze_height": 0.5, "veiled": true,
}

## Low cloud and rain: a grey light from everywhere.
const RAIN := {
	"sky": "res://scenery/sky/snow.webp", "sun_at": 222.1 / 360.0, "fog": 0.0024, "mist": 0.0075, "haze_height": 0.5, "veiled": true, "lamps": true,
}


## The landscape of a haul in the light of its hour.
static func of(haul: Dictionary) -> Dictionary:
	var look: Dictionary = ALL[haul.look].duplicate()
	look.look_name = haul.look
	look.merge({"snowed": 0.0, "lamps": false, "dark": false, "disc": 1.0, "sky_tint": Vector3.ONE, "moon_size": 0.0, "veiled": false, "snowfall": haul.get("snowfall", 0.0), "rain": haul.get("rain", 0.0)})
	look.merge(HOURS[haul.get("hour", "day")], true)
	if look.snowfall > 0.0:
		var energy: float = look.sky_energy
		look.merge(SNOWFALL, true)
		look.sky_energy = energy * (0.75 if look.dark else 0.9)
		look.sun_energy *= 0.8 if look.dark else 0.35
		look.ambient *= 1.35 if look.dark else 1.0
		look.sun = look.sun.lerp(Color(0.80, 0.86, 1.0), 0.6)
		look.haze = look.haze.lerp(Color(0.62, 0.70, 0.82), 0.5)
		look.disc = 0.0
		look.moon_size = 0.0
	if look.rain > 0.0:
		var energy: float = look.sky_energy
		look.merge(RAIN, true)
		look.sky_energy = energy * (1.0 if look.dark else 1.05)
		look.sun_energy *= 0.8 if look.dark else 0.30
		look.ambient *= 1.5 if look.dark else 1.35
		look.sun = look.sun.lerp(Color(0.74, 0.82, 0.94), 0.75)
		look.haze = look.haze.lerp(Color(0.46, 0.53, 0.60), 0.7)
		look.disc = 0.0
		look.moon_size = 0.0
		look.wet = 1.0
		look.exposure *= 1.0 if look.dark else 1.14
	if look.snowed > 0.0 and not look.dark:
		# White ground throws the light back.
		look.exposure = minf(look.exposure, 0.95)
	if look.dark and look.look_name == "forest":
		# Under tall trees hardly any moonlight comes through.
		look.ambient *= 1.35
	return look


## The background sound that belongs to a haul.
static func air(haul: Dictionary) -> String:
	if haul.look == "winter":
		return "winter"
	return "night" if haul.get("hour", "day") == "night" else haul.look


static func sun_direction(look: Dictionary) -> Vector3:
	return _towards(look.bearing, look.height)


## The moon is painted where the player can see it; its light comes from beside the camera, so that the truck keeps its colours.
static func moon_direction(look: Dictionary) -> Vector3:
	return _towards(look.get("moon_bearing", look.bearing), look.get("moon_height", look.height))


static func _towards(bearing: float, height: float) -> Vector3:
	var a := deg_to_rad(bearing)
	var h := deg_to_rad(height)
	return Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h))
