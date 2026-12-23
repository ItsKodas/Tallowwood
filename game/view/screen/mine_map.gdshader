shader_type canvas_item;

// The mine from straight above, for BigMap: a dot a pixel, in the game's few colors. Only what's been opened up is ever sent here, and
// everywhere else is one and the same rock, so nothing about it can be read off the map. See MineMap.
#include "res://view/finish.gdshaderinc"

// One dot a tile, starting from the tile it starts at: whether it's opened up in red, and how much lantern light is on it.
uniform sampler2D opened : filter_nearest, repeat_disable;
uniform sampler2D glow : filter_linear, repeat_disable;
uniform vec2 starts;
uniform sampler2D grain : filter_nearest, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_enable;
// How big the picture is, which dot of the ground it starts from, and how many dots a tile is.
uniform vec2 size = vec2(430.0, 240.0);
uniform vec2 first;
uniform float tile = 5.0;
// Where the hill ends, and the yard and the track in front of it: their corners.
uniform float mouth = 50.0;
uniform vec4 yard = vec4(34.0, 50.0, 50.0, 59.0);
uniform vec2 track = vec2(59.0, 63.0);
uniform float lane = 60.05;

const float GRAIN = 224.0;
// How far the rock round a tunnel shows, in tiles.
const int FADES = 4;
const float DAYLIGHT = 3.0;
const vec3 INK = vec3(0.078, 0.066, 0.110);
// Purple, as shadows are everywhere in the game, and the floor's warm: in the dark, and from a lantern's edge in to under it. Each goes to
// the next without a green or a grey between them.
const vec3 ROCK[3] = vec3[3](vec3(0.18, 0.157, 0.28), vec3(0.21, 0.185, 0.325), vec3(0.25, 0.216, 0.37));
const vec3 DEEP = vec3(0.14, 0.085, 0.21);
const vec3 ROCK_LIT = vec3(0.37, 0.24, 0.24);
const vec3 LIP = vec3(0.37, 0.29, 0.27);
const vec3 FLOOR_DARK = vec3(0.46, 0.34, 0.30);
const vec3 FLOOR_DIM = vec3(0.63, 0.32, 0.21);
const vec3 FLOOR_LIT = vec3(0.835, 0.55, 0.353);
const vec3 FLOOR_BRIGHT = vec3(0.93, 0.76, 0.56);
const vec3 GRASS[4] = vec3[4](vec3(0.33, 0.48, 0.27), vec3(0.43, 0.57, 0.30), vec3(0.49, 0.62, 0.31), vec3(0.60, 0.68, 0.36));
const vec3 DRY = vec3(0.70, 0.66, 0.42);
const vec3 LEAVES[3] = vec3[3](vec3(0.20, 0.30, 0.25), vec3(0.33, 0.48, 0.27), vec3(0.49, 0.62, 0.31));
const vec3 DIRT[3] = vec3[3](vec3(0.70, 0.45, 0.31), vec3(0.76, 0.50, 0.34), vec3(0.83, 0.58, 0.40));
const vec3 GRAVEL[3] = vec3[3](vec3(0.80, 0.62, 0.45), vec3(0.88, 0.70, 0.50), vec3(0.94, 0.82, 0.64));

float speck_at(vec2 dot_at) {
	return texture(grain, (dot_at + 0.5) / GRAIN).r;
}

// How far off a tile's floor is, in tiles, with nothing past FADES.
float to_floor(vec2 at) {
	vec2 here = floor(at);
	float least = max(mouth - at.y, 0.0);
	ivec2 whole = textureSize(opened, 0);
	for (int y = -FADES; y <= FADES; y++) {
		for (int x = -FADES; x <= FADES; x++) {
			vec2 cell = here + vec2(float(x), float(y));
			ivec2 on = ivec2(cell - starts);
			if (any(lessThan(on, ivec2(0))) || any(greaterThanEqual(on, whole)) || texelFetch(opened, on, 0).r < 0.5) {
				continue;
			}
			vec2 off = max(max(cell - at, at - cell - vec2(1.0)), vec2(0.0));
			least = min(least, length(off));
		}
	}
	return least;
}

// Bushes and trees past the yard, one to a square of ground at most. x is how much of one there is at a spot, and y how light it is there.
vec2 bush(vec2 at) {
	vec2 best = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 square = floor(at / 2.2) + vec2(float(x), float(y));
			vec3 luck = fract(sin(vec3(dot(square, vec2(12.99, 78.23)), dot(square, vec2(39.35, 11.14)), dot(square, vec2(73.16, 52.24)))) * 43758.55);
			vec2 middle = (square + 0.2 + luck.xy * 0.6) * 2.2;
			vec2 out_of_yard = max(yard.xy - middle, middle - yard.zw);
			if (luck.z > 0.42 || max(out_of_yard.x, out_of_yard.y) < 2.0 || middle.y < mouth + 1.5 || middle.y > track.x - 1.6 && middle.y < track.y + 1.6) {
				continue;
			}
			float wide = 0.6 + luck.z * 2.0;
			vec2 off = (at - middle) / wide;
			if (length(off) < 1.0) {
				best = vec2(1.0, clamp(0.55 - dot(off, vec2(0.45, 0.5)), 0.0, 1.0));
			} else if (best.x == 0.0 && length((at - middle - vec2(0.35)) / wide) < 1.0) {
				best = vec2(0.5, 0.0);
			}
		}
	}
	return best;
}

vec3 outside(vec2 at, float speck, float patch) {
	float in_track = min(at.y - track.x, track.y - at.y);
	if (in_track > speck * 0.3 - 0.1) {
		float rut = min(abs(abs(at.y - lane) - 0.42), abs(abs(at.y - lane - 1.9) - 0.42));
		return (rut < 0.17 && tile >= 5.0 ? DIRT : GRAVEL)[int(speck * 2.99)];
	}
	vec2 in_yard = min(at - yard.xy, yard.zw - at);
	if (min(in_yard.x, in_yard.y) > (patch - 0.5) * 1.6 + speck * 0.3 - 0.15 || at.y < yard.w && at.y > yard.w - 1.0 && in_yard.x > 0.0) {
		return patch > 0.56 + speck * 0.2 ? GRAVEL[int(speck * 2.99)] : DIRT[int(speck * 2.99)];
	}
	vec2 leaves = bush(at);
	vec3 grass = patch > 0.74 + speck * 0.12 ? DRY : GRASS[clamp(int((speck * 0.45 + patch * 0.75 - 0.1) * 4.0), 0, 3)];
	if (leaves.x == 1.0) {
		return LEAVES[int(clamp(leaves.y + speck * 0.3 - 0.15, 0.0, 0.99) * 3.0)];
	}
	return leaves.x > 0.0 ? grass * 0.6 : grass;
}

void fragment() {
	vec2 dot_at = floor(UV * size) + first;
	vec2 at = (dot_at + 0.5) / tile;
	float speck = speck_at(dot_at);
	float patch = texture(patches, at / 54.0).r;
	// Rock's never cut straight. Lumps of it, about a third of a tile across, move its edge in or out.
	vec2 lump = floor(at * 3.0);
	vec2 rough = (vec2(speck_at(lump), speck_at(lump + vec2(91.0, 37.0))) - 0.5) * 0.42 * step(4.0, tile);
	float light = texture(glow, (at - starts) / vec2(textureSize(glow, 0))).a;
	vec3 color;
	if (at.y + rough.y >= mouth) {
		color = outside(at, speck, patch);
		// The hill's shade along its foot.
		color *= at.y < mouth + max(0.4, 1.0 / tile) ? 0.72 : 1.0;
	} else {
		float far = to_floor(at + rough);
		if (far <= 0.0) {
			// Daylight gets a little way in.
			light = max(light, clamp(1.0 - (mouth - at.y) / DAYLIGHT, 0.0, 1.0)) + (speck - 0.5) * 0.16;
			color = mix(FLOOR_DARK, FLOOR_DIM, smoothstep(0.05, 0.3, light));
			color = mix(color, FLOOR_LIT, smoothstep(0.3, 0.55, light));
			color = mix(color, FLOOR_BRIGHT, smoothstep(0.6, 1.0, light));
			color *= mix(0.86, 1.12, speck);
			// In the shade of the rock behind it.
			color *= to_floor(at + rough - vec2(0.0, max(0.22, 1.0 / tile))) > 0.0 ? 0.68 : 1.0;
		} else {
			float lumps = speck_at(floor(at * 2.0 + rough) + vec2(17.0, 53.0));
			color = ROCK[int(mix(lumps, speck, 0.35) * 2.99)];
			color = mix(color, ROCK_LIT, light * 0.7);
			color = far < max(0.2, 1.0 / tile) ? LIP * (1.0 + light * 0.5) : color;
			color = mix(color, DEEP, smoothstep(0.3, float(FADES) * 0.6, far));
			color = mix(color, INK, smoothstep(float(FADES) * 0.5, float(FADES) - 0.3, far));
		}
	}
	COLOR = vec4(finished(color, dot_at), 1.0);
}
