shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Tallowwood's ground, painted in dots as the stop's is (see ground.gdshader): the main street's bitumen with a dashed middle
// line, concrete footpaths in slabs, gravel lanes behind and between the shops, worn gravel where the footpaths carry on out
// of town to the west, and grass round it all. The kerbs are blocks in TownGround. Everything here is in the town's own cells,
// as Town has them.
uniform sampler2D grain : filter_nearest, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_enable;
// How soaked it is after rain, from 0 to 1.
uniform float soaked = 0.0;
// The street, as Town.BITUMEN and Town.FOOTPATHS: x, y, end x, end y.
uniform vec4 bitumen = vec4(0.0, 18.0, 64.0, 24.0);
uniform vec4 north_path = vec4(0.0, 16.0, 64.0, 18.0);
uniform vec4 south_path = vec4(0.0, 24.0, 64.0, 26.0);
// The town's own cells. The road runs on past both ends.
uniform vec2 size = vec2(64.0, 40.0);
// About how far west the footpaths carry on as worn gravel.
uniform float track_to = -8.0;
// One dot for each of the town's cells, lit where there's gravel: the lane behind the shops and the ways between them.
uniform sampler2D gravel : filter_nearest, repeat_disable, hint_default_black;
// Where the jacarandas on the street stand.
uniform vec2 jacarandas[2];
#include "res://view/night.gdshaderinc"
#include "res://view/season.gdshaderinc"

const float GRAIN = 224.0;
const float TILE = 32.0;
const vec3 SOIL = vec3(0.58, 0.52, 0.36);
const vec3 GRAVEL[3] = vec3[3](vec3(0.70, 0.60, 0.50), vec3(0.76, 0.67, 0.56), vec3(0.83, 0.75, 0.64));
const vec3 TAR[3] = vec3[3](vec3(0.40, 0.38, 0.43), vec3(0.37, 0.35, 0.40), vec3(0.44, 0.42, 0.47));
const vec3 LINES = vec3(0.91, 0.86, 0.75);
// Old concrete: a little warm, the joins between slabs darker.
const vec3 SLABS[3] = vec3[3](vec3(0.76, 0.73, 0.66), vec3(0.72, 0.69, 0.62), vec3(0.79, 0.76, 0.69));
const vec3 JOINS = vec3(0.60, 0.57, 0.51);
const float SLAB = 1.5;
const float SOAKED_DARKER = 0.2;

// How far out from one its petals fall, in cells, and their colours.
const float PETALS = 2.6;
const vec3 PETAL[2] = vec3[2](vec3(0.66, 0.52, 0.86), vec3(0.55, 0.40, 0.78));

varying vec2 spot;
varying float level;
varying flat float dots;

bool is_gravel(vec2 at) {
	ivec2 cell = ivec2(floor(at));
	if (any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, textureSize(gravel, 0)))) {
		return false;
	}
	return texelFetch(gravel, cell, 0).r > 0.5;
}

bool inside(vec2 at, vec4 rect) {
	return at.x >= rect.x && at.y >= rect.y && at.x < rect.z && at.y < rect.w;
}

// Whether that's on a footpath's worn gravel out to the west. It's ragged at its end and on the side away from the road, as
// nobody edges it, and narrower the further out it goes. On the road's side only the odd tuft has grown in. wears is how far in
// the grass has got, about 0 on average.
bool on_track(vec2 at, vec4 path, float wears, bool road_is_after) {
	float from_road = road_is_after ? path.w - at.y : at.y - path.y;
	float grown = 0.1 + 0.35 * clamp(at.x / track_to, 0.0, 1.0) + wears;
	return at.x < 0.0 && at.x > track_to + wears * 2.5 && from_road > wears - 0.12 && from_road < path.w - path.y - grown;
}

// Whatever's under a jacaranda in flower, with what it's dropped: thick near the trunk, and only a few at the edge.
vec3 under_jacarandas(vec3 color, vec2 at, float speck) {
	for (int i = 0; i < 2 && season_blooms.y > 0.0; i++) {
		float near = 1.0 - distance(at, jacarandas[i]) / PETALS;
		if (near > 0.0 && speck < season_blooms.y * near * 0.75) {
			return PETAL[speck < 0.3 ? 0 : 1];
		}
	}
	return color;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	level = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	dots = max(round(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 * sqrt(0.5)), 4.0);
}

void fragment() {
	vec2 dot_at = floor(spot * dots + 0.125) + 0.5;
	vec2 at = dot_at / dots;
	float speck = texture(grain, dot_at / GRAIN).r;
	float patch = texture(patches, at / TILE / 1.7).r;
	float wet = texture(patches, at / TILE / 0.6 + vec2(0.31, 0.77)).r;
	float edge = (speck - 0.5) * 0.5;
	bool in_town = at.x >= 0.0 && at.x < size.x;
	vec3 color;
	if (at.y >= bitumen.y && at.y < bitumen.w) {
		// Out past the town the road's edges are ragged, as a country road's are.
		float ragged = in_town ? 0.0 : edge * 0.6;
		if (at.y < bitumen.y + ragged || at.y > bitumen.w - 0.02 + ragged) {
			color = GRAVEL[int(speck * 2.99)];
		} else {
			color = TAR[int(speck * 2.99)];
			float middle = (bitumen.y + bitumen.w) / 2.0;
			if (abs(at.y - middle) < 0.07 && mod(at.x, 3.0) < 1.6) {
				color = LINES;
			}
		}
	} else if (in_town && (inside(at, north_path) || inside(at, south_path))) {
		color = SLABS[int(speck * 2.99)];
		vec2 slab = fract(vec2(at.x / SLAB, (at.y - north_path.y) / 1.0));
		if (slab.x < 0.04 || abs(at.y - (north_path.y + 1.0)) < 0.03 || abs(at.y - (south_path.y + 1.0)) < 0.03) {
			color = JOINS;
		}
	} else if (on_track(at, north_path, (patch - 0.5) * 0.9 + edge * 0.7, true) || on_track(at, south_path, (wet - 0.5) * 0.9 + edge * 0.7, false)) {
		color = GRAVEL[int(speck * 2.99)];
	} else if (is_gravel(at + vec2(edge * 0.4, edge * 0.3))) {
		color = GRAVEL[int(speck * 2.99)];
	} else {
		color = with_flowers(season_grass[clamp(int((speck * 0.45 + patch * 0.75 - 0.1) * 4.0), 0, 3)].rgb, at, dots, patch);
		if (wet > 0.73 + speck * 0.12) {
			color = mix(season_dry.rgb, SOIL, step(0.86, wet + speck * 0.1));
		}
	}
	color = under_jacarandas(color, at, speck);
	ALBEDO = pow(color * (1.0 - SOAKED_DARKER * soaked), vec3(2.2));
	ROUGHNESS = 1.0;
	vec3 here = vec3(at.x, level, at.y);
	EMISSION = ALBEDO * night_light(here, vec3(0.0), FRAGCOORD.xy + ground_scroll);
}
