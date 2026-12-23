shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Grass blades. Vertex colour: sway, openness, tint (2 = seed head). INSTANCE_CUSTOM: hue, dryness, stiffness.

uniform vec3 low : source_color = vec3(0.10, 0.13, 0.04);
uniform vec3 fresh : source_color = vec3(0.30, 0.40, 0.11);
uniform vec3 dry : source_color = vec3(0.62, 0.53, 0.28);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 truck = vec4(0.0, -1000.0, 0.0, 0.0);
uniform float wind = 1.0;

varying vec3 leaf;
varying float open;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Gusts roll over the meadow as a moving picture.
	float gust = textureLod(noise, p.xz * 0.012 - vec2(TIME * 0.055, TIME * 0.02), 0.0).r;
	float flutter = sin(TIME * 5.1 + root.x * 3.0 + root.z * 5.0) * 0.18;
	float push = (smoothstep(0.35, 0.75, gust) * 1.1 + 0.12 + flutter) * wind;
	// The truck's draught lays the verge over as it passes.
	float gap = (p.x - truck.x) / 3.2;
	float near_ = exp(-gap * gap) * exp(-max(abs(p.z) - 1.5, 0.0) * 0.55);
	vec3 bend = vec3(push * 0.16 - near_ * truck.w * 0.012, 0.0, push * 0.06 + sign(p.z) * near_ * abs(truck.w) * 0.010);
	float k = COLOR.r * length(MODEL_MATRIX[1].xyz);
	p += bend * k;
	p.y -= dot(bend, bend) * k * 0.6;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	open = COLOR.g;
	float hue = clamp(INSTANCE_CUSTOM.g + (COLOR.b - 0.5) * 0.55 + smoothstep(0.6, 1.0, COLOR.g) * 0.22, 0.0, 1.0);
	vec3 tip = mix(fresh, dry, COLOR.b > 1.5 ? 0.85 : hue);
	tip *= 0.80 + 0.45 * INSTANCE_CUSTOM.r;
	leaf = mix(low, tip, smoothstep(0.02, 0.62, COLOR.g));
}

void fragment() {
	ALBEDO = leaf;
	ROUGHNESS = 0.62;
	SPECULAR = 0.28;
	AO = clamp(0.35 + open * 0.8, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = leaf * 0.95 * open;
}
