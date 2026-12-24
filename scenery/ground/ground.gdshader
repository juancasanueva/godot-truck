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
uniform vec2 mud[16];
uniform int mud_count = 0;
uniform float rain = 0.0;
// How deep the puddles are along the road, and where that strip begins and how long it is.
uniform sampler2D pools : hint_default_black, filter_linear, repeat_disable;
uniform vec2 pools_span = vec2(0.0, 1.0);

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

// Rings from drops that fall into standing water, as a slope.
vec2 ripples(vec2 at) {
	vec2 slope = vec2(0.0);
	for (int k = 0; k < 3; k++) {
		vec2 grid = at * (4.0 + float(k) * 1.7) + float(k) * 3.7;
		vec2 cell = floor(grid);
		vec2 luck = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
		float age = fract(TIME * (1.3 + luck.x * 0.5) + luck.y);
		vec2 off = fract(grid) - 0.5 - (luck - 0.5) * 0.4;
		float far = length(off);
		float ring = (far - age * 0.45) * 26.0;
		slope += off / max(far, 0.01) * sin(ring) * exp(-ring * ring * 0.12) * (1.0 - age);
	}
	return slope;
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
	float mire = 0.0;
	for (int i = 0; i < mud_count; i++) {
		mire = max(mire, smoothstep(mud[i].x - 0.8, mud[i].x + 1.4, at.x + (mid.b - 0.5) * 3.5) * smoothstep(mud[i].y + 0.8, mud[i].y - 1.4, at.x + (mid.r - 0.5) * 3.5));
	}
	vec2 rough = vec2(0.0);
	if (mire > 0.004) {
		// Churned up from edge to edge, smooth where the wheels went, with water standing in between.
		mire *= smoothstep(2.7, 2.0, abs(at.y) + (mid.g - 0.5) * 1.1);
		vec4 lumps = texture(noise, at * vec2(0.55, 0.80));
		vec4 fine = texture(noise, at * 2.1);
		float off = (abs(at.y) - 0.86 - (mid.b - 0.5) * 0.22) / 0.24;
		float rut = exp(-off * off);
		vec3 clay = mix(vec3(0.060, 0.037, 0.022), vec3(0.150, 0.098, 0.060), lumps.g * 0.7 + fine.g * 0.3) * mix(1.0, 0.62, rut);
		color.rgb = mix(color.rgb, clay, mire);
		// Treads press bars across the ruts.
		float bars = sin(at.x * 21.0 + 5.0 * sign(at.y) * (abs(at.y) - 0.86)) * rut * smoothstep(0.35, 0.55, mid.g);
		rough = (vec2(lumps.r - 0.5, lumps.b - 0.5) * 1.5 + (fine.rb - 0.5) * 0.9) * mire * (1.0 - rut * 0.6) + vec2(bars * 0.22 * mire, 0.0);
		detail = mix(detail, vec4(clamp(0.5 + rough * 0.75, 0.02, 0.98), mix(0.46, 0.30, rut), 0.85 + 0.15 * fine.g), mire);
		glint = mix(glint, 0.5, mire);
	}
	float pool = 0.0;
	if (rain > 0.0 || mire > 0.004) {
		// Water gathers in the ruts and in every dip, most of all in mud.
		float level_ = texture(noise, at * vec2(0.10, 0.34) + 0.3).g + 0.16 * exp(-pow((abs(at.y) - 0.86) / 0.34, 2.0));
		float path = clamp(COLOR.r, 0.0, 1.0) * smoothstep(0.965, 0.990, facing.y);
		pool = smoothstep(mix(0.66, 0.60, mire), mix(0.70, 0.63, mire), level_ + (detail.a - 0.8) * -0.10) * path * max(rain, mire * 0.8) * step(COLOR.a, 0.3);
		// The big ones reach from rut to rut, and end where the ground says.
		float stand = texture(pools, vec2((at.x + (mid.b - 0.5) * 1.4 - pools_span.x) / pools_span.y, 0.5)).r;
		float shore = stand - pow(abs(at.y + (mid.r - 0.5) * 0.9) / 1.75, 4.0) + (level_ - 0.56) * 0.9 - (color.a - 0.5) * 0.12;
		pool = max(pool, smoothstep(0.34, 0.44, shore) * step(0.004, stand) * rain);
		float soaked = rain * (1.0 - smoothstep(0.2, 0.5, COLOR.a));
		color.rgb *= mix(1.0, 0.60, soaked * (1.0 - mire));
		detail.b = mix(detail.b, detail.b * 0.58, soaked);
		color.rgb = mix(color.rgb, mix(color.rgb * 0.45, vec3(0.055, 0.042, 0.030), 0.5), pool);
		vec2 rings = ripples(at) * rain;
		detail.xy = mix(detail.xy, 0.5 + rings * 0.10, pool);
		detail.a = mix(detail.a, 1.0, pool);
		glint = mix(glint, 0.55, pool);
		glaze = max(glaze, pool * 0.98);
	}
	// Water lies flat, whatever the ground under it does.
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, pool));
	ALBEDO = color.rgb;
	ROUGHNESS = mix(clamp(detail.b, mix(0.3, 0.22, max(rain, mire)), 1.0), mix(0.09, 0.05, pool), glaze);
	SPECULAR = glint;
	AO = detail.a;
	AO_LIGHT_AFFECT = 0.4;
	vec3 n = vec3(detail.xy, 0.0);
	n.z = sqrt(max(0.0, 1.0 - dot(n.xy * 2.0 - 1.0, n.xy * 2.0 - 1.0))) * 0.5 + 0.5;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.25;
}
