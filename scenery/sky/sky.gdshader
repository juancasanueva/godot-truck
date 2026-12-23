shader_type sky;
render_mode use_quarter_res_pass;
// A photographed sky, turned so that its sun is where the light comes from.

uniform sampler2D picture : filter_linear, repeat_enable;
uniform float sun_at = 0.6;
uniform float energy = 1.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 haze : source_color = vec3(0.6, 0.7, 0.8);
uniform float haze_height = 0.10;
uniform float haze_energy = 1.0;
// What metal and shadows see below the horizon.
uniform vec3 land : source_color = vec3(0.2, 0.2, 0.12);

void sky() {
	vec3 d = EYEDIR;
	float bearing = atan(d.x, -d.z) - atan(LIGHT0_DIRECTION.x, -LIGHT0_DIRECTION.z);
	float up = acos(clamp(max(d.y, -0.02), -1.0, 1.0)) / PI;
	// The picture holds a little more than its upper half.
	vec2 uv = vec2(bearing / TAU + sun_at, up * 4096.0 / 2176.0);
	vec3 c = textureLod(picture, uv, 0.0).rgb;
	c = c * c * 4.0 * tint * energy;
	float glow = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += LIGHT0_COLOR * (pow(glow, 1400.0) * 14.0 + pow(glow, 60.0) * 0.22) * energy;
	vec3 mist = haze * haze_energy * (1.0 + 0.9 * pow(glow, 5.0));
	c = mix(c, mist, exp(-max(d.y, 0.0) / haze_height) * 0.86);
	COLOR = mix(c, land * (0.35 + 0.65 * max(LIGHT0_DIRECTION.y, 0.0)) * LIGHT0_ENERGY * 0.5, smoothstep(0.01, -0.05, d.y));
}
