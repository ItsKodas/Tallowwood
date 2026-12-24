shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Rain once it's come off a roof: dripping from the edges, running along a gutter, or pouring from a spout. Gutters makes the shapes, with
// UV as where on one it is, in tiles, and UV2.x as which it is.
// Seconds, like TIME, but it stops while the game's paused. See Main._hold_still.
global uniform float land_clock;
#include "thin.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "runs_off.gdshaderinc"

// How dark it is outside, from 0 to 1, as the lamps come on, in a storm too. The water has no light on it, so it's dimmed by this or it'd shine at night.
uniform float lamps = 0.0;
const float NIGHT = 0.22;
const vec3 WATER = vec3(0.40, 0.58, 0.76);
const vec3 SHINE = vec3(0.72, 0.86, 0.95);
// How wide a column of drops is, how far apart they are down it, and how fast they fall, in tiles.
const float COLUMN = 0.11;
const float APART = 1.5;
const float FALLS = 4.6;
const float DROP = 0.2;

varying vec3 spot;
varying flat vec2 start;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

// Whether a drop's coming down this column, and how far down the column it is just now: x is 1 if there is one.
float has_drop(float column, float count) {
	return step(1.0 - mix(0.3, 0.75, heavy), chance(vec2(column, count))) * step(chance(vec2(column, 7.0)), 0.25 + 0.75 * wet);
}

void fragment() {
	if (is_cut_away(spot, FRAGCOORD.xy) || hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_around(spot))) {
		discard;
	}
	int kind = int(UV2.x + 0.5);
	float solid = 0.0;
	vec3 color = WATER;
	if (kind <= 1) {
		float column = floor(UV.x / COLUMN);
		float first = chance(vec2(column, 3.0)) * APART;
		if (kind == 0) {
			float down = UV2.y - UV.y;
			float along = (land_clock * FALLS + first - down) / APART;
			float behind = fract(along) * APART;
			solid = has_drop(column, floor(along)) * step(behind, DROP) * step(0.2, fract(UV.x / COLUMN)) * 0.75;
			color = behind < 0.07 ? SHINE : WATER;
		} else {
			// Each ring's there for a moment, as its drop gets to the ground.
			float along = (land_clock * FALLS + first - UV2.y) / APART;
			float since = fract(along) * APART / FALLS;
			vec2 off = vec2(fract(UV.x / COLUMN) - 0.5, UV.y / COLUMN - 1.1);
			float ring = abs(length(off) - 0.25 - since * 4.0);
			solid = has_drop(column, floor(along)) * step(since, 0.16) * step(ring, 0.28) * 0.7;
			color = SHINE;
		}
	} else if (kind == 2) {
		float run = fract(UV.x * 1.3 - land_clock * 1.7 + 0.15 * sin(UV.y * 9.0));
		solid = run < 0.45 ? 0.85 : 0.55;
		color = run < 0.16 ? SHINE : WATER;
		solid *= smoothstep(0.02, 0.3, wet);
	} else if (kind == 3) {
		float side = floor(UV.y * 4.0);
		float run = fract(UV.x * 1.1 - land_clock * 3.2 + chance(vec2(side, 1.0)));
		float edge = abs(UV.y - 0.5) * 2.0;
		solid = edge < mix(0.45, 1.0, max(heavy, 0.4 * wet)) ? 0.85 : 0.0;
		color = run < 0.3 ? SHINE : WATER;
		solid *= step(0.05, wet);
	} else {
		float beat = floor(land_clock * 9.0);
		vec2 cell = floor(UV / 0.07);
		float far = length(UV) / 0.3;
		solid = step(chance(cell + beat * 13.0), 0.75 * (1.0 - far)) * 0.8 * step(0.05, wet);
		color = SHINE;
	}
	if (solid <= 0.0) {
		discard;
	}
	ALBEDO = color * (1.0 - NIGHT * lamps);
	ALPHA = solid;
}
