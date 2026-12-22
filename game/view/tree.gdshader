shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Like block.gdshader, for trees. Their leaves go first, and their trunks only right around someone.
#include "block.gdshaderinc"
#include "thin.gdshaderinc"
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"

varying vec3 spot;
varying flat vec2 start;
varying flat float all_over;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	all_over = gone_from_tree(MODEL_MATRIX[3].xyz);
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	if (is_indoors(spot) || !IN_SHADOW_PASS && is_cut_away(spot, FRAGCOORD.xy) || !IN_SHADOW_PASS && hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_here(COLOR.rgb, spot, all_over))) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR, dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * night_light(spot, faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
