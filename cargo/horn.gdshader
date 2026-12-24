shader_type spatial;
// Everything hard on a goat: horns, eyes, the strap and the bell. Green in the vertex colours tells them apart.

#include "goat.gdshaderinc"

varying float what;
varying float along;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	what = COLOR.g;
	along = COLOR.b;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	pose(p, n);
	VERTEX = p;
	NORMAL = n;
}

void fragment() {
	if (what < 0.4) {
		float ring = sin(along * 210.0);
		ALBEDO = mix(vec3(0.16, 0.115, 0.075), vec3(0.33, 0.26, 0.18), along) * (0.82 + 0.18 * ring);
		ROUGHNESS = 0.55;
	} else if (what < 0.8) {
		ALBEDO = vec3(0.10, 0.055, 0.015);
		ROUGHNESS = 0.06;
	} else if (what < 0.93) {
		ALBEDO = vec3(0.33, 0.035, 0.025);
		ROUGHNESS = 0.7;
	} else {
		ALBEDO = vec3(0.62, 0.42, 0.16);
		METALLIC = 1.0;
		ROUGHNESS = 0.32;
	}
}
