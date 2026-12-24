shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

// A roof, and the shingles, tiles or copper laid on it. It goes thin around anyone it hides, like block.gdshader.
#include "block.gdshaderinc"
#include "thin.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
#include "runs_off.gdshaderinc"

// How many boards there are in a tile, from inside.
const float ROWS = 3.0;

// The boards under it, from inside. About as brown as the walls' are.
const vec3 INSIDE = vec3(0.56, 0.37, 0.21);

// The little streaks of rain that run down it: how wide each one's path is, how far apart they are on it, how long, and how fast, in
// tiles. A soaked roof's darker.
const vec3 STREAK = vec3(0.62, 0.78, 0.90);
const float PATH = 0.1;
const float APART = 1.7;
const float LONG = 0.34;
const float RUNS = 1.5;
const float SOAKED = 0.84;

varying vec3 spot;
// Which way it goes down on the map, or nothing where rain doesn't run.
varying vec2 downhill;
varying vec3 slope;
varying flat vec2 start;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slope = NORMAL;
	downhill = UV;
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

// How much of a streak there is here, from 0 to 1.
float streak_at(vec2 at, vec2 down) {
	float along = dot(at, down);
	float across = dot(at, vec2(-down.y, down.x));
	float path = floor(across / PATH);
	float speed = RUNS * (0.7 + 0.6 * chance(vec2(path, 2.0)));
	float run = (along - land_clock * speed) / APART + chance(vec2(path, 4.0));
	float there = step(1.0 - mix(0.26, 0.46, heavy) * wet, chance(vec2(path, floor(run) + 40.0)));
	float behind = (1.0 - fract(run)) * APART;
	return there * step(behind, LONG) * (1.0 - 0.6 * behind / LONG);
}

void fragment() {
	// It still keeps the sun off the room once it can't be seen.
	if (!IN_SHADOW_PASS && is_cut_away(spot, FRAGCOORD.xy)) {
		discard;
	}
	if (!IN_SHADOW_PASS && hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_around(spot))) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	if (wet > 0.0 && FRONT_FACING && !IN_SHADOW_PASS && dot(downhill, downhill) > 0.5) {
		ALBEDO = mix(ALBEDO * mix(1.0, SOAKED, wet), STREAK, 0.6 * streak_at(spot.xz, normalize(downhill)));
	}
	// From in the room, which is only ever in first person, it's boards across rafters.
	vec3 lit_at = spot;
	if (!FRONT_FACING && PROJECTION_MATRIX[2][3] != 0.0) {
		lit_at = in_room(spot);
		bool is_along_x = abs(slope.x) > abs(slope.z);
		float down = (is_along_x ? spot.x * sign(slope.x) : spot.z * (slope.z < 0.0 ? -1.0 : 1.0)) * ROWS;
		bool is_rafter = fract((is_along_x ? spot.z : spot.x) + 0.06) < 0.12;
		float board = fract(down);
		ALBEDO = INSIDE * (is_rafter ? 0.62 : board < 0.09 ? 0.72 : mod(floor(down), 2.0) < 0.5 ? 1.0 : 0.92);
	}
	ROUGHNESS = 1.0;
	EMISSION = shine(vec4(ALBEDO, COLOR.a), dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * night_light(lit_at, faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
