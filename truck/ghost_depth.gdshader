shader_type spatial;
// Puts the ghost into the depth buffer without colouring anything.
render_mode blend_mix, depth_draw_always, cull_back, unshaded, shadows_disabled, fog_disabled;

void fragment() {
	ALPHA = 0.0;
}
