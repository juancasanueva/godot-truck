shader_type spatial;
render_mode cull_disabled;
// Milk in a round vat. Its height is a row of levels along the truck; where that is above the rim, the
// outer rows of the mesh run over and down as a torn sheet.

const int CELLS = 40;
uniform float levels[40];
uniform float radius = 0.8;
uniform float rim = 0.92;
uniform float stir = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

varying vec2 at;
varying float over;
varying vec3 away;

float level(float x) {
	float p = clamp((x / radius + 1.0) * 0.5 * float(CELLS) - 0.5, 0.0, float(CELLS) - 1.001);
	int i = int(p);
	float f = p - float(i);
	float a = levels[max(i - 1, 0)], b = levels[i], c = levels[i + 1], d = levels[min(i + 2, CELLS - 1)];
	return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)));
}

float ripple(vec2 p) {
	return (texture(noise, p * 0.42 + vec2(TIME * 0.11, TIME * 0.07)).r + texture(noise, p * 0.55 - vec2(TIME * 0.09, -TIME * 0.13)).b - 1.0) * (0.004 + stir * 0.05);
}

// Milk that is on its way over the rim bends down towards it, unevenly.
float crest(vec2 p, float high) {
	float above = max(high - rim, 0.0);
	float lump = texture(noise, p * 0.9 + vec2(0.0, TIME * 0.35)).r;
	return high - above * (0.25 + 0.65 * smoothstep(0.55, 1.0, length(p) / radius)) * (0.55 + lump * 0.7);
}

void vertex() {
	at = VERTEX.xz;
	float high = level(VERTEX.x);
	VERTEX.y = crest(at, high) + ripple(at);
	over = 0.0;
	if (UV2.x > 0.0) {
		float above = max(high - rim, 0.0);
		over = smoothstep(0.0, 0.05, above);
		vec2 out_ = normalize(VERTEX.xz);
		float s = UV2.x * 9.0;
		float own = texture(noise, vec2(UV2.y * 4.0, TIME * 0.6)).r;
		// First across the rim, then down in a curve that is wider the more there is of it.
		float fall = max(s - 2.0, 0.0) / 7.0;
		float far = radius + min(s, 2.0) * 0.032 + fall * (0.015 + above * (0.2 + own * 1.1));
		float y = mix(max(VERTEX.y, rim) + 0.012, rim + 0.016 + above * 0.25 * own, min(s, 2.0) * 0.5) - fall * fall * (0.40 + own * 0.45) + fall * above * own * 0.5;
		VERTEX = mix(vec3(out_.x * radius * 0.99, min(high, rim) - 0.03, out_.y * radius * 0.99), vec3(out_.x * far, y, out_.y * far), over);
		NORMAL = normalize(vec3(out_.x * (0.3 + fall), 1.1 - fall, out_.y * (0.3 + fall)));
		away = NORMAL;
	}
}

void fragment() {
	vec3 up;
	if (UV2.x > 0.0) {
		vec2 run = vec2(UV2.y * 11.0, UV2.x * 0.22 - TIME * 0.55);
		float torn = texture(noise, run).g * 0.65 + texture(noise, run * vec2(2.7, 1.8)).b * 0.35;
		float cover = 0.42 + over * 0.42 - max(UV2.x - 0.15, 0.0) * 0.62;
		if (over < 0.02 || torn > cover) {
			discard;
		}
		float next = texture(noise, run + vec2(0.012, 0.0)).g * 0.65 + texture(noise, run * vec2(2.7, 1.8) + vec2(0.03, 0.0)).b * 0.35;
		vec3 side = vec3(-away.z, 0.0, away.x);
		up = normalize(away + side * clamp((next - torn) * 9.0, -0.8, 0.8));
	} else {
		float e = 0.012;
		vec2 px = at + vec2(e, 0.0), pz = at + vec2(0.0, e);
		float h = crest(at, level(at.x)) + ripple(at);
		up = normalize(vec3(h - crest(px, level(px.x)) - ripple(px), e, h - crest(pz, level(pz.x)) - ripple(pz)));
	}
	vec3 n = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(up, 0.0)).xyz);
	NORMAL = dot(n, VIEW) < 0.0 && UV2.x > 0.0 ? -n : n;
	// Froth gathers along the wall and wherever it has been stirred.
	float far = length(at) / radius;
	float bubbles = texture(noise, at * 5.0).b * 0.6 + texture(noise, at * 11.0).g * 0.4;
	float froth = smoothstep(0.62, 0.72, bubbles + smoothstep(0.80, 1.0, far) * 0.14 + stir * 0.10);
	ALBEDO = mix(vec3(0.88, 0.85, 0.75), vec3(0.94, 0.92, 0.87), froth);
	ROUGHNESS = mix(0.16, 0.50, froth);
	SPECULAR = 0.45;
	BACKLIGHT = vec3(0.32, 0.30, 0.25);
}
