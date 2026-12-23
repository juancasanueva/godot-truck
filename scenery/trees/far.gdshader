shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_burley, specular_disabled, depth_prepass_alpha;
// Distant spruces: a picture that turns towards the eye. INSTANCE_CUSTOM: cell column, row, tint.

uniform sampler2D color : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bump : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float snow = 0.0;

varying flat float hue;
varying vec2 spot;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD - root;
	vec3 back = normalize(vec3(eye.x + 0.0001, 0.0, eye.z));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), back);
	vec3 world = root + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(back, 0.0)).xyz);
	TANGENT = normalize((VIEW_MATRIX * vec4(side, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	spot = UV;
	UV = (UV + floor(INSTANCE_CUSTOM.xy + 0.5)) / vec2(4.0, 2.0);
	hue = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec4 c = texture(color, UV);
	vec2 size = vec2(textureSize(color, 0));
	vec2 dx = dFdx(UV * size), dy = dFdy(UV * size);
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	ALPHA = clamp(c.a * (1.0 + lod * 0.16), 0.0, 1.0);
	// Neighbouring pictures on the sheet must not show at the edges.
	vec2 edge = min(spot, 1.0 - spot);
	ALPHA *= step(0.018, edge.x) * step(0.012, spot.y);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	NORMAL_MAP = texture(bump, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	float light = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	vec3 leaf = mix(vec3(light), c.rgb, 0.80) * tint * mix(vec3(0.84, 0.98, 0.94), vec3(1.16, 1.08, 0.84), hue);
	// Real trees shade themselves: more towards the ground.
	ALBEDO = leaf * mix(0.46, 0.25, spot.y);
	float lie = snow * smoothstep(0.54, 0.88, texture(bump, UV).g * 0.8 + light * 1.1 + (hue - 0.5) * 0.12);
	ALBEDO = mix(ALBEDO, vec3(0.66, 0.72, 0.80) * mix(1.0, 0.7, spot.y), lie * 0.9);
	ROUGHNESS = 0.9;
	BACKLIGHT = leaf * 0.10 * (1.0 - lie);
}
