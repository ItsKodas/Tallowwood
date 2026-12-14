shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Darkens the pixels right behind the edge of anything that stands well in front of them. A gap with something in front on
// both sides is a hole in thin leaves, so it's left as it is.
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform float step_back = 0.42;
uniform float darkness = 0.4;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float distance_at(vec2 uv, mat4 from_screen) {
	vec4 seen = from_screen * vec4(uv * 2.0 - 1.0, texture(depths, uv).x * 2.0 - 1.0, 1.0);
	return -seen.z / seen.w;
}

void fragment() {
	vec2 pixel = 1.0 / VIEWPORT_SIZE;
	float here = distance_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	bool right = here - distance_at(SCREEN_UV + vec2(pixel.x, 0.0), INV_PROJECTION_MATRIX) > step_back;
	bool left = here - distance_at(SCREEN_UV - vec2(pixel.x, 0.0), INV_PROJECTION_MATRIX) > step_back;
	bool below = here - distance_at(SCREEN_UV + vec2(0.0, pixel.y), INV_PROJECTION_MATRIX) > step_back;
	bool above = here - distance_at(SCREEN_UV - vec2(0.0, pixel.y), INV_PROJECTION_MATRIX) > step_back;
	bool is_hole = right && left || below && above;
	ALBEDO = vec3((right || left || below || above) && !is_hole ? darkness : 1.0);
}
