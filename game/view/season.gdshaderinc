// What the season does to anything that grows. SeasonLook sets all of these when the day turns, and as they are in project.godot is how the
// land looks with no seasons. Colours are as they're picked, before any pow().
#ifndef SEASON_INCLUDED
#define SEASON_INCLUDED
// The ground's four greens, darkest first.
global uniform mat4 season_grass;
// Patches that are drying out, and how many wildflowers there are.
global uniform vec4 season_dry;
// What the green of long grass goes to, and how far.
global uniform vec4 season_blades;
// How much of a wattle is yellow, from -1 to 1 with 0 for as it's made, and how purple jacarandas are.
global uniform vec2 season_blooms;

// Squares there's room for a flower in, along a tile, how much of them have one where they're thickest, and how wide one is, in tiles.
const float FLOWER_SPOTS = 3.0;
const float FLOWERED = 0.5;
const float FLOWER_WIDE = 0.1;
// None are orange or red, which is for ripe crops and the guide's marks.
const vec3 WILDFLOWERS[4] = vec3[4](vec3(1.0, 0.95, 0.84), vec3(0.98, 0.86, 0.42), vec3(0.96, 0.70, 0.80), vec3(0.70, 0.58, 0.82));

// Whether the grass is so pale that anything cream is lost on it: a bleached summer's or winter's.
bool is_straw() {
	return season_grass[2].r > 0.6;
}

// Three numbers from 0 to 1 for a square of ground.
vec3 season_luck(vec2 square) {
	return fract(sin(vec3(dot(square, vec2(12.99, 78.23)), dot(square, vec2(39.35, 11.14)), dot(square, vec2(73.16, 52.24)))) * 43758.55);
}

// Grass with its wildflowers. at is the dot's middle, each how many there are to a tile, and patch the ground's slow noise: they come up in
// drifts, each mostly the one colour. One's never smaller than a dot, or it'd come and go as the camera's moved.
vec3 with_flowers(vec3 green, vec2 at, float each, float patch) {
	if (season_dry.a <= 0.0) {
		return green;
	}
	vec2 square = floor(at * FLOWER_SPOTS);
	vec3 luck = season_luck(square);
	if (luck.z > season_dry.a * FLOWERED * smoothstep(0.3, 0.65, patch)) {
		return green;
	}
	vec2 off = abs(at - (square + 0.3 + luck.xy * 0.4) / FLOWER_SPOTS);
	if (max(off.x, off.y) > max(FLOWER_WIDE, 1.0 / each) * 0.5) {
		return green;
	}
	float drift = season_luck(floor(at / 5.0)).x;
	return WILDFLOWERS[int(fract(drift + step(0.7, luck.x) * luck.y) * 3.99)];
}

// A plant's own green, gone towards the season's. How light each part is stays as it was, so it still has a shape, and petals, bark and
// stone keep their colours.
vec3 in_season(vec3 color, float turns) {
	if (color.g < color.r * 0.9 || color.b > color.g * 0.75) {
		return color;
	}
	return mix(color, season_blades.rgb * mix(1.0, dot(color, vec3(0.299, 0.587, 0.114)) / 0.62, 0.8), season_blades.a * turns);
}
#endif
