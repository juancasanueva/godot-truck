shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
// Snowflakes that fill a box around the truck: one that leaves on one side comes back in on the other.

uniform vec3 middle;
uniform vec3 room = vec3(24.0, 9.0, 12.0);
uniform vec3 drift = vec3(-1.5, -1.5, 0.25);
uniform float size = 0.024;

varying float fade;

void vertex() {
	// INSTANCE_CUSTOM: place in the box, then a number of its own.
	float own = INSTANCE_CUSTOM.a;
	vec3 at = INSTANCE_CUSTOM.xyz * room * 2.0 + drift * TIME * (0.75 + own * 0.6);
	at += vec3(sin(TIME * (0.7 + own) + own * 40.0), sin(TIME * 0.9 + own * 17.0) * 0.4, cos(TIME * (0.6 + own * 0.8) + own * 23.0)) * 0.28;
	vec3 off = mod(at - middle, room * 2.0) - room;
	vec3 edge = 1.0 - abs(off) / room;
	fade = smoothstep(0.0, 0.12, min(edge.x, min(edge.y, edge.z)));
	vec3 eye = (VIEW_MATRIX * vec4(middle + off, 1.0)).xyz;
	// Flakes right in front of the lens would cover the truck.
	fade *= smoothstep(1.5, 4.0, -eye.z);
	VERTEX = eye + vec3(VERTEX.xy, 0.0) * size * (0.6 + own * 0.9);
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALPHA = smoothstep(1.0, 0.35, r) * fade * 0.9;
	ALBEDO = vec3(0.90, 0.94, 1.0);
}

void light() {
	// Loose flakes scatter light to every side.
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * 0.30;
}
