shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
// What a drop does where it lands.

uniform float now = 0.0;
uniform float life = 0.26;

varying float age;

void vertex() {
	age = (now - INSTANCE_CUSTOM.x) / life;
	float size = age < 0.0 || age > 1.0 ? 0.0 : (0.5 + 0.9 * sqrt(age)) * (0.6 + 0.8 * INSTANCE_CUSTOM.y);
	mat4 face = VIEW_MATRIX * MODEL_MATRIX;
	vec3 eye = face[3].xyz + vec3(VERTEX.x * size, 0.0, 0.0) + (VIEW_MATRIX * vec4(0.0, VERTEX.y * size, 0.0, 0.0)).xyz;
	VERTEX = eye;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(eye, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	// A ring that spreads on the ground, and a few drops thrown up from it.
	float wide = 0.25 + 0.65 * sqrt(age);
	float ring = smoothstep(0.16, 0.0, abs(length(vec2(p.x, (p.y - 0.16) * 4.5)) - wide)) * (1.0 - age) * 0.7;
	float up = 4.0 * age * (1.0 - age);
	float drops = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 to = vec2((float(k) - 1.5) * 0.42 * (0.4 + age), 0.18 + up * (0.42 + 0.30 * fract(float(k) * 0.618 + 0.3)));
		drops = max(drops, smoothstep(0.075, 0.02, length((p - to) * vec2(1.0, 0.7))));
	}
	ALPHA = clamp(ring + drops * (1.0 - age * 0.6), 0.0, 1.0) * 0.55;
	ALBEDO = vec3(0.82, 0.88, 0.94);
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * 0.30;
}
