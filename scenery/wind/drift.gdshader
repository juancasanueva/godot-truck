shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
// What the wind carries over a bridge: long thin streaks, or soft clouds with a picture.

uniform float force = 0.0;
uniform vec3 room;
uniform vec3 middle;
uniform vec3 wind = vec3(-5.0, 0.0, 14.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec2 size = vec2(0.010, 0.55);
uniform float strength = 0.7;
uniform bool soft = false;
uniform sampler2D puff;

varying float seen;

void vertex() {
	float own = INSTANCE_CUSTOM.a;
	vec3 at = INSTANCE_CUSTOM.xyz * room * 2.0 + wind * TIME * (0.75 + own * 0.5);
	at.y += sin(TIME * (2.0 + own * 3.0) + own * 40.0) * 0.18;
	vec3 off = mod(at, room * 2.0) - room;
	vec3 edge = 1.0 - abs(off) / room;
	seen = smoothstep(0.0, 0.22, min(edge.x, min(edge.y, edge.z)));
	vec3 eye = (VIEW_MATRIX * vec4(middle + off, 1.0)).xyz;
	seen *= smoothstep(1.5, 5.0, -eye.z) * smoothstep(own * 0.5, own * 0.5 + 0.5, force);
	vec3 way = (VIEW_MATRIX * vec4(normalize(wind), 0.0)).xyz;
	// The streak lies along the path it takes over the screen.
	vec3 across = normalize(cross(way, eye));
	vec2 big = size * (0.6 + own * 0.9);
	if (soft) {
		VERTEX = eye + (vec3(VERTEX.x, VERTEX.y * 0.7, 0.0)) * big.x;
	} else {
		VERTEX = eye + across * VERTEX.x * big.x + way * VERTEX.y * big.y;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float a = soft ? texture(puff, UV).a : smoothstep(1.0, 0.0, abs(UV.x - 0.5) * 2.0) * smoothstep(1.0, 0.2, abs(UV.y - 0.5) * 2.0);
	ALPHA = a * seen * strength;
	ALBEDO = tint;
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * 0.30;
}
