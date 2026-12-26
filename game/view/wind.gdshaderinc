// The wind, the same for everything that moves in it. view/breeze.gd sets these, and has gust_at() too, for what it moves itself.
// Never multiply the clock by anything that changes, such as a gust: after a few minutes the two run apart, and trees buzz. Gusts change
// how far a thing moves, not how fast.
#ifndef WIND_INCLUDED
#define WIND_INCLUDED
// The way it blows on the map, how hard, from 0 to 1, and its own clock in seconds.
global uniform vec4 wind;
// Where people have just walked, from trodden.gd: which way the grass is pushed and how hard, then when, in minutes and seconds of the
// wind's clock. And the cell at its corner.
global uniform sampler2D trodden : filter_nearest, repeat_disable;
global uniform vec2 trodden_from;
const float TROD_DOTS = 6.0;
const float RECOVERS = 26.0;

// How gusty it is here now, from 0 to 1. Gusts are fronts that roll across the land.
float gust_at(vec2 at) {
	float along = dot(at, wind.xy);
	float across = dot(at, vec2(-wind.y, wind.x));
	float front = along * 0.21 - wind.w * 1.5 + sin(across * 0.13 + wind.w * 0.09) * 1.3 + sin(across * 0.41 + 1.7) * 0.4;
	return smoothstep(0.1, 1.0, sin(front) * 0.65 + sin(front * 0.37 + across * 0.05 + 2.0) * 0.45) * wind.z;
}

// How far it leans here, from 0 to about 1: a little all the time, and the rest in the gusts.
float lean_at(float gust) {
	return wind.z * 0.16 + gust * 0.84;
}

// Whether there's any wind at all, for the small stirring there is on the calmest day. There's none on Still.
float stirs() {
	return step(0.001, wind.z);
}

// How far grass at this foot is pushed over by whoever's just walked there, less as it stands back up.
vec2 pushed_at(vec2 foot) {
	ivec2 dot_at = ivec2(floor((foot - trodden_from) * TROD_DOTS));
	if (any(lessThan(dot_at, ivec2(0))) || any(greaterThanEqual(dot_at, textureSize(trodden, 0)))) {
		return vec2(0.0);
	}
	vec4 trod = texelFetch(trodden, dot_at, 0);
	return trod.rg * (1.0 - smoothstep(RECOVERS * 0.3, RECOVERS, wind.w - trod.b * 60.0 - trod.a));
}

float luck_of(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

// How far a part of a tree, a bush or a crop has moved, on the map. local is where on it, foot where it stands and tall how high its top
// is. flutters is how loose this part is, from 0 for wood and clumps to 1 for the tip of a hanging leaf.
vec3 sway(vec3 local, vec3 foot, float flutters, float tall) {
	float lean = lean_at(gust_at(foot.xz));
	float luck = luck_of(foot.xz) * 6.283;
	float up = pow(max(local.y, 0.0) / tall, 1.7);
	// The whole of it leans and rocks back.
	float rock = lean * 0.3 + sin(wind.w * 1.5 + luck) * (0.02 * stirs() + lean * 0.09);
	vec2 off = wind.xy * rock * up + vec2(-wind.y, wind.x) * sin(wind.w * 1.1 + luck * 2.0) * lean * 0.07 * up;
	// Clumps go their own way.
	vec3 own = sin(vec3(2.28, 2.76, 1.92) * wind.w + local.yzx * vec3(2.1, 2.6, 2.2) + luck) * (0.012 * stirs() + lean * 0.06) * up;
	vec3 loose = sin(vec3(6.1, 7.3, 5.2) * wind.w + local.zxy * 9.0 + luck) * (0.03 * stirs() + lean * 0.1) * flutters;
	loose.xz += wind.xy * lean * 0.2 * flutters;
	loose.y += lean * 0.12 * flutters;
	return vec3(off.x, -rock * up * 0.12, off.y) + own + loose;
}

// Where a corner of something standing at place has been blown to, as that thing's own shape has it. A tall of 0 keeps still.
vec3 blown(vec3 corner, mat4 place, float flutters, float tall, float gives) {
	if (tall <= 0.0) {
		return corner;
	}
	return corner + sway(corner, place[3].xyz, flutters, tall) * gives * mat3(place) / dot(place[0].xyz, place[0].xyz);
}
#endif
