shader_type spatial;
// A pale truck that lets the road through, brighter where its surface turns away. It leaves out
// whatever would cover the truck that is being driven.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(0.74, 0.88, 1.0);
uniform float glow = 0.5;
// How much of the light behind it stays out.
uniform float body = 0.3;
uniform float seen = 1.0;
// Into the space of the driven truck, and where that is.
uniform mat4 driven = mat4(1.0);
uniform vec3 driven_at;
uniform vec3 ghost_at;
const vec2 LOW = vec2(-2.80, -0.10);
const vec2 HIGH = vec2(2.70, 2.95);

varying vec2 beside;

void vertex() {
	beside = (driven * MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}

void fragment() {
	vec3 paint = texture(skin, UV).rgb;
	float light = dot(paint, vec3(0.30, 0.59, 0.11));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(vec3(light), tint, 0.55) * (body > 0.5 ? 0.22 : 1.0);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	EMISSION = tint * glow * (0.12 + rim);
	float clear = smoothstep(0.02, 0.60, length(max(max(LOW - beside, beside - HIGH), vec2(0.0))));
	// Seen from behind, a ghost that follows would stand between the camera and the load.
	float nearer = (VIEW_MATRIX * vec4(ghost_at - driven_at, 0.0)).z;
	clear *= 1.0 - smoothstep(1.4, 2.6, nearer);
	ALPHA = seen * clear * mix(body + light * 0.2 * (1.0 - body), max(0.8, body), rim);
}
