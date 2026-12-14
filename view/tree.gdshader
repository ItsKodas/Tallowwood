shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
stencil_mode write, compare_always, 0;

// Like block.gdshader, for trees. Their tops go thin when I'm behind them.
#include "thin.gdshaderinc"

uniform float lamps = 0.0;
uniform float lift = 0.13;

varying flat float covers;
// The pattern is stuck to the tree, so it doesn't crawl when the camera moves.
varying flat vec2 ground;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	covers = covering(MODEL_MATRIX[3].xyz);
	vec4 middle = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	ground = round((middle.xy / middle.w * 0.5 + 0.5) * VIEWPORT_SIZE);
}

void fragment() {
	if (!IN_SHADOW_PASS && is_leaf(COLOR.rgb) && is_gone(floor(FRAGCOORD.xy) - ground, covers)) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * (lift + (1.0 - COLOR.a) * lamps * 1.4);
}
