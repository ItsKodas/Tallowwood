shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Dashes running along a pipe, the way the water goes: UV.x is how far along one tile it is.
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	ALBEDO = tint;
	ALPHA = step(fract(UV.x * 2.0 - TIME * 1.1), 0.42) * 0.95;
}
