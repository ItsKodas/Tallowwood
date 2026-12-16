shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, shadows_disabled, cull_disabled, unshaded;

// A window pane: hardly there, with a couple of streaks across it where the sky catches it. It never keeps the sun out.
#include "thin.gdshaderinc"
#include "cutaway.gdshaderinc"
// What color the sky is, and how bright. Houses sets it.
uniform vec3 sky = vec3(0.6, 0.75, 0.85);
const float TINT = 0.16;
const float STREAK = 0.5;

varying vec3 spot;
varying flat vec2 start;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	if (is_cut_away(spot, FRAGCOORD.xy) || hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_around(spot))) {
		discard;
	}
	float across = fract((spot.x + spot.z) * 2.0 + spot.y * 1.3);
	float streak = step(0.3, across) * step(across, 0.48) + step(0.58, across) * step(across, 0.64);
	ALBEDO = sky;
	ALPHA = mix(TINT, STREAK, streak);
}
