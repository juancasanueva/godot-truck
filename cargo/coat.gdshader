shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The coat of a goat: many layers of the same skin, one above the other, with holes between the hairs.
// Vertex colours: red is the length of the hair in decimetres, green what the part is, blue the layer.

#include "goat.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// Used for the shadow, which is cast by a single skin half way out.
uniform float swell = 0.0;
// How the hair is pulled, in the goat's own space: gravity, and whatever throws the goat about.
instance uniform vec3 pull = vec3(0.0, -1.0, 0.0);
instance uniform float who = 0.0;

varying vec3 rest;
varying float layer;
varying flat float hoof;

void vertex() {
	rest = VERTEX;
	layer = COLOR.b;
	hoof = COLOR.g;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	pose(p, n);
	float far = max(layer, swell);
	float hair = COLOR.r * 0.1;
	// Hair stands up at the root and hangs further down towards the tip, but never into the skin.
	vec3 hang = pull - n * min(dot(pull, n), 0.0) * 0.85;
	vec3 way = normalize(n * (1.0 - 0.55 * far) + hang * far * 1.35);
	VERTEX = p + way * hair * far;
	NORMAL = normalize(mix(n, way, 0.35 * far));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * 165.0;
	vec2 cell = floor(at);
	float one = hash(cell);
	vec2 off = at - cell - 0.5 - (vec2(hash(cell + 7.0), hash(cell + 13.0)) - 0.5) * 0.45;
	float locks = texture(noise, UV * 7.0).g;
	float tall = mix(0.35, 1.0, one) * mix(0.55, 1.15, locks);
	if (layer > 0.01 && (layer > tall || length(off) > 0.62 * (1.0 - 0.72 * layer / tall))) {
		discard;
	}
	// Black to behind the shoulder, white from there: the mark of the breed. The edge is ragged.
	float edge = 0.035 + 0.05 * (texture(noise, vec2(rest.y * 0.9, rest.z * 0.9 + who)).r - 0.5) + (one - 0.5) * 0.03 + (who - 0.5) * 0.06;
	float dark = smoothstep(edge - 0.006, edge + 0.006, rest.x);
	vec3 white = mix(vec3(0.70, 0.64, 0.53), vec3(0.84, 0.81, 0.74), smoothstep(-0.25, 0.25, rest.y + 0.3 * (locks - 0.5)));
	vec3 black = mix(vec3(0.012, 0.010, 0.009), vec3(0.050, 0.033, 0.022), one * locks);
	vec3 color = mix(white * mix(0.86, 1.06, one), black, dark);
	color = mix(color, vec3(0.035, 0.028, 0.024), step(0.4, hoof));
	ALBEDO = color;
	ROUGHNESS = mix(0.88, 0.55, dark);
	SPECULAR = 0.28;
	AO = mix(0.30, 1.0, smoothstep(0.0, 0.75, layer + step(0.4, hoof)));
	AO_LIGHT_AFFECT = 0.55;
	BACKLIGHT = color * 0.35 * layer;
	NORMAL = normalize(NORMAL + (vec3(hash(cell + 3.0), hash(cell + 5.0), 0.5) - 0.5) * 0.55 * layer);
}
