shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The ground, painted as it's drawn, a few dots to a cell: short grass, paths, the gravel where drivers pull over, and the
// highway. Its edges match Plot.
uniform sampler2D grain : filter_nearest, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_enable;
// One dot for each cell, lit where there's a path.
uniform sampler2D paths : filter_nearest, repeat_disable, hint_default_black;

const float DOTS = 7.0;
const float TILE = 32.0;
const float ROAD_FROM = -7.0;
const float ROAD_TO = -2.9;
const float ROAD_MIDDLE = -4.95;
const float GRAVEL_TO = -0.35;

const vec3 GRASS[4] = vec3[4](vec3(0.33, 0.48, 0.27), vec3(0.43, 0.57, 0.30), vec3(0.49, 0.62, 0.31), vec3(0.60, 0.68, 0.36));
const vec3 DRY = vec3(0.70, 0.66, 0.42);
const vec3 SOIL = vec3(0.58, 0.52, 0.36);
const vec3 GRAVEL[3] = vec3[3](vec3(0.70, 0.60, 0.50), vec3(0.76, 0.67, 0.56), vec3(0.83, 0.75, 0.64));
const vec3 TAR[3] = vec3[3](vec3(0.46, 0.44, 0.49), vec3(0.43, 0.41, 0.46), vec3(0.49, 0.47, 0.52));
const vec3 LINES = vec3(0.91, 0.86, 0.75);

// How much is nibbled off the sides of a path, and how far its corners are filled in or rounded off, in cells.
const float NIBBLE = 0.2;
const float FILLS = 0.56;
const float ROUNDS = 0.3;

varying vec2 spot;

// A path in the front row carries on down to the roadside.
bool is_path(ivec2 cell) {
	ivec2 size = textureSize(paths, 0);
	cell.y = max(cell.y, cell.y >= -2 ? 0 : cell.y);
	if (cell.x < 0 || cell.y < 0 || cell.x >= size.x || cell.y >= size.y) {
		return false;
	}
	return texelFetch(paths, cell, 0).r > 0.5;
}

// Cells join along their sides. Where two only meet at a corner, or a path turns, the corner between them is filled in.
bool on_path(vec2 at, float speck) {
	ivec2 cell = ivec2(floor(at));
	vec2 off = fract(at) - 0.5;
	ivec2 side = ivec2(off.x < 0.0 ? -1 : 1, off.y < 0.0 ? -1 : 1);
	vec2 edge = 0.5 - abs(off);
	bool across = is_path(cell + ivec2(side.x, 0));
	bool along = is_path(cell + ivec2(0, side.y));
	if (!is_path(cell)) {
		return across && along && edge.x + edge.y < FILLS + (speck - 0.5) * 0.2;
	}
	float nibble = speck * NIBBLE;
	if (!across && !along && !is_path(cell + side) && edge.x + edge.y < ROUNDS) {
		return false;
	}
	return (across || edge.x > nibble) && (along || edge.y > nibble);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 at = (floor(spot * DOTS) + 0.5) / DOTS;
	float speck = texture(grain, at / TILE).r;
	float patch = texture(patches, at / TILE / 1.7).r;
	float wet = texture(patches, at / TILE / 0.6 + vec2(0.31, 0.77)).r;
	float edge = (speck - 0.5) * 0.5;
	vec3 color;
	if (at.y > ROAD_FROM + edge * 0.5 && at.y < ROAD_TO + edge * 0.5) {
		color = TAR[int(speck * 2.99)];
		bool is_edge_line = abs(at.y - ROAD_FROM - 0.35) < 0.08 || abs(at.y - ROAD_TO + 0.35) < 0.08;
		bool is_middle = abs(at.y - ROAD_MIDDLE) < 0.08 && mod(at.x, 3.0) < 1.6;
		if (is_edge_line || is_middle) {
			color = LINES;
		}
	} else if (at.y > ROAD_FROM - 0.6 + edge && at.y < GRAVEL_TO + edge * 1.6 + (patch - 0.5) * 1.4 || on_path(at, speck) && at.y > ROAD_TO) {
		color = GRAVEL[int(speck * 2.99)];
	} else {
		color = GRASS[clamp(int((speck * 0.45 + patch * 0.75 - 0.1) * 4.0), 0, 3)];
		if (wet > 0.73 + speck * 0.12) {
			color = mix(DRY, SOIL, step(0.86, wet + speck * 0.1));
		}
	}
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 1.0;
}
