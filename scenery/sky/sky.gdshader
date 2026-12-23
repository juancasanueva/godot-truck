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
// How bright the sun or moon itself is drawn.
uniform float disc = 1.0;
uniform float stars = 0.0;
// The moon is painted, with its light coming from elsewhere (see Looks).
uniform vec3 moon = vec3(0.0, 1.0, 0.0);
uniform float moon_size = 0.0;
// What metal and shadows see below the horizon.
uniform vec3 land : source_color = vec3(0.2, 0.2, 0.12);

float luck(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.1370));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// One star in some of the cells of a grid around the eye.
vec3 star_field(vec3 d) {
	vec3 at = d * 95.0;
	vec3 cell = floor(at);
	float chance = luck(cell);
	vec3 middle = vec3(luck(cell + 7.0), luck(cell + 19.0), luck(cell + 31.0)) * 0.6 + 0.2;
	float far = length(at - cell - middle);
	float bright = pow(luck(cell + 53.0), 5.0) * 2.2 + 0.12;
	return mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.70), luck(cell + 71.0)) * step(0.80, chance) * smoothstep(0.13, 0.0, far) * bright;
}

void sky() {
	vec3 d = EYEDIR;
	float bearing = atan(d.x, -d.z) - atan(LIGHT0_DIRECTION.x, -LIGHT0_DIRECTION.z);
	float up = acos(clamp(max(d.y, -0.02), -1.0, 1.0)) / PI;
	// The picture holds a little more than its upper half.
	vec2 uv = vec2(bearing / TAU + sun_at, up * 4096.0 / 2176.0);
	vec3 c = textureLod(picture, uv, 0.0).rgb;
	c = c * c * 4.0 * tint * energy;
	float glow = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += LIGHT0_COLOR * (pow(glow, 1400.0) * 14.0 + pow(glow, 60.0) * 0.22) * energy * disc;
	if (stars > 0.0) {
		c += star_field(d) * stars * smoothstep(0.0, 0.22, d.y);
	}
	if (moon_size > 0.0) {
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), moon));
		vec2 on = vec2(dot(d, side), dot(d, cross(moon, side))) / moon_size;
		float r = length(on);
		float near = max(dot(d, moon), 0.0);
		// Dark seas on a bright ball, and the glow of thin air around it.
		float seas = sin(on.x * 4.1 + 0.6) * sin(on.y * 3.7 - 0.9) + 0.6 * sin(on.x * 7.3 - on.y * 5.1);
		float face = 1.0 - 0.34 * smoothstep(0.05, 0.9, seas) - 0.14 * r * r;
		c = mix(c, vec3(1.0, 0.95, 0.85) * face * 2.1, step(0.0, dot(d, moon)) * smoothstep(1.0, 0.94, r));
		c += vec3(0.45, 0.58, 0.85) * (pow(near, 900.0) * 0.16 + pow(near, 40.0) * 0.035);
	}
	vec3 mist = haze * haze_energy * (1.0 + 0.9 * pow(glow, 5.0));
	c = mix(c, mist, exp(-max(d.y, 0.0) / haze_height) * 0.86);
	COLOR = mix(c, land * (0.35 + 0.65 * max(LIGHT0_DIRECTION.y, 0.0)) * LIGHT0_ENERGY * 0.5, smoothstep(0.01, -0.05, d.y));
}
