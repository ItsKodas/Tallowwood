shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The mine's ground, its rock and the hill over it, painted in dots as the stop's ground is (see ground.gdshader). All of it is in the
// mine's own cells, as Mine has them. The rock is one shape however the camera's turned: each cell of it is cut down to a height read
// from cuts, one for the hill as it's seen from the yard and one for the walls as they're seen from inside. The hill opens as I go
// in, by how dark it is.
#include "res://view/night.gdshaderinc"

const int GROUND = 0;
const int ROCK = 1;
const int LID = 2;
// Which of the three this is: the floor, the rock, or the hill over the tunnels, which goes as I step in.
uniform int part = 0;
uniform sampler2D grain : filter_nearest, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_enable;
// One dot a cell: how high the hill or the rock is, from the yard in red and from inside in green. See MineLook.
uniform sampler2D cuts : filter_nearest, repeat_disable;
// One dot a cell: how cracked it is in red, how hard it's jolting from a swing in green, and blue where it's the one I mean to dig. See
// HillLook. What it's made of is mine_rock's (see underground.gdshaderinc). They all start from the cell mine_from.
uniform sampler2D tiles : filter_nearest, repeat_disable;
// One dot a cell: which ore there are flecks of in it, from 1, or 0. See Mine.flecks. They twinkle in my own light, which is where I am and
// which way it points, or no way when it's off.
uniform sampler2D flecks : filter_nearest, repeat_disable;
uniform vec4 my_light = vec4(0.0);
// One dot a cell: which layer of the hill it's in, out of 255. See Layers.
uniform sampler2D layers : filter_nearest, repeat_disable;
// Where this hill's colours start from, each from 0 to 1.
uniform vec2 drifts = vec2(0.0);
// The mouth: from here in, no daylight.
uniform float mouth = 50.0;
// The track along the front of the yard: where it starts, and the middle of where cabs drive.
uniform vec2 track = vec2(59.0, 60.05);
// How soaked it is after rain, from 0 to 1.
uniform float soaked = 0.0;

const float GRAIN = 224.0;
const float TILE = 32.0;
const vec3 GRASS[4] = vec3[4](vec3(0.33, 0.48, 0.27), vec3(0.43, 0.57, 0.30), vec3(0.49, 0.62, 0.31), vec3(0.60, 0.68, 0.36));
const vec3 DRY = vec3(0.70, 0.66, 0.42);
const vec3 SOIL = vec3(0.58, 0.52, 0.36);
// The yard: red dirt, and gravel where trucks have been.
const vec3 DIRT[3] = vec3[3](vec3(0.59, 0.46, 0.35), vec3(0.64, 0.51, 0.39), vec3(0.71, 0.58, 0.45));
const vec3 GRAVEL[3] = vec3[3](vec3(0.70, 0.60, 0.50), vec3(0.76, 0.67, 0.56), vec3(0.83, 0.75, 0.64));
// Where wheels go on the track: two ruts this far either side of the middle, and about this wide.
const float RUTS = 0.42;
const float RUT = 0.17;
// The tunnels' floor: trodden stone, with crumbs of it along the walls.
const vec3 STONE[3] = vec3[3](vec3(0.44, 0.41, 0.40), vec3(0.50, 0.46, 0.44), vec3(0.57, 0.53, 0.49));
const vec3 CRUMBS = vec3(0.66, 0.58, 0.52);
const float SOAKED_DARKER = 0.2;
// How far in daylight gets before the mine has closed over me, in tiles.
const float DAYLIGHT = 3.0;
// Past this high it's the top of whole rock, which is black from above.
const float WHOLE = 1.0;
// How much of the light on the floor beside it a wall cut low shows on its top.
const float STUB_LIT = 0.3;
// The same for the one I mean, and any that's been started on, so its cracks show.
const float WORKED_LIT = 0.85;
// Crumbly rock: sandy, and full of grit. And rock too hard to dig: dark and smooth, with pale veins.
const int CRUMBLY = 2;
const int HARD = 3;
const vec3 SAND[3] = vec3[3](vec3(0.72, 0.54, 0.36), vec3(0.62, 0.45, 0.31), vec3(0.83, 0.68, 0.48));
const vec3 IRON = vec3(0.45, 0.47, 0.56);
const vec3 VEIN = vec3(0.74, 0.75, 0.80);
const vec3 CRACK = vec3(0.10, 0.07, 0.09);
// The Rust: ironstone, red and brown, with black streaks that run along it in beds, its floor, and what its crumbly rock is over plain sand.
const int RUST = 1;
const vec3 RUSTY[3] = vec3[3](vec3(0.68, 0.36, 0.24), vec3(0.57, 0.29, 0.21), vec3(0.80, 0.47, 0.30));
const vec3 STREAK = vec3(0.16, 0.12, 0.14);
const vec3 RUST_FLOOR[3] = vec3[3](vec3(0.44, 0.29, 0.25), vec3(0.51, 0.33, 0.27), vec3(0.59, 0.39, 0.30));
const vec3 RUST_SAND = vec3(1.05, 0.74, 0.56);
// How far apart its beds are, in tiles, how far they wander, and how much of each is black.
const float BEDS = 0.72;
const float BEDS_WANDER = 0.55;
const float BLACK = 0.24;
// Coal: black, with bits that catch any light.
const int COAL = 200;
const vec3 COALS[3] = vec3[3](vec3(0.24, 0.27, 0.36), vec3(0.17, 0.19, 0.26), vec3(0.32, 0.36, 0.47));
const vec3 COAL_GLINT = vec3(0.55, 0.72, 0.95);
const float GLINTS = 0.14;
// How many cracks run out from where a tile's been hit, and how thick they are, in tiles.
const float CRACKS = 6.0;
const float CRACK_WIDE = 0.034;
// How high up a wall they run out from: over the head of whoever's in front of it.
const float CRACK_HIGH = 1.15;
// How far a tile jumps as it's hit, in tiles.
const float JOLT = 0.05;

// The rock's colour changes slowly the further I go: not at all as near the mouth as the first of these, and all it does past the second, in
// tiles. Then it's between these, each over hundreds of tiles.
const vec2 DRIFTS_FROM = vec2(70.0, 240.0);
const vec3 DRIFTS_RED = vec3(1.2, 0.92, 0.78);
const vec3 DRIFTS_GREEN = vec3(0.9, 1.04, 0.86);
const vec3 DRIFTS_BLUE = vec3(0.78, 0.92, 1.14);
// The flecks of each of Deposits' kinds, copper, a thunder egg, quartz and iron, and how much of the rock they are.
const vec3 FLECKS[4] = vec3[4](vec3(0.37, 0.72, 0.56), vec3(0.80, 0.84, 0.95), vec3(0.95), vec3(0.60, 0.62, 0.78));
const float FLECKED = 0.075;
// How wide my beam is to twinkle in, as the cosine of half of it, and how far.
const float TWINKLES_IN = 0.9;
const float TWINKLES_TO = 5.5;

varying vec3 spot;
varying vec3 facing;
varying flat vec2 wall;
varying flat float dots;
// This tile: what it's made of, how cracked it is, and whether it's the one I mean. Off the hill it's nothing.
varying flat vec3 made;
varying flat vec2 cell;
// Which flecks there are in it, and how its colour's changed.
varying flat float fleck;
varying flat float layer;
varying flat vec3 drift;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// UV2 is the cell, from the corner of whatever it's part of. There's nothing to look up for what's off the edge, which has how high it is
	// instead, nor for the banks once I'm a long way in: only the yard's way of seeing those is ever on screen.
	cell = UV2 + round(MODEL_MATRIX[3].xz);
	ivec2 at = ivec2(cell) - mine_from;
	bool has_dot = UV2.x >= 0.0 && is_in_window(at);
	if (part != GROUND) {
		vec2 cut = has_dot ? texelFetch(cuts, at, 0).rg : vec2(UV2.x < 0.0 ? -UV2.y : 0.3, 0.3);
		// Each row of stones is cut a hair lower than the one under it, so their tops never fight.
		VERTEX.y = min(VERTEX.y, (part == LID ? cut.r : mix(cut.r, cut.g, underground)) - COLOR.a * 0.05);
		spot.y = VERTEX.y;
	}
	made = vec3(0.0);
	if (part == ROCK && has_dot && cell.y < mouth) {
		vec3 how = texelFetch(tiles, at, 0).rgb;
		made = vec3(texelFetch(mine_rock, at, 0).r * 255.0, how.r, how.b);
		VERTEX.xz += vec2(JOLT, -JOLT * 0.7) * how.g;
	}
	fleck = part == ROCK && has_dot && cell.y < mouth ? texelFetch(flecks, at, 0).r * 255.0 : 0.0;
	layer = has_dot ? texelFetch(layers, at, 0).r * 255.0 : 0.0;
	drift = vec3(1.0);
	if (part != LID && spot.z < mouth) {
		vec2 far = floor(spot.xz + vec2(0.01));
		vec2 along = far / vec2(83.0, 101.0) + drifts * TAU;
		float red = sin(along.x + sin(along.y * 0.7) * 1.3) * 0.5 + 0.5;
		float blue = sin(along.y * 1.1 + sin(along.x * 0.6 + 2.0) * 1.2) * 0.5 + 0.5;
		vec3 to = mix(mix(DRIFTS_GREEN, DRIFTS_BLUE, blue), DRIFTS_RED, red);
		drift = mix(vec3(1.0), to, smoothstep(DRIFTS_FROM.x, DRIFTS_FROM.y, distance(far, vec2(44.0, mouth))));
	}
	facing = NORMAL;
	// The way the wall faces, however its stones do, or nothing for the top of the rock.
	wall = UV;
	dots = max(round(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 * sqrt(0.5)), 4.0);
}

vec3 grass(float speck, float patch, float wet) {
	if (wet > 0.73 + speck * 0.12) {
		return mix(DRY, SOIL, step(0.86, wet + speck * 0.1));
	}
	return GRASS[clamp(int((speck * 0.45 + patch * 0.75 - 0.1) * 4.0), 0, 3)];
}

// What a tile's made of, over the colour its stones are.
vec3 rock_of(vec3 color, float speck, vec2 at, float patch) {
	// The hill's face in the yard is only stone.
	int kind = spot.z >= mouth - 0.3 ? 0 : int(round(made.r));
	if (kind == COAL) {
		return COALS[int(speck * 2.99)];
	}
	bool is_rust = int(round(layer)) == RUST;
	if (is_rust && kind != HARD) {
		// Each stone keeps how light it was, and only its colour changes.
		color = mix(RUSTY[int(speck * 2.99)], RUSTY[1], 0.35) * mix(0.75, 1.3, clamp(dot(color, vec3(0.333)) * 1.9 - 0.45, 0.0, 1.0));
		float bed = fract((at.y + sin(at.x * 1.7) * 0.06 + patch * BEDS_WANDER) / BEDS);
		if (bed < BLACK * (0.45 + patch * 1.1) + (speck - 0.5) * 0.08) {
			color = STREAK * mix(0.8, 1.2, speck);
		}
	}
	if (kind == CRUMBLY) {
		return mix(color, SAND[int(speck * 2.99)] * (is_rust ? RUST_SAND : vec3(1.0)), 0.72) * mix(0.8, 1.12, step(0.3, speck));
	}
	return kind == HARD ? mix(mix(color, IRON, 0.8), VEIN, step(0.95, speck)) : color;
}

// Flecks of ore in the rock, in bits two dots across, or the bright bits in coal, and how much they shine by themselves in my light.
vec3 flecked(vec3 color, vec2 dot_at, inout float shines) {
	bool is_coal = part == ROCK && spot.z < mouth && int(round(made.r)) == COAL;
	if (fleck < 0.5 && !is_coal) {
		return color;
	}
	vec2 bit = floor(dot_at / 2.0);
	float lot = texture(grain, (bit + vec2(71.5, 33.5)) / GRAIN).r;
	float other = fract(sin(dot(bit, vec2(12.9898, 78.233))) * 43758.5453);
	float many = is_coal ? GLINTS : FLECKED;
	if (other > many || lot < 0.35) {
		return color;
	}
	vec2 to = spot.xz - my_light.xy;
	float far = length(to);
	bool is_mine = dot(my_light.zw, my_light.zw) > 0.5 && far < TWINKLES_TO && dot(to / max(far, 0.01), my_light.zw) > TWINKLES_IN;
	// Each in its own time, for a moment.
	float beat = fract(land_clock * 0.45 + other / many * 7.0);
	shines = is_mine && beat < (is_coal ? 0.3 : 0.13) ? 1.0 : 0.0;
	return mix((is_coal ? COAL_GLINT : FLECKS[int(fleck + 0.5) - 1]) * mix(0.8, 1.1, lot), vec3(1.0, 0.97, 0.88), shines);
}

// Cracks run out from the middle of each face of a tile, further the more it's been hit, each its own way and length.
float crack_at(vec2 from_middle, float seed) {
	if (made.g <= 0.0) {
		return 0.0;
	}
	float far = length(from_middle);
	float round_it = atan(from_middle.y, from_middle.x) / TAU + 0.5;
	// They wander as they go.
	round_it = fract(round_it + sin(far * 11.0 + seed * 9.0) * 0.035 + seed);
	float which = floor(round_it * CRACKS);
	float lot = fract(sin(which * 12.9898 + seed * 78.233) * 43758.5453);
	float off = (fract(round_it * CRACKS) - 0.3 - lot * 0.4) / CRACKS * TAU * far;
	float runs = made.g * mix(0.45, 1.0, lot) * 1.1;
	return step(abs(off), CRACK_WIDE * (0.6 + made.g)) * step(far, runs);
}

void fragment() {
	// The hill goes dot by dot.
	if (part == LID && checker(floor(FRAGCOORD.xy)) + 0.5 < underground) {
		discard;
	}
	vec3 way = normalize(facing);
	bool is_top = way.y > 0.7;
	// Painted on whichever way it faces, so dots are square on a wall too.
	vec2 flat_at = is_top ? spot.xz : vec2(abs(way.x) > abs(way.z) ? spot.z : spot.x, spot.y * 1.2 + 7.0);
	vec2 dot_at = floor(flat_at * dots + 0.125) + 0.5;
	vec2 at = dot_at / dots;
	float speck = texture(grain, dot_at / GRAIN).r;
	float patch = texture(patches, at / TILE / 1.7).r;
	float wet = texture(patches, at / TILE / 0.6 + vec2(0.31, 0.77)).r;
	// Where on its tile's face this is, from the middle of it, for the cracks.
	vec2 on_tile = is_top ? at - cell - vec2(0.5) : vec2(at.x - (abs(way.x) > abs(way.z) ? cell.y : cell.x) - 0.5, spot.y - CRACK_HIGH);
	float crack = part == ROCK ? crack_at(on_tile, fract(cell.x * 0.37 + cell.y * 0.71)) : 0.0;
	// The hill's own face, out in the yard. Once I'm inside, only the mouth's lamp shows any of it, or it'd be a band along the front of the
	// hill with Brighter underground on.
	bool is_outside = part == ROCK && wall.y > 0.5 && cell.y == mouth - 1.0 && checker(floor(FRAGCOORD.xy)) + 0.5 < underground;
	vec3 color;
	vec3 light;
	float shines = 0.0;
	// How much of the sun and sky gets to it: none, inside, while the hill's over it.
	float open = 1.0;
	vec2 pixel = FRAGCOORD.xy + ground_scroll;
	if (part == GROUND) {
		if (spot.z >= mouth) {
			// The track's nearly all gravel, but for its ruts and a ragged edge.
			float in_track = min(at.y - track.x, track.x + 4.0 - at.y);
			float rut = min(abs(abs(at.y - track.y) - RUTS), abs(abs(at.y - track.y - 1.9) - RUTS));
			bool is_track = in_track > 0.1 + speck * 0.35 && rut > RUT * (0.6 + speck * 0.6);
			color = wet > (is_track ? 0.2 : 0.6) + speck * 0.2 ? GRAVEL[int(speck * 2.99)] : DIRT[int(speck * 2.99)];
		} else {
			ivec2 on = ivec2(floor(spot.xz)) - mine_from;
			bool is_rust = is_in_window(on) && int(round(texelFetch(layers, on, 0).r * 255.0)) == RUST;
			color = (speck > 0.93 ? CRUMBS : is_rust ? RUST_FLOOR[int(speck * 2.99)] : STONE[int(speck * 2.99)]) * mix(vec3(1.0), drift, is_rust ? 0.25 : 0.6);
			open = clamp(1.0 - (mouth - spot.z) / DAYLIGHT, 0.0, 1.0);
			// In stepped dots, like everything else that fades.
			open = clamp(floor(open * 4.0 + checker(floor(pixel)) + 0.5) / 4.0, 0.0, 1.0);
		}
		light = night_light(vec3(at.x, spot.y, at.y), vec3(0.0), pixel);
	} else if (dot(wall, wall) > 0.1) {
		// A stone in a wall. Its own colour comes with it.
		color = mix(flecked(rock_of(COLOR.rgb * drift * mix(0.82, 1.16, speck), speck, at, patch), dot_at, shines), CRACK, crack);
		open = spot.z >= mouth - 0.3 ? 1.0 : 0.0;
		vec3 faces_out = underground > 0.0 ? way : vec3(0.0);
		if (is_top && underground > 0.0 && spot.y > WHOLE) {
			light = vec3(0.0);
			open = 0.0;
		} else {
			light = underground > 0.0 ? lamps_underground(spot, faces_out, wall, pixel, false) : night_light(spot, faces_out, pixel);
		}
	} else {
		// The top of the rock, or its side where the next is cut lower: the hill's grass from the yard, and black from inside, but
		// for a rim on the top of a wall cut low, which shows where the floor stops.
		vec3 above = is_top ? grass(speck, patch, wet) : DIRT[int(speck * 2.99)] * 0.8;
		bool is_inside = checker(floor(FRAGCOORD.xy)) + 0.5 < underground;
		color = is_inside ? mix(flecked(rock_of(COLOR.rgb * drift * mix(0.82, 1.16, speck), speck, at, patch), dot_at, shines), CRACK, crack) : above;
		light = vec3(0.0);
		if (is_top && spot.y < WHOLE && underground > 0.0) {
			light = lamps_underground(spot, vec3(0.0), vec2(0.0), pixel, true) * (made.g + made.b > 0.0 ? WORKED_LIT : STUB_LIT);
		} else if (underground <= 0.0) {
			light = night_light(spot, vec3(0.0), pixel);
		}
		open = is_inside ? 0.0 : 1.0;
	}
	color = pow(color * (1.0 - SOAKED_DARKER * soaked * (spot.z >= mouth || part == LID ? 1.0 : 0.0)), vec3(2.2));
	// Once it's dark, all that's left of the light from round about is Brighter underground's, which is even.
	bool is_even = part == GROUND || dot(wall, wall) > 0.1 && !(is_top && spot.y > WHOLE);
	ALBEDO = is_outside ? vec3(0.0) : color * (is_even ? mix(open, 1.0, underground) : open);
	ROUGHNESS = 1.0;
	EMISSION = color * light * (1.0 + shines * 1.5);
}
