shader_type spatial;
render_mode cull_disabled;
// The people of the village. COLOR.r says what a point belongs to and COLOR.g which arm it is part of;
// INSTANCE_CUSTOM is a number of its own, whether both arms wave, and the choice of coat and of skirt.

uniform float joy = 0.0;
uniform float cheer = 0.0;
uniform float truck = -1000.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

const vec3 COATS[6] = vec3[](vec3(0.045, 0.062, 0.095), vec3(0.190, 0.034, 0.026), vec3(0.046, 0.080, 0.048), vec3(0.150, 0.095, 0.050), vec3(0.250, 0.200, 0.125), vec3(0.075, 0.072, 0.070));
const vec3 SKIRTS[6] = vec3[](vec3(0.045, 0.045, 0.055), vec3(0.120, 0.080, 0.050), vec3(0.050, 0.075, 0.135), vec3(0.210, 0.050, 0.045), vec3(0.085, 0.110, 0.070), vec3(0.150, 0.130, 0.110));
const vec3 HATS[4] = vec3[](vec3(0.055, 0.045, 0.038), vec3(0.310, 0.055, 0.035), vec3(0.330, 0.270, 0.170), vec3(0.060, 0.080, 0.120));
const vec3 HAIRS[4] = vec3[](vec3(0.300, 0.285, 0.265), vec3(0.090, 0.050, 0.028), vec3(0.230, 0.130, 0.055), vec3(0.030, 0.024, 0.020));

varying vec3 tone;
varying vec3 place;
varying float cloth;

mat2 turn(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
	float own = INSTANCE_CUSTOM.x;
	place = VERTEX;
	float t = TIME + own * 23.0;
	// They stand with their weight on one leg, then the other.
	float sway = sin(t * (0.7 + own * 0.5)) * 0.018;
	float arm = COLOR.g > 0.75 ? 1.0 : COLOR.g > 0.25 ? -1.0 : 0.0;
	if (arm != 0.0) {
		vec3 joint = vec3(0.205 * arm, 1.39, 0.0);
		// The right arm waves; the left one too with some of them, and with everybody who cheers.
		float up = joy * (arm > 0.0 ? 1.0 : max(step(0.5, INSTANCE_CUSTOM.y), cheer));
		float beat = sin(t * (6.0 + own * 2.5) + arm);
		float raise = up * (2.45 + 0.30 * own + beat * 0.32) + (1.0 - up) * 0.06;
		vec3 p = VERTEX - joint;
		p.xy = turn(raise * arm) * p.xy;
		NORMAL.xy = turn(raise * arm) * NORMAL.xy;
		// A little forward, so that the hand does not pass through the hat.
		p.yz = turn(-0.22 * up) * p.yz;
		VERTEX = joint + p;
	}
	VERTEX.x += sway * smoothstep(0.1, 1.2, VERTEX.y);
	float hop = abs(sin(t * (4.2 + own))) * cheer * step(0.25, own);
	VERTEX.y += hop * 0.13;
	// They look at the truck, and follow it with the whole body.
	vec3 home = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float look = clamp(atan((truck - home.x) / 5.0), -0.95, 0.95) * joy + (own - 0.5) * 1.1 * (1.0 - joy);
	VERTEX.xz = turn(-look) * VERTEX.xz;
	NORMAL.xz = turn(-look) * NORMAL.xz;

	int part = int(COLOR.r * 10.0 + 0.5);
	int coat = int(INSTANCE_CUSTOM.z * 5.99);
	int skirt = int(INSTANCE_CUSTOM.w * 5.99);
	cloth = 1.0;
	if (part == 0) {
		tone = mix(vec3(0.62, 0.36, 0.25), vec3(0.50, 0.27, 0.17), fract(own * 7.3));
		cloth = 0.0;
	} else if (part == 2) {
		tone = COATS[coat];
	} else if (part == 4) {
		tone = SKIRTS[skirt];
	} else if (part == 6) {
		tone = HATS[int(fract(own * 5.7) * 3.99)];
	} else if (part == 7) {
		tone = HAIRS[int(fract(own * 3.1) * 3.99)];
		cloth = 0.5;
	} else if (part == 8) {
		tone = vec3(0.030, 0.022, 0.018);
		cloth = 0.0;
	} else {
		tone = vec3(0.62, 0.60, 0.54);
	}
}

void fragment() {
	float weave = texture(noise, vec2(place.x + place.z, place.y) * 5.0).r;
	float worn = texture(noise, vec2(place.x - place.z, place.y) * 0.9).r;
	ALBEDO = tone * mix(1.0, 0.62 + 0.45 * weave + 0.35 * worn, cloth);
	ROUGHNESS = mix(0.55, 0.92, cloth);
	SPECULAR = 0.3;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
