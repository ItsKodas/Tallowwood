shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Like block.gdshader, for what stands up and moves in the wind: trees, bushes, saplings and crops. A tree's leaves go thin first, and its
// trunk only right around someone. UV.x is how loose a part is, from 0 to 1 at the tip of a hanging leaf.
#include "block.gdshaderinc"
#include "thin.gdshaderinc"
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
#include "season.gdshaderinc"
#include "wind.gdshaderinc"
// How high its top is, or 0 to keep still, and how much of the wind it gives to.
uniform float tall = 0.0;
uniform float gives = 1.0;
// How much of the season its green takes on.
uniform float turns = 0.0;

// What it does in its season: nothing for a gum, which is green all year.
const int WATTLE = 1;
const int JACARANDA = 2;
uniform int blooms = 0;
// Whether a wattle that's falling is in flower, 0 or 1, as its foot's on the move. -1 goes by where it stands.
uniform int falls_in_flower = -1;
// How wide a tuft of blossom is, in tiles, and its colours.
const float TUFT = 0.13;
const vec3 WATTLE_GREEN[3] = vec3[3](vec3(0.45, 0.64, 0.38), vec3(0.54, 0.69, 0.41), vec3(0.39, 0.58, 0.36));
// How much green there is through the gold when it's right out.
const float SHOWS_THROUGH = 0.12;
const vec3 WATTLE_GOLD[3] = vec3[3](vec3(0.90, 0.82, 0.25), vec3(0.95, 0.90, 0.48), vec3(0.82, 0.78, 0.24));
// Blossom glows a little in the shade, and greener, or it goes orange there and looks like fruit.
const vec3 BLOSSOM_GLOWS = vec3(0.10, 0.46, 0.07);
const vec3 JACARANDA_PURPLE[3] = vec3[3](vec3(0.55, 0.40, 0.78), vec3(0.65, 0.50, 0.86), vec3(0.44, 0.31, 0.68));

varying vec3 spot;
// The same, before the wind moved it, so blossom stays on its own twig.
varying vec3 still;
varying flat vec2 start;
varying flat float all_over;
// Whether this one's in flower. A whole tree comes out at once, on its own day: a few gold tufts on a green one look like fruit.
varying flat float is_out;

// A leaf's colour with the season's blossom over it. A jacaranda comes out a tuft at a time.
vec3 in_flower(vec3 color) {
	vec3 own = pow(color, vec3(1.0 / 2.2));
	bool is_green = own.g > own.r && own.g > own.b * 1.3;
	vec3 tuft = floor(still / TUFT);
	vec3 luck = season_luck(tuft.xz + tuft.y * vec2(17.0, 31.0));
	if (blooms == WATTLE) {
		// It's made covered in gold, which goes to leaf when it isn't out.
		if (!is_green && own.b < own.g * 0.7) {
			own = is_out < 0.5 || luck.x < SHOWS_THROUGH ? WATTLE_GREEN[int(luck.y * 2.99)] : WATTLE_GOLD[int(luck.y * 2.99)];
		}
	} else if (is_green && luck.x < season_blooms.y * 0.95) {
		own = JACARANDA_PURPLE[int(luck.y * 2.99)];
	}
	return pow(own, vec3(2.2));
}

// Whether the wattle on this tile is in flower. The same sum as SeasonLook.is_out, in whole numbers so it's the same on every PC.
bool is_out_at(vec2 foot) {
	ivec2 tile = ivec2(floor(foot));
	uint luck = uint(tile.x) * 374761393u + uint(tile.y) * 668265263u;
	luck = (luck ^ (luck >> 13u)) * 1274126177u;
	luck = (luck ^ (luck >> 16u)) & 1023u;
	return float(luck) < (season_blooms.x + 1.0) * 1024.0;
}

void vertex() {
	COLOR.rgb = pow(in_season(COLOR.rgb, turns), vec3(2.2));
	still = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = blown(VERTEX, MODEL_MATRIX, UV.x, tall, gives);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	all_over = gone_from_tree(MODEL_MATRIX[3].xyz);
	is_out = falls_in_flower >= 0 ? float(falls_in_flower) : float(is_out_at(MODEL_MATRIX[3].xz));
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	if (is_indoors(spot) || !IN_SHADOW_PASS && is_cut_away(spot, FRAGCOORD.xy) || !IN_SHADOW_PASS && hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_here(COLOR.rgb, spot, all_over))) {
		discard;
	}
	// What goes thin is worked out from its own colour, above, or a purple leaf would be taken for trunk.
	ALBEDO = blooms > 0 ? in_flower(COLOR.rgb) : COLOR.rgb;
	ROUGHNESS = 1.0;
	vec3 gold = blooms == WATTLE && ALBEDO.r > ALBEDO.g * 1.05 && ALBEDO.b < ALBEDO.g * 0.5 ? BLOSSOM_GLOWS : vec3(0.0);
	EMISSION = ALBEDO * gold + shine(COLOR, dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * bounced(spot) + ALBEDO * night_light(spot, faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
