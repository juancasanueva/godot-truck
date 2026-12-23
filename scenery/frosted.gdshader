shader_type spatial;
// Stone and timber with snow on top.

uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
// 1 where wheels have swept most of the snow away.
uniform float trodden = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(color, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float light = dot(c, vec3(0.3, 0.6, 0.1));
	float lie = smoothstep(0.42, 0.66, up.y + (light - 0.3) * 0.35 + sin(place.x * 9.0) * sin(place.z * 11.0) * 0.05);
	float rut = smoothstep(0.62, 0.30, abs(abs(place.z) - 0.86)) * 0.75 + 0.25;
	float drift = sin(place.x * 1.7 + place.z * 2.3) * sin(place.x * 0.9 - place.z * 3.1) * 0.5 + 0.5;
	lie *= 1.0 - trodden * clamp(rut + drift * 0.55 - light * 0.3, 0.0, 1.0);
	c = mix(vec3(light), c, 0.55);
	ALBEDO = mix(c * tint, vec3(0.84, 0.88, 0.93), lie);
	ROUGHNESS = mix(max(o.g, 0.4), 0.82, lie);
	METALLIC = 0.0;
	SPECULAR = 0.3;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = texture(bump, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.25, lie);
}
