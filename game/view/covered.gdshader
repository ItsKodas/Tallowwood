shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_inverted, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;

// Someone behind a pot, a tree or a truck: every other pixel, in the color of their shirt.
uniform vec3 shirt : source_color;

// The pattern is stuck to the ground, so it doesn't crawl when the camera moves.
varying flat vec2 ground;

void vertex() {
	vec4 middle = PROJECTION_MATRIX * VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	ground = round((middle.xy / middle.w * 0.5 + 0.5) * VIEWPORT_SIZE);
}

void fragment() {
	vec2 at = floor(FRAGCOORD.xy) - ground;
	if (mod(at.x + at.y, 2.0) > 0.5) {
		discard;
	}
	ALBEDO = shirt;
	ALPHA = 1.0;
}
