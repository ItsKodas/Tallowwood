shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
// Each pixel once, however many of its faces are there, and marked so serve_edge.gdshader stays off it.
stencil_mode read, write, compare_not_equal, 1;

// A little warmth over what takes the food I'm holding, where it can be seen. See ServePulse.
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 1.0;
uniform float beat = 1.0;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;

const float LEAST = 0.15;
const float MOST = 0.35;

void fragment() {
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).x * 2.0 - 1.0, 1.0);
	bool is_behind = seen.z / seen.w > VERTEX.z + 1.0;
	ALBEDO = tint;
	ALPHA = is_behind ? 0.0 : mix(LEAST, MOST, beat) * strength;
}
