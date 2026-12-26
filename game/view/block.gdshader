shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// What nearly everything is made of. It goes thin around anyone it hides.
#include "block.gdshaderinc"
#include "thin.gdshaderinc"
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
#include "season.gdshaderinc"
// How much of the season its green takes on: none, but for a bush.
uniform float turns = 0.0;

varying vec3 spot;
varying flat vec2 start;

void vertex() {
	COLOR.rgb = pow(in_season(COLOR.rgb, turns), vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	if (is_indoors(spot) || !IN_SHADOW_PASS && is_cut_away(spot, FRAGCOORD.xy) || !IN_SHADOW_PASS && hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_around(spot))) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR, dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * bounced(spot) + ALBEDO * night_light(spot, faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
