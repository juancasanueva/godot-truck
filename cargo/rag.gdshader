shader_type spatial;
render_mode cull_disabled;
// A strip of cloth nailed up by its top edge.

uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform float wind = 0.1;

void vertex() {
	float down = clamp(-VERTEX.y / 0.4, 0.0, 1.0);
	float wave = sin(TIME * 17.0 - down * 7.0 + VERTEX.z * 9.0) * 0.6 + sin(TIME * 27.0 - down * 11.0 - VERTEX.z * 14.0) * 0.4;
	VERTEX.x += wave * down * 0.05 * wind;
	VERTEX.z += sin(TIME * 11.0 - down * 5.0) * down * 0.025 * wind;
	NORMAL = normalize(NORMAL + vec3(0.0, wave * down * wind * 0.6, 0.0));
}

void fragment() {
	ALBEDO = texture(color, UV).rgb;
	NORMAL_MAP = texture(bump, UV).xyz;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.30, 0.02, 0.01);
}
