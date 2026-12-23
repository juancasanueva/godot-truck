shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// The mountains. The mesh is bent near the road so that it meets the land beside it.

uniform sampler2D detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D road : hint_default_black, filter_linear, repeat_disable;
// Start and end of the road along x, and the metres its height texture covers.
uniform vec4 corridor = vec4(0.0, 400.0, 0.0, 1.0);
uniform float snow_line = 420.0;
uniform float tree_line = 330.0;
uniform vec3 grass_tint = vec3(1.0);
uniform vec3 rock_tint = vec3(1.0);

varying vec3 place;
varying float lift;
varying float far_;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float off = length(vec2(max(max(corridor.x - p.x, p.x - corridor.y), 0.0), p.z));
	float lie = texture(road, vec2(clamp((p.x - corridor.z) / corridor.w, 0.0, 1.0), 0.5)).r;
	lift = p.y;
	far_ = smoothstep(500.0, 1100.0, off);
	VERTEX.y = mix(lie - 1.2, p.y + lie * (1.0 - smoothstep(300.0, 1500.0, off)), smoothstep(70.0, 330.0, off)) - 14.0 * smoothstep(74.0, 52.0, off);
	place = vec3(p.x, VERTEX.y, p.z);
}

void fragment() {
	vec4 d = texture(detail, UV);
	vec3 n = vec3(d.x * 2.0 - 1.0, 0.0, d.y * 2.0 - 1.0);
	n.y = sqrt(max(0.02, 1.0 - n.x * n.x - n.z * n.z));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec4 a = texture(noise, place.xz * 0.0021);
	vec4 b = texture(noise, place.xz * 0.017);
	float rough = a.r * 0.6 + b.r * 0.4;
	float steep = 1.0 - n.y;
	vec3 meadow = texture(grass, place.xz * 0.045).rgb * 0.5 + texture(grass, place.xz * 0.0061).rgb * 0.5;
	meadow *= grass_tint * (0.8 + 0.5 * a.g);
	vec3 woods = vec3(0.020, 0.034, 0.017) * (0.55 + 1.3 * texture(noise, place.xz * 0.052).g);
	float wooded = smoothstep(0.44, 0.52, rough + (d.z - 0.5) * -0.5 + (steep - 0.1) * 0.3) * smoothstep(tree_line + 60.0, tree_line - 60.0, lift + (b.g - 0.5) * 160.0) * (0.25 + 0.75 * far_);
	vec3 color = mix(meadow, woods, wooded);
	vec2 wall = abs(n.x) > abs(n.z) ? place.zy : place.xy;
	vec3 stone = texture(rock, wall * 0.011).rgb * 0.55 + texture(rock, wall * 0.0017).rgb * 0.45;
	// Beds of rock run across the walls.
	stone *= rock_tint * (0.70 + 0.55 * texture(noise, vec2(place.x * 0.0007 + place.z * 0.0009, place.y * 0.013)).r);
	float bare = smoothstep(0.15, 0.27, steep + (b.g - 0.5) * 0.12 + smoothstep(tree_line - 40.0, tree_line + 260.0, lift) * 0.12);
	color = mix(color, stone, bare);
	float snow = smoothstep(snow_line - 60.0, snow_line + 200.0, lift + (rough - 0.5) * 260.0) * smoothstep(0.42, 0.24, steep + (b.r - 0.5) * 0.22);
	color = mix(color, vec3(0.80, 0.84, 0.90), snow);
	ALBEDO = color * mix(0.42, 1.16, smoothstep(0.66, 0.36, d.z));
	ROUGHNESS = 0.95;
}
