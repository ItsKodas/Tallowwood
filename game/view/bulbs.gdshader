shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Christmas bulbs, made like any block. Every one is a lamp, so a vertex color's alpha says when it twinkles instead.
#include "block.gdshaderinc"
#include "thin.gdshaderinc"
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
#include "twinkle.gdshaderinc"

varying vec3 spot;
varying flat vec2 start;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	if (is_indoors(spot) || !IN_SHADOW_PASS && is_cut_away(spot, FRAGCOORD.xy) || !IN_SHADOW_PASS && hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_around(spot))) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * (lift * (1.0 - dark_for(CAMERA_VISIBLE_LAYERS)) + lamps * 1.4 * twinkle(COLOR.a, land_clock)) + ALBEDO * bounced(spot) + ALBEDO * night_light(spot, faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
