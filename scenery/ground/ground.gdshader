shader_type spatial;
// The land beside and under the road. Vertex colour: bare, patch, steep, snow.

uniform sampler2D trail_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D over_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D over_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 trail_tint = vec3(1.0);
uniform vec3 soil_tint = vec3(1.0);
uniform vec3 soil_tint_dry = vec3(1.0);
uniform vec3 rock_tint = vec3(1.0);
uniform vec3 over_tint = vec3(1.0);
// How much scree or snow lies on the land: from, to, and whether it prefers flat ground.
uniform vec3 over_amount = vec3(2.0, 3.0, 0.0);
uniform float wet = 0.25;
// Stretches of ice on the road, as from and to along x.
uniform vec2 ice[16];
uniform int ice_count = 0;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void lay(inout vec4 color, inout vec4 detail, inout float level, vec4 c, vec4 d, float amount) {
	// Layers meet along the shape of their stones instead of a smooth fade.
	float mine = c.a * 0.6 + amount * 1.6 - 0.8;
	float k = smoothstep(-0.12, 0.12, mine - level) * step(0.004, amount);
	color = mix(color, c, k);
	detail = mix(detail, d, k);
	level = mix(level, mine, k);
}

void fragment() {
	vec2 at = place.xz;
	vec4 wide = texture(noise, at * 0.021);
	vec4 mid = texture(noise, at * 0.13);
	float grade = mid.r * 0.6 + wide.r * 0.4;

	vec2 suv = at * 0.31;
	vec4 color = texture(soil_color, suv);
	vec4 detail = texture(soil_detail, suv);
	// The same picture at another size and angle hides the tiling.
	vec2 turned = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * at * 0.083;
	color.rgb = mix(color.rgb, texture(soil_color, turned).rgb, 0.42);
	color.rgb *= mix(soil_tint, soil_tint_dry, smoothstep(0.35, 0.68, grade));
	float level = color.a * 0.6;

	float over = smoothstep(over_amount.x, over_amount.y, grade + (COLOR.g - 0.5) * 0.5 + (facing.y - 0.92) * over_amount.z) * (1.0 - smoothstep(0.05, 0.6, COLOR.r));
	if (over > 0.004) {
		vec2 uv = at * 0.27;
		vec4 c = texture(over_color, uv);
		c.rgb *= over_tint;
		lay(color, detail, level, c, texture(over_detail, uv), over);
	}
	float steep = COLOR.b;
	if (steep > 0.004) {
		vec2 uv = abs(facing.x) > abs(facing.z) ? place.zy : place.xy;
		vec4 c = texture(rock_color, uv * 0.24);
		c.rgb *= rock_tint * (0.75 + 0.5 * mid.g);
		lay(color, detail, level, c, texture(rock_detail, uv * 0.24), steep);
	}
	float bare = clamp(COLOR.r + (mid.g - 0.5) * 0.35 * step(0.01, COLOR.r), 0.0, 1.0);
	if (bare > 0.004) {
		vec2 uv = at * 0.36;
		vec4 c = texture(trail_color, uv);
		vec4 d = texture(trail_detail, uv);
		c.rgb = mix(c.rgb, texture(trail_color, turned * 1.7).rgb, 0.30) * trail_tint;
		// Wheels have pressed and darkened the two ruts.
		float off = (abs(at.y) - 0.86) / 0.27;
		float rut = exp(-off * off);
		c.rgb *= mix(1.06, 0.74, rut * (0.6 + 0.6 * mid.r)) * (0.86 + 0.28 * wide.g);
		d.b = mix(d.b, 0.45, rut * wet * smoothstep(0.42, 0.66, mid.b + wide.b * 0.3));
		d.xy = mix(d.xy, vec2(0.5), rut * 0.35);
		lay(color, detail, level, c, d, bare);
	}
	float glint = 0.35;
	if (COLOR.a > 0.004) {
		vec2 uv = at * 0.30;
		vec4 c = texture(snow_color, uv);
		// The edges of a patch thaw into the stones around it.
		float cover = smoothstep(0.30, 0.62, COLOR.a + (mid.b - 0.5) * 0.5 - color.a * 0.18);
		color.rgb *= mix(1.0, 0.72, smoothstep(0.0, 0.3, COLOR.a));
		color.rgb = mix(color.rgb, mix(vec3(0.62, 0.66, 0.72), vec3(0.86, 0.89, 0.93), cover) * (0.82 + 0.25 * c.g), cover);
		detail = mix(detail, texture(snow_detail, uv), cover);
		glint = mix(glint, 0.5, cover);
	}
	float glaze = 0.0;
	for (int i = 0; i < ice_count; i++) {
		glaze = max(glaze, smoothstep(ice[i].x - 0.6, ice[i].x + 1.2, at.x + (mid.b - 0.5) * 3.0) * smoothstep(ice[i].y + 0.6, ice[i].y - 1.2, at.x + (mid.r - 0.5) * 3.0));
	}
	if (glaze > 0.004) {
		// Clear dark ice from edge to edge, with snow blown across it and pale cracks inside.
		glaze *= smoothstep(2.25, 1.75, abs(at.y) + (mid.g - 0.5) * 0.7);
		float crack = smoothstep(0.035, 0.0, abs(texture(noise, at * vec2(0.09, 0.16)).g - 0.5)) * 0.5 + smoothstep(0.02, 0.0, abs(texture(noise, at * vec2(0.23, 0.31) + 0.4).r - 0.5)) * 0.35;
		float drift = smoothstep(0.52, 0.70, texture(noise, at * vec2(0.05, 0.21) + 0.7).b);
		vec3 deep = mix(vec3(0.16, 0.27, 0.33), vec3(0.33, 0.47, 0.53), wide.g) + crack * 0.22;
		float clear = glaze * (1.0 - drift * 0.75);
		color.rgb = mix(color.rgb, deep, clear);
		detail = mix(detail, vec4(0.5, 0.5, 0.0, 1.0), clear);
		glint = mix(glint, 0.85, clear);
		glaze = clear;
	}
	ALBEDO = color.rgb;
	ROUGHNESS = mix(clamp(detail.b, 0.3, 1.0), 0.09, glaze);
	SPECULAR = glint;
	AO = detail.a;
	AO_LIGHT_AFFECT = 0.4;
	vec3 n = vec3(detail.xy, 0.0);
	n.z = sqrt(max(0.0, 1.0 - dot(n.xy * 2.0 - 1.0, n.xy * 2.0 - 1.0))) * 0.5 + 0.5;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.25;
}
