shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Like block.gdshader, for trees. Their leaves go first, and their trunks only right around someone.
#include "block.gdshaderinc"
#include "thin.gdshaderinc"
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
#include "season.gdshaderinc"

// What it does in its season: nothing for a gum, which is green all year.
const int WATTLE = 1;
const int JACARANDA = 2;
uniform int blooms = 0;
// How wide a tuft of blossom is, in tiles, and its colours.
const float TUFT = 0.13;
const vec3 WATTLE_GREEN = vec3(0.48, 0.65, 0.36);
const vec3 WATTLE_YELLOW[2] = vec3[2](vec3(0.96, 0.82, 0.25), vec3(0.99, 0.87, 0.48));
const vec3 JACARANDA_PURPLE[3] = vec3[3](vec3(0.55, 0.40, 0.78), vec3(0.65, 0.50, 0.86), vec3(0.44, 0.31, 0.68));

varying vec3 spot;
varying flat vec2 start;
varying flat float all_over;

// A leaf's colour with the season's blossom over it, in tufts, so a tree that's coming out does it a tuft at a time.
vec3 in_flower(vec3 color) {
	vec3 own = pow(color, vec3(1.0 / 2.2));
	bool is_green = own.g > own.r && own.g > own.b * 1.3;
	vec3 tuft = floor(spot / TUFT);
	vec3 luck = season_luck(tuft.xz + tuft.y * vec2(17.0, 31.0));
	if (blooms == WATTLE) {
		// The yellow it's made with goes to leaf as it finishes.
		if (!is_green && own.b < own.g * 0.7 && luck.x < -season_blooms.x) {
			own = WATTLE_GREEN;
		} else if (is_green && luck.x < season_blooms.x * 0.72) {
			own = WATTLE_YELLOW[int(luck.y * 1.99)];
		}
	} else if (is_green && luck.x < season_blooms.y * 0.95) {
		own = JACARANDA_PURPLE[int(luck.y * 2.99)];
	}
	return pow(own, vec3(2.2));
}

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
	// What goes thin is worked out from its own colour, above, or a purple leaf would be taken for trunk.
	ALBEDO = blooms > 0 ? in_flower(COLOR.rgb) : COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR, dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * night_light(spot, faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
