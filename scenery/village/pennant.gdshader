shader_type spatial;
render_mode cull_disabled;
// Small flags on a line. INSTANCE_CUSTOM is a number of its own and the colour.

varying vec3 tone;

void vertex() {
	float down = -VERTEX.y / 0.26;
	float beat = TIME * 4.0 + INSTANCE_CUSTOM.x * 30.0;
	VERTEX.z += sin(beat + down * 2.0) * 0.05 * down;
	VERTEX.x += cos(beat * 0.7) * 0.025 * down;
	int k = int(INSTANCE_CUSTOM.y * 2.99);
	tone = k == 0 ? vec3(0.45, 0.035, 0.022) : k == 1 ? vec3(0.72, 0.69, 0.60) : vec3(0.06, 0.16, 0.09);
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = tone * 0.5;
}
