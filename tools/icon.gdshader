shader_type canvas_item;
// What is behind the truck on the app icon: a sky with rays, and two snowy peaks. Flat, so that it stays quiet
// when the icon is small.

const vec3 HIGH = vec3(0.059, 0.498, 0.816);
const vec3 LOW = vec3(0.624, 0.890, 0.969);
const vec3 ROCK = vec3(0.247, 0.463, 0.671);
const vec2 MIDDLE = vec2(0.5, 0.55);
const float RAYS = 11.0;
const float FOOT = 0.95;
const float SOFT = 0.0012;

float fold(float x) {
	return abs(fract(x) - 0.5) * 2.0;
}

// How high the mountains are above their foot.
float peaks(float x) {
	return max(max(0.26 - abs(x - 0.16) * 0.95, 0.33 - abs(x - 0.86) * 1.05), 0.12 - abs(x - 0.52) * 0.6) + 0.012 * fold(x * 9.0);
}

void fragment() {
	vec3 color = mix(HIGH, LOW, smoothstep(0.0, FOOT + 0.05, UV.y));
	vec2 away = UV - MIDDLE;
	float ray = smoothstep(-0.05, 0.05, sin(atan(away.y, away.x) * RAYS));
	color = mix(color, vec3(1.0), 0.25 * ray * (1.0 - smoothstep(0.2, 1.0, length(away))));
	color = mix(color, vec3(1.0), 0.55 * exp(-pow(length(away) / 0.16, 1.2)));
	float tall = peaks(UV.x);
	float top = FOOT - tall;
	float snow = top + 0.085 + 0.03 * fold(UV.x * 13.0) - (0.33 - tall) * 0.45;
	vec3 land = mix(ROCK, LOW, 0.35 * smoothstep(top, FOOT + 0.1, UV.y));
	land = mix(land, vec3(1.0), (1.0 - smoothstep(-SOFT, SOFT, UV.y - snow)) * step(0.1, tall));
	COLOR = vec4(mix(color, land, smoothstep(-SOFT, SOFT, UV.y - top)), 1.0);
}
