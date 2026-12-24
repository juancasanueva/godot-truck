shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
// Drops that fill a box around the truck, drawn as the streaks a camera sees.

uniform vec3 middle;
uniform vec3 room = vec3(18.0, 8.0, 9.0);
uniform vec3 fall = vec3(-1.4, -10.5, 0.4);
// How long the shutter is open, in seconds.
uniform float shutter = 0.040;

varying float fade;

void vertex() {
	float own = INSTANCE_CUSTOM.a;
	vec3 speed = fall * (0.8 + 0.4 * own);
	vec3 at = INSTANCE_CUSTOM.xyz * room * 2.0 + speed * TIME;
	vec3 off = mod(at - middle, room * 2.0) - room;
	vec3 edge = 1.0 - abs(off) / room;
	fade = smoothstep(0.0, 0.15, min(edge.x, min(edge.y, edge.z)));
	vec3 eye = (VIEW_MATRIX * vec4(middle + off, 1.0)).xyz;
	vec3 way = (VIEW_MATRIX * vec4(speed, 0.0)).xyz * shutter;
	fade *= smoothstep(1.0, 3.0, -eye.z);
	vec3 side = normalize(cross(way, eye));
	// Never thinner than about a pixel, or it would flicker.
	float wide = max(0.0042 + 0.0030 * own, -eye.z * 0.0013);
	VERTEX = eye + side * VERTEX.x * wide + way * VERTEX.y;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float along = sin(UV.y * PI);
	ALPHA = across * along * fade * 0.42;
	ALBEDO = vec3(0.80, 0.86, 0.92);
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * 0.45;
}
