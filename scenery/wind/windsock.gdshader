shader_type spatial;
render_mode cull_disabled;
// The cloth of a windsock. UV says how far along and round the tube a point is.

uniform float fill = 0.0;
uniform float long = 1.9;
uniform float wide = 0.27;
uniform vec3 stripe : source_color = vec3(0.80, 0.13, 0.03);
uniform vec3 plain : source_color = vec3(0.86, 0.83, 0.76);

vec2 bend(float s) {
	// How far down it points, and how far to the side.
	float limp = 1.0 - fill;
	float down = mix(0.10, 1.50, limp * smoothstep(0.0, 0.22, s + limp * 0.12));
	float beat = TIME * (4.0 + 9.0 * fill);
	down += sin(beat - s * 5.0) * s * (0.05 + 0.20 * fill * (1.2 - fill));
	float side = sin(beat * 0.71 - s * 4.0 + 1.3) * s * (0.05 + 0.22 * fill);
	return vec2(down, side);
}

vec3 along(vec2 b) {
	return vec3(cos(b.x) * cos(b.y), -sin(b.x), cos(b.x) * sin(b.y));
}

void vertex() {
	float s = UV.x;
	vec3 at = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		at += along(bend(s * (float(i) + 0.5) / 12.0)) * s * long / 12.0;
	}
	vec3 on = along(bend(s));
	vec3 across = normalize(cross(on, vec3(0.05, 0.0, 1.0)));
	vec3 out_ = normalize(cross(across, on));
	float a = UV.y * TAU;
	float r = wide * mix(1.0, 0.52, s);
	// Without wind it falls flat, and folds.
	float flat_ = mix(1.0, 0.30, (1.0 - fill) * smoothstep(0.0, 0.25, s));
	float fold = 1.0 + 0.10 * sin(a * 3.0 + s * 9.0) * (1.0 - fill) * s;
	VERTEX = at + (across * cos(a) * flat_ + out_ * sin(a)) * r * fold;
	NORMAL = normalize(across * cos(a) + out_ * sin(a) * flat_);
}

void fragment() {
	float band = step(0.5, fract(UV.x * 2.5));
	float weave = 0.94 + 0.06 * sin(UV.x * 500.0) * sin(UV.y * 420.0);
	ALBEDO = mix(stripe, plain, band) * weave;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.45;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.6;
	}
}
