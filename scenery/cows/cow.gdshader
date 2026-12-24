shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A cow from horn to hoof. Vertex colours: red is how pale she is there, green what the part is, blue how
// far along a horn.

#include "cow.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform float spotted = 0.0;

varying vec3 rest;
varying vec3 was;
varying vec3 mark;

void vertex() {
	rest = VERTEX;
	was = NORMAL;
	mark = COLOR.rgb;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	pose(p, n, COLOR.g);
	VERTEX = p;
	NORMAL = n;
}

vec4 around(vec3 at, vec3 n, vec2 grain) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(noise, at.zy * grain) * w.x + texture(noise, at.xz * grain) * w.y + texture(noise, at.xy * grain) * w.z;
}

void fragment() {
	float part = mark.g;
	if (part > 0.12 && part < 0.4) {
		ALBEDO = mix(vec3(0.62, 0.55, 0.42), vec3(0.055, 0.045, 0.04), smoothstep(0.55, 0.95, mark.b)) * (0.85 + 0.15 * sin(mark.b * 60.0));
		ROUGHNESS = 0.42;
	} else if (part > 0.4 && part < 0.62) {
		ALBEDO = vec3(0.045, 0.036, 0.030);
		ROUGHNESS = 0.6;
	} else if (part > 0.62 && part < 0.82) {
		ALBEDO = vec3(0.018, 0.012, 0.010);
		ROUGHNESS = 0.05;
	} else if (part > 0.82 && part < 0.925) {
		// Embroidered leather.
		float stitch = step(0.55, fract(rest.y * 26.0 + rest.z * 30.0)) * smoothstep(0.03, 0.022, abs(fract(rest.x * 12.0) - 0.5) * 0.08);
		ALBEDO = mix(vec3(0.17, 0.060, 0.025), vec3(0.62, 0.09, 0.05), stitch);
		ROUGHNESS = 0.62;
	} else if (part > 0.925 && part < 0.98) {
		ALBEDO = vec3(0.60, 0.43, 0.19) * (0.7 + 0.5 * texture(noise, rest.xy * 3.0).r);
		METALLIC = 1.0;
		ROUGHNESS = 0.34;
	} else {
		float hair = around(rest, was, vec2(1.6, 6.5)).g;
		float locks = around(rest + 3.0, was, vec2(0.7, 2.2)).g;
		float cloud = around(rest + who * 3.0, was, vec2(0.33)).r;
		// Grey-brown, darker towards the head and the legs, and never quite the same on two cows.
		float tone = fract(who * 5.3);
		vec3 deep = mix(vec3(0.060, 0.034, 0.020), vec3(0.085, 0.062, 0.046), tone);
		vec3 fair = mix(vec3(0.270, 0.165, 0.092), vec3(0.300, 0.235, 0.170), tone);
		float shade = smoothstep(1.0, 0.45, rest.y) * 0.55 + smoothstep(0.45, 1.05, rest.x) * 0.60 + smoothstep(-0.45, -0.9, rest.x) * 0.22 + (cloud - 0.5) * 1.1;
		vec3 coat = mix(fair, deep, clamp(shade + 0.12, 0.0, 1.0));
		coat = mix(coat, vec3(0.50, 0.40, 0.29), mark.r * 0.75);
		if (spotted > 0.5) {
			// Red and white, with a white face.
			float field = around(rest + who * 7.0, was, vec2(0.21)).b + (locks - 0.5) * 0.10;
			field += 0.16 * smoothstep(0.75, 1.15, rest.y) - 0.5 * smoothstep(0.92, 1.04, rest.x) - 0.35 * smoothstep(0.62, 0.45, rest.y);
			coat = mix(vec3(0.66, 0.60, 0.51), mix(vec3(0.24, 0.078, 0.028), vec3(0.36, 0.135, 0.050), cloud), smoothstep(0.47, 0.50, field));
		}
		coat *= (0.62 + 0.76 * hair) * (0.80 + 0.40 * locks);
		// Mud from the meadow on the shins, the belly and the thighs.
		float mud = smoothstep(0.55, 0.10, rest.y + (cloud - 0.5) * 0.7) + 0.7 * smoothstep(0.60, 0.72, cloud + 0.25 * smoothstep(-0.4, -0.8, rest.x)) * smoothstep(1.05, 0.75, rest.y);
		coat = mix(coat, vec3(0.095, 0.066, 0.040) * (0.7 + 0.6 * locks), clamp(mud, 0.0, 1.0) * 0.65);
		float hoof = smoothstep(0.088, 0.080, rest.y);
		float nose = smoothstep(1.318, 1.338, rest.x) * smoothstep(0.985, 1.0, rest.y);
		float udder = smoothstep(0.655, 0.625, rest.y) * smoothstep(-0.20, -0.25, rest.x) * smoothstep(-0.62, -0.56, rest.x) * smoothstep(0.205, 0.17, abs(rest.z)) * step(0.4, rest.y);
		coat = mix(coat, vec3(0.45, 0.235, 0.18) * (0.85 + 0.3 * hair), udder);
		coat = mix(coat, vec3(0.026, 0.023, 0.023), max(nose, hoof));
		ALBEDO = coat;
		ROUGHNESS = mix(mix(0.62, 0.55, hoof), 0.26, nose);
		SPECULAR = 0.35;
		NORMAL = normalize(NORMAL + (vec3(hair, around(rest, was, vec2(5.0, 1.8)).g, locks) - 0.5) * 0.42 * (1.0 - nose));
		AO = mix(0.5, 1.0, smoothstep(0.42, 0.95, rest.y + 0.35 * abs(rest.z)));
		AO_LIGHT_AFFECT = 0.45;
	}
}
