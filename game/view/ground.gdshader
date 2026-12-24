shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The ground, painted as it's drawn, in dots as small as everything else's: short grass, paths, the gravel where drivers pull over, and the
// highway. Its edges match Plot.
uniform sampler2D grain : filter_nearest, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_enable;
// One dot for each cell, lit where there's a path.
uniform sampler2D paths : filter_nearest, repeat_disable, hint_default_black;
// The same for soil that's been dug, in red. The rows are drawn on top by Fields. Green is how it looks today, as Fields.WET
// and Fields.DRY: full where it's watered, half where a crop wants water, and none where it's as it always is.
// Blue is how worn it is, in thirds of the way back to grass.
uniform sampler2D dug : filter_nearest, repeat_disable, hint_default_black;
// Roads and the lines on them, and where asphalt meets the highway. CarParkLook makes them, and says what each color is for.
uniform bool has_roads = false;
uniform sampler2D roads : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D road_marks : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D openings : filter_nearest, repeat_disable, hint_default_black;
// The tile road_marks starts at.
uniform vec2 marks_from = vec2(0.0);
// How soaked it is after rain, from 0 to 1. Soaked ground is darker.
uniform float soaked = 0.0;
#include "night.gdshaderinc"

// How many dots the grain has across.
const float GRAIN = 224.0;
const float TILE = 32.0;
// The highway, as Plot has it: its far and near edges, its middle line, and how far each edge line is from that.
uniform float road_from = -9.6;
uniform float road_to = -2.9;
uniform float road_middle = -6.25;
uniform float road_lines = 3.0;
const float GRAVEL_TO = -0.35;

const vec3 GRASS[4] = vec3[4](vec3(0.33, 0.48, 0.27), vec3(0.43, 0.57, 0.30), vec3(0.49, 0.62, 0.31), vec3(0.60, 0.68, 0.36));
const vec3 DRY = vec3(0.70, 0.66, 0.42);
const vec3 SOIL = vec3(0.58, 0.52, 0.36);
const vec3 GRAVEL[3] = vec3[3](vec3(0.70, 0.60, 0.50), vec3(0.76, 0.67, 0.56), vec3(0.83, 0.75, 0.64));
const vec3 TAR[3] = vec3[3](vec3(0.46, 0.44, 0.49), vec3(0.43, 0.41, 0.46), vec3(0.49, 0.47, 0.52));
const vec3 LINES = vec3(0.91, 0.86, 0.75);
const float SOAKED_DARKER = 0.2;
// Dug soil: the bottom of the furrows, damp down the middle of them, and crumbs.
const vec3 DUG = vec3(0.54, 0.45, 0.32);
const vec3 DAMP = vec3(0.43, 0.35, 0.25);
const vec3 CRUMBS = vec3(0.66, 0.56, 0.42);
// Wet earth is darker and a little richer, and dry earth paler and dustier, by as much as Fields makes its rows.
const float WET_DARKER = 0.26;
const float DRY_PALER = 0.16;
const vec3 DUST = vec3(0.804, 0.733, 0.596);
// How far dug soil goes towards the bare ground's colour for each stage it wears, and how much of it grass is on by each one: fresh,
// settling, rough and gone.
const float WORN_PALER = 0.27;
const float GROWN[4] = float[4](0.0, 0.22, 0.6, 0.9);
// How far the loose earth around it reaches into the grass, in cells, at most.
const float SPILL = 0.32;

// How much is nibbled off the sides of a path, and how far its corners are filled in or rounded off, in cells.
const float NIBBLE = 0.2;
const float FILLS = 0.56;
const float ROUNDS = 0.3;

// Roads, as CarParkLook has them: what they're made of, and how a lane runs. The first row of tiles is the roadside's far one.
const int GRAVEL_ROAD = 1;
const int ASPHALT = 2;
const int ALONG = 1;
const int AWAY = 2;
const int BOTH = 3;
const int GREYED = 4;
const float MIDDLE = 128.0;
const float MARK_DOTS = 20.0;
const int ROADS_FROM = -2;
// Gravel roads are packed darker than what's loose on the roadside and on paths, and darker again where wheels run: this far
// either side of the middle of each half of a lane, and this wide.
const vec3 PACKED = vec3(0.96, 0.92, 0.89);
const vec3 WHEELS = vec3(0.84, 0.80, 0.76);
const float LOOSE = 0.6;
const float WHEELS_APART = 0.47;
const float WHEEL_WIDE = 0.17;
// What a lane cars can't use is greyed towards, and the lines of a space nobody will park in, on asphalt. On gravel they're as dark
// as the lane, or they'd be lost in it.
const vec3 IDLE = vec3(0.45, 0.43, 0.42);
const vec3 IDLE_LINES = vec3(0.61, 0.59, 0.565);
// How far loose gravel spills into the grass beside each kind, in tiles, at most.
const float GRAVEL_SPILL = 0.38;
const float ASPHALT_SPILL = 0.2;
// How round the corners are where asphalt meets the highway, in tiles.
const float FLARE = 1.8;
// The line cars wait behind there: how far from the highway its middle is, how wide it is and how long its dashes are, as
// Queensland paints them. And how long the dashes of the highway's own edge line are across the opening.
const int GIVES_WAY = 1;
const int STOPS = 2;
const float WAIT_LINE = 0.2;
const float WAIT_WIDE = 0.3;
const float WAIT_DASH = 0.6;
const float EDGE_DASH = 0.85;

varying vec2 spot;
// How high it is, for the light at night.
varying float level;
// How many dots to a cell, so each is one small pixel high and two across, however close the camera is.
varying flat float dots;

// A path in the front row carries on down to the roadside.
bool is_path(ivec2 cell) {
	ivec2 size = textureSize(paths, 0);
	cell.y = max(cell.y, cell.y >= -2 ? 0 : cell.y);
	if (cell.x < 0 || cell.y < 0 || cell.x >= size.x || cell.y >= size.y) {
		return false;
	}
	return texelFetch(paths, cell, 0).r > 0.5;
}

// What the road here is, as CarParkLook has it, or nothing. The row nearest the highway reaches right to it.
ivec4 road_in(ivec2 cell) {
	cell.y = max(cell.y - ROADS_FROM, 0);
	ivec2 size = textureSize(roads, 0);
	if (!has_roads || cell.x < 0 || cell.x >= size.x || cell.y >= size.y) {
		return ivec4(0);
	}
	return ivec4(round(texelFetch(roads, cell, 0) * 255.0));
}

// Whether it's in one of the rounded corners where an asphalt road opens out onto the highway.
bool in_flare(vec2 at, float ragged) {
	float up = at.y - road_to;
	if (!has_roads || up >= FLARE) {
		return false;
	}
	int column = int(floor(at.x));
	for (int i = 1; i <= int(ceil(FLARE)); i++) {
		for (int side = -1; side <= 1; side += 2) {
			if (road_in(ivec2(column + i * side, ROADS_FROM)).r == ASPHALT) {
				float off = side > 0 ? float(column + i) - at.x : at.x - float(column - i + 1);
				return off < FLARE && distance(vec2(off, up), vec2(FLARE)) > FLARE + ragged;
			}
		}
	}
	return false;
}

// How bright the line painted here is, or 0. When the dots are bigger than a line is wide, it looks either side too, so none of
// a line goes missing.
float mark_at(vec2 at) {
	float aside = clamp((1.0 / dots - 0.14) * 0.5, 0.0, 0.07);
	ivec2 size = textureSize(road_marks, 0);
	float most = 0.0;
	for (int i = 0; i < 4; i++) {
		ivec2 mark = ivec2(floor((at + vec2(i % 2 == 0 ? -aside : aside, i < 2 ? -aside : aside) - marks_from) * MARK_DOTS));
		if (all(greaterThanEqual(mark, ivec2(0))) && all(lessThan(mark, size))) {
			most = max(most, texelFetch(road_marks, mark, 0).r);
		}
	}
	return most;
}

// The opening a spot's in front of, where asphalt meets the highway: how far along it from its left side, how wide it is, and
// GIVES_WAY or STOPS. Nothing where there's none.
vec3 opening_at(float x) {
	int column = int(floor(x));
	if (!has_roads || column < 0 || column >= textureSize(openings, 0).x) {
		return vec3(0.0);
	}
	vec4 opening = round(texelFetch(openings, ivec2(column, 0), 0) * 255.0);
	return vec3(opening.g + fract(x), opening.b, opening.r);
}

// The line cars wait behind at the highway, across the side they leave by: the left as they drive out. Broken where they give
// way and solid where they stop. A dash and a gap are 0.6 long, near enough, so it starts and ends on a dash.
bool on_wait_line(vec2 at) {
	if (abs(at.y - (road_to + WAIT_LINE)) > WAIT_WIDE * 0.5) {
		return false;
	}
	vec3 opening = opening_at(at.x);
	float side = opening.y * 0.5 - 0.2;
	if (opening.z < 0.5 || opening.x > side) {
		return false;
	}
	float pieces = floor(side / WAIT_DASH * 0.5) * 2.0 + 1.0;
	return int(opening.z) == STOPS || mod(floor(opening.x / side * pieces), 2.0) < 0.5;
}

// Tar, with the highway's lines. Its near edge line breaks into dashes where asphalt opens onto it.
vec3 tar(vec2 at, float speck) {
	vec3 color = TAR[int(speck * 2.99)];
	float from_middle = abs(at.y - road_middle);
	if (abs(from_middle - road_lines) < 0.08) {
		vec3 opening = at.y > road_middle ? opening_at(at.x) : vec3(0.0);
		float pieces = floor(opening.y / EDGE_DASH * 0.5) * 2.0 + 1.0;
		if (opening.z < 0.5 || mod(floor(opening.x / opening.y * pieces), 2.0) > 0.5) {
			color = LINES;
		}
	} else if (from_middle < 0.08 && mod(at.x, 3.0) < 1.6 || on_wait_line(at)) {
		color = LINES;
	}
	return color;
}

// A road, with its lines.
vec3 road_color(ivec4 road, vec2 at, float speck, float patch) {
	float mark = has_roads ? mark_at(at) : 0.0;
	if (road.r == ASPHALT) {
		vec3 color = TAR[int(speck * 2.99)];
		if (mark > 0.75 || on_wait_line(at)) {
			return LINES;
		}
		if (road.g == GREYED) {
			// Dust has blown over it.
			color = mix(color, IDLE * 1.25, speck > 0.45 ? 0.75 : 0.3);
		}
		return mark > 0.25 ? IDLE_LINES : color;
	}
	vec3 color = GRAVEL[int(speck * 2.99)];
	float other = texture(grain, at * dots / GRAIN + vec2(0.37, 0.61)).r;
	if (road.g == GREYED) {
		color = mix(color * PACKED, IDLE, 0.42);
	} else {
		vec3 packed = PACKED;
		if (road.g == ALONG || road.g == AWAY) {
			float across = (road.g == ALONG ? at.y - max(floor(at.y), float(ROADS_FROM)) : fract(at.x)) - (float(road.b) - MIDDLE) * 0.5;
			float from_wheels = abs(abs(abs(across) - float(road.a) * 0.25) - WHEELS_APART);
			packed = from_wheels < WHEEL_WIDE + (other - 0.5) * 0.16 ? WHEELS : PACKED;
		} else if (road.g == BOTH) {
			packed = other + patch * 0.4 > 0.75 ? WHEELS : PACKED;
		}
		// Some of it's as loose as the roadside, so one runs into the other.
		color *= packed == PACKED && other > LOOSE ? vec3(1.0) : packed;
	}
	// Paint doesn't last on gravel: it's worn thin all over, and gone in patches.
	if (mark > 0.75 && other * 0.75 + patch * 0.35 > 0.36) {
		color = mix(color, LINES, speck > 0.3 ? 0.88 : 0.55);
	} else if (mark > 0.25 && mark <= 0.75) {
		color = mix(color, IDLE, speck > 0.2 ? 0.95 : 0.5);
	}
	return color;
}

// How far it is to the nearest road, in tiles, and what it's made of. Like from_dug, and only for spots off the road.
float from_road(vec2 at, out int kind) {
	kind = 0;
	float nearest = 1.0;
	if (!has_roads) {
		return nearest;
	}
	ivec2 cell = ivec2(floor(at));
	vec2 off = fract(at) - 0.5;
	ivec2 side = ivec2(off.x < 0.0 ? -1 : 1, off.y < 0.0 ? -1 : 1);
	vec2 edge = 0.5 - abs(off);
	for (int i = 1; i < 4; i++) {
		ivec2 step_to = ivec2(i % 2, i / 2);
		int made = road_in(cell + step_to * side).r;
		float far = length(edge * vec2(step_to));
		if (made > 0 && far < nearest) {
			nearest = far;
			kind = made;
		}
	}
	return nearest;
}

// Cells join along their sides. Where two only meet at a corner, or a path turns, the corner between them is filled in.
bool on_path(vec2 at, float speck) {
	ivec2 cell = ivec2(floor(at));
	vec2 off = fract(at) - 0.5;
	ivec2 side = ivec2(off.x < 0.0 ? -1 : 1, off.y < 0.0 ? -1 : 1);
	vec2 edge = 0.5 - abs(off);
	bool across = is_path(cell + ivec2(side.x, 0));
	bool along = is_path(cell + ivec2(0, side.y));
	float filled = FILLS + (speck - 0.5) * 0.2;
	if (!is_path(cell)) {
		return across && along && edge.x + edge.y < filled;
	}
	float nibble = speck * NIBBLE;
	if (!across && !along && !is_path(cell + side) && edge.x + edge.y < ROUNDS) {
		return false;
	}
	// Where the corner beside it is filled in there's nothing to nibble, or grass would show along the join.
	bool turns = is_path(cell + side);
	return (across || edge.x > nibble || turns && edge.y < filled) && (along || edge.y > nibble || turns && edge.x < filled);
}

bool is_dug(ivec2 cell) {
	ivec2 size = textureSize(dug, 0);
	if (cell.x < 0 || cell.y < 0 || cell.x >= size.x || cell.y >= size.y) {
		return false;
	}
	return texelFetch(dug, cell, 0).r > 0.5;
}

// How worn the dug soil in a cell is, from 0 to 2.
float worn_in(ivec2 cell) {
	return round(texelFetch(dug, cell, 0).b * 3.0);
}

// How worn dug soil is at this spot, from 0 to 3. It runs from the middle of one cell to the middle of the next, so there's never
// a line between them. Grass comes in from the sides of worn soil, but never into fresh.
float worn_at(vec2 at) {
	vec2 from = at - 0.5;
	ivec2 low = ivec2(floor(from));
	vec2 part = fract(from);
	float own = worn_in(ivec2(floor(at)));
	float outside = own > 0.0 ? own + 1.0 : 0.0;
	float worn[4];
	for (int i = 0; i < 4; i++) {
		ivec2 cell = low + ivec2(i % 2, i / 2);
		worn[i] = is_dug(cell) ? worn_in(cell) : outside;
	}
	return mix(mix(worn[0], worn[1], part.x), mix(worn[2], worn[3], part.x), part.y);
}

vec3 grass(float speck, float patch, float wet) {
	if (wet > 0.73 + speck * 0.12) {
		return mix(DRY, SOIL, step(0.86, wet + speck * 0.1));
	}
	return GRASS[clamp(int((speck * 0.45 + patch * 0.75 - 0.1) * 4.0), 0, 3)];
}

// How far it is to the nearest dug soil, in cells: 0 inside, and more than SPILL with none near. The rim reaches less than
// half a cell, so only this cell and the three on the side of it that this spot is nearest can matter. worn is how worn that soil is.
float from_dug(vec2 at, out float worn) {
	ivec2 cell = ivec2(floor(at));
	vec2 off = fract(at) - 0.5;
	ivec2 side = ivec2(off.x < 0.0 ? -1 : 1, off.y < 0.0 ? -1 : 1);
	vec2 edge = 0.5 - abs(off);
	worn = 0.0;
	if (is_dug(cell)) {
		return 0.0;
	}
	float nearest = 1.0;
	if (is_dug(cell + ivec2(side.x, 0))) {
		nearest = edge.x;
		worn = worn_in(cell + ivec2(side.x, 0));
	}
	if (is_dug(cell + ivec2(0, side.y)) && edge.y < nearest) {
		nearest = edge.y;
		worn = worn_in(cell + ivec2(0, side.y));
	}
	if (is_dug(cell + side) && length(edge) < nearest) {
		nearest = length(edge);
		worn = worn_in(cell + side);
	}
	return nearest;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	level = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	dots = max(round(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 * sqrt(0.5)), 4.0);
}

void fragment() {
	// Off the lines between dots, or they would flicker as the camera moves.
	vec2 dot_at = floor(spot * dots + 0.125) + 0.5;
	vec2 at = dot_at / dots;
	float speck = texture(grain, dot_at / GRAIN).r;
	float patch = texture(patches, at / TILE / 1.7).r;
	float wet = texture(patches, at / TILE / 0.6 + vec2(0.31, 0.77)).r;
	float edge = (speck - 0.5) * 0.5;
	vec3 color;
	float rim_worn;
	float near = from_dug(at, rim_worn);
	ivec4 road = at.y > road_to - 1.0 ? road_in(ivec2(floor(at))) : ivec4(0);
	int beside;
	float off_road = road.r > 0 ? 0.0 : from_road(at, beside);
	if (near <= 0.0) {
		// Dug soil wins over the gravel and paths that would reach into it. The rows lie along x, a quarter of a cell in from
		// each side, so the furrows are on the cell's edges and down its middle.
		float furrow = abs(fract(at.y * 2.0) - 0.5) * 2.0;
		// The furrows fill in and dry out as it wears.
		float worn = worn_at(at);
		color = speck > 0.62 ? CRUMBS : furrow > 0.8 + worn * 0.1 - (speck - 0.5) * 0.3 ? DAMP : DUG;
		color = mix(color, SOIL, worn * WORN_PALER);
		float looks = texelFetch(dug, ivec2(floor(at)), 0).g;
		if (looks > 0.75) {
			color *= 1.0 - WET_DARKER;
			color = mix(vec3(dot(color, vec3(0.299, 0.587, 0.114))), color, 1.12);
		} else if (looks > 0.25) {
			color = mix(mix(color, DUST, DRY_PALER * 2.0), vec3(1.0), DRY_PALER * 0.5);
		}
		float grown = mix(GROWN[int(worn)], GROWN[min(int(worn) + 1, 3)], fract(worn));
		if (worn > 0.0 && texture(grain, dot_at / GRAIN + vec2(0.37, 0.61)).r < grown) {
			color = grass(speck, patch, wet);
		}
	} else if (at.y > road_from + edge * 0.5 && at.y < road_to + edge * 0.5) {
		color = tar(at, speck);
	} else if (road.r > 0) {
		color = road_color(road, at, speck, patch);
	} else if (at.y > road_to - 1.0 && in_flare(at, edge * 0.3)) {
		color = TAR[int(speck * 2.99)];
	} else if (at.y > road_from - 0.6 + edge && at.y < GRAVEL_TO + edge * 1.6 + (patch - 0.5) * 1.4 || on_path(at, speck) && at.y > road_to) {
		color = GRAVEL[int(speck * 2.99)];
	} else {
		color = grass(speck, patch, wet);
		// Dug soil, and a ragged rim of loose earth around it: dark near, then paler, then specks in the grass. It goes as
		// the soil wears.
		float rim = SPILL * (1.0 - rim_worn * 0.45) * clamp(0.25 + speck * 0.9 + (patch - 0.5) * 0.8, 0.0, 1.0);
		if (near < rim * 0.55) {
			color = speck > 0.66 ? CRUMBS : DUG;
		} else if (near < rim) {
			color = mix(SOIL, DUG, step(0.5, speck));
		} else if (near < rim * 1.5 && speck > 0.68) {
			color = SOIL;
		}
		// The same beside a road, of loose gravel.
		float spill = (beside == ASPHALT ? ASPHALT_SPILL : GRAVEL_SPILL) * clamp(0.1 + speck * 0.9 + (patch - 0.5) * 0.8, 0.0, 1.0);
		if (beside > 0 && off_road < spill) {
			color = GRAVEL[int(speck * 2.99)];
		} else if (beside > 0 && off_road < spill * 1.7 && speck > 0.66) {
			color = SOIL;
		}
	}
	ALBEDO = pow(color * (1.0 - SOAKED_DARKER * soaked), vec3(2.2));
	ROUGHNESS = 1.0;
	vec3 here = vec3(at.x, level, at.y);
	EMISSION = ALBEDO * night_light(here, vec3(0.0), FRAGCOORD.xy + ground_scroll);
}
