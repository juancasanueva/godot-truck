shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
// What a drop does where it lands.

uniform float now = 0.0;
uniform float life = 0.26;

varying float age;
varying flat float luck;
varying flat float hard;

void vertex() {
	luck = INSTANCE_CUSTOM.y;
	age = (now - INSTANCE_CUSTOM.x) / life;
	float size = age < 0.0 || age > 1.0 ? 0.0 : (0.5 + 0.9 * sqrt(age)) * (0.6 + 0.8 * INSTANCE_CUSTOM.y) * mix(0.45, 1.0, INSTANCE_CUSTOM.z);
	// Grass swallows most of a drop.
	hard = mix(0.45, 1.0, INSTANCE_CUSTOM.z);
	mat4 face = VIEW_MATRIX * MODEL_MATRIX;
	vec3 eye = face[3].xyz + vec3(VERTEX.x * size, 0.0, 0.0) + (VIEW_MATRIX * vec4(0.0, VERTEX.y * size, 0.0, 0.0)).xyz;
	VERTEX = eye;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(eye, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	// Thin jets that fly up and apart, each its own way, out of a small burst on the ground.
	float up = 4.0 * age * (1.0 - age);
	float water = smoothstep(0.42, 0.0, length(p * vec2(1.0, 2.6))) * (1.0 - age) * (1.0 - age) * 0.9;
	for (int k = 0; k < 6; k++) {
		vec2 luck_ = fract(vec2(0.618, 0.755) * float(k) + vec2(luck, luck * 7.3));
		vec2 way = vec2((luck_.x - 0.5) * 1.5, 0.45 + 0.75 * luck_.y);
		vec2 tip = way * vec2(0.25 + age, up);
		vec2 tail = way * vec2(0.15 + age * 0.8, max(up - 0.22, 0.0));
		vec2 along = tip - tail;
		float t = clamp(dot(p - tail, along) / max(dot(along, along), 1e-4), 0.0, 1.0);
		water = max(water, smoothstep(0.042, 0.004, length(p - tail - along * t)) * (0.35 + 0.65 * t) * (1.0 - age * 0.7));
	}
	ALPHA = clamp(water, 0.0, 1.0) * 0.75 * hard;
	ALBEDO = vec3(0.92, 0.95, 0.98);
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * 0.45;
}
