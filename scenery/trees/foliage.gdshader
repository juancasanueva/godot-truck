shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;
// Spruce sprays. Vertex colour: sway, openness, tint.

uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bump : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float sway = 1.0;
uniform float snow = 0.0;

varying vec3 shade;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 0.9 + p.x * 0.11) * 0.5 + 0.5;
	vec3 move = vec3(sin(TIME * 1.7 + p.x * 0.6 + p.y * 0.5), sin(TIME * 2.3 + p.z + p.x) * 0.5, cos(TIME * 1.4 + p.z * 0.7));
	VERTEX += (inverse(MODEL_MATRIX) * vec4(move * COLOR.r * COLOR.r * 0.045 * (0.35 + gust) * sway, 0.0)).xyz;
	shade = COLOR.rgb;
}

void fragment() {
	vec4 c = texture(color, UV);
	// Mipmaps thin the needles out, so distant ones are made fuller again.
	vec2 size = vec2(textureSize(color, 0));
	vec2 dx = dFdx(UV * size), dy = dFdy(UV * size);
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	ALPHA = clamp(c.a * (1.0 + lod * 0.14), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	vec3 n = texture(bump, UV).rgb;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.0;
	// The scan is lit flat; more contrast brings the single needles back.
	float light = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	vec3 leaf = mix(vec3(light), c.rgb, 0.80) * smoothstep(-0.02, 0.20, light) * tint * mix(vec3(0.84, 0.98, 0.94), vec3(1.16, 1.08, 0.84), shade.b);
	ALBEDO = leaf * (0.36 + 0.92 * shade.g);
	// Snow lies on the upper, open side of the boughs.
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float lie = snow * smoothstep(0.66, 1.04, shade.g * 0.75 + abs(up.y) * 0.45 + (n.g - 0.5) * 0.5 + (light - 0.12) * 0.8);
	ALBEDO = mix(ALBEDO, vec3(0.80, 0.85, 0.91), lie * 0.92);
	AO = shade.g;
	AO_LIGHT_AFFECT = 0.55;
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
	BACKLIGHT = leaf * vec3(0.55, 0.60, 0.35) * shade.g * (1.0 - lie);
}
