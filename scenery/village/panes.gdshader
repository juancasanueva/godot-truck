shader_type spatial;
// Window panes: dark glass by day, a warm room behind a curtain when the lamps are lit.
// COLOR.r is a number of its own for every window.

uniform float lit = 0.0;

varying float own;
varying vec3 place;

void vertex() {
	own = COLOR.r;
	place = VERTEX;
}

void fragment() {
	// Some rooms stay dark.
	float home = step(0.18, own) * lit;
	float curtain = 0.72 + 0.28 * sin((place.x + place.z) * 38.0) * sin((place.x + place.z) * 9.0);
	ALBEDO = mix(vec3(0.030, 0.036, 0.042), vec3(0.20, 0.13, 0.07), home);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = vec3(1.0, 0.52, 0.17) * home * curtain * (1.1 + 1.6 * fract(own * 9.7));
}
