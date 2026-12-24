shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

// Shingles or tiles, in rows that go down the slope, or sheets of copper with a seam between each. It goes thin around anyone it hides, like block.gdshader.
#include "block.gdshaderinc"
#include "thin.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"

// How many rows there are in a tile, and how many shingles along each.
const float ROWS = 3.0;
const float ALONG = 2.5;
// How many sheets there are in a tile, and in how many tiles down the slope one ends and the next starts.
const float SHEETS = 2.0;
const float SHEET_LONG = 1.5;

// The boards under it, from inside. About as brown as the walls' are.
const vec3 INSIDE = vec3(0.56, 0.37, 0.21);

uniform bool is_sheets = false;

varying vec3 spot;
varying vec3 slope;
varying flat vec2 start;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slope = NORMAL;
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	// It still keeps the sun off the room once it can't be seen.
	if (!IN_SHADOW_PASS && is_cut_away(spot, FRAGCOORD.xy)) {
		discard;
	}
	if (!IN_SHADOW_PASS && hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_around(spot))) {
		discard;
	}
	bool is_along_x = abs(slope.x) > abs(slope.z);
	float down = (is_along_x ? spot.x * sign(slope.x) : spot.z * (slope.z < 0.0 ? -1.0 : 1.0)) * ROWS;
	float across = (is_along_x ? spot.z : spot.x) * ALONG + 0.5 * mod(floor(down), 2.0);
	float shade = fract(sin(dot(vec2(floor(down), floor(across)), vec2(12.9898, 78.233))) * 43758.5453);
	float edge = step(0.72, fract(down));
	ALBEDO = COLOR.rgb * mix(0.86, 1.14, shade) * mix(1.0, 0.62, edge) * (fract(across) < 0.12 ? 0.8 : 1.0);
	if (is_sheets) {
		float sheet = (is_along_x ? spot.z : spot.x) * SHEETS;
		// Joins are staggered from one sheet to the next.
		float length_down = down / ROWS / SHEET_LONG + 0.5 * mod(floor(sheet), 2.0);
		// Only a little from sheet to sheet: any more and whole sheets jump to another of the screen's few colours.
		float tint = fract(sin(dot(vec2(floor(length_down), floor(sheet)), vec2(12.9898, 78.233))) * 43758.5453);
		// A raised seam, dark on one side and catching the light on the other.
		float seam = fract(sheet) < 0.14 ? 0.66 : fract(sheet) < 0.28 ? 1.16 : 1.0;
		ALBEDO = COLOR.rgb * mix(0.965, 1.035, tint) * seam * (fract(length_down) < 0.06 ? 0.8 : 1.0);
	}
	// From in the room, which is only ever in first person, it's boards across rafters.
	vec3 lit_at = spot;
	if (!FRONT_FACING && PROJECTION_MATRIX[2][3] != 0.0) {
		lit_at = in_room(spot);
		bool is_rafter = fract((is_along_x ? spot.z : spot.x) + 0.06) < 0.12;
		float board = fract(down);
		ALBEDO = INSIDE * (is_rafter ? 0.62 : board < 0.09 ? 0.72 : mod(floor(down), 2.0) < 0.5 ? 1.0 : 0.92);
	}
	ROUGHNESS = 1.0;
	EMISSION = shine(vec4(ALBEDO, COLOR.a), dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * night_light(lit_at, faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
