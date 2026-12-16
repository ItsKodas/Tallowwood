// The light at night: warm pools round lanterns, string lights and campfires, and the sky's light given back under a roof.
// Main hands over the nearest lights each frame (see LampList), and what the night took from the sky (see SkyLight.taken()).
#ifndef NIGHT_INCLUDED
#define NIGHT_INCLUDED
#include "checker.gdshaderinc"

// Row 0 has where each light is and how far it reaches, and row 1 its color. Only the first lamp_count are lights.
global uniform sampler2D lamp_list;
global uniform int lamp_count;
// One dot per tile, 1 under a roof. See Houses.
global uniform sampler2D roofed;
// The sky's light the night has taken away. Under a roof it's given back, so insides look as they always have.
global uniform vec3 indoor_night;
// Added to the screen pixel, it makes the pixel stuck to the ground, as scrolled does in finish.gdshader.
global uniform vec2 ground_scroll;

// How many steps a pool has, and how far the checker breaks the edge of each. OUTWARD moves every step out, so the last
// one reaches the edge of the pool. Each step outward is dimmer by FALLS, and AMBER is how the outer ones turn deeper
// amber than the middle, so a pool reads warm on grass too.
const float RINGS = 3.0;
const float EDGE = 0.45;
const float OUTWARD = 0.7;
const float FALLS = 1.25;
const vec3 AMBER = vec3(1.0, 0.45, 0.25);
// How much a lot of light is held back, so several pools side by side don't burn out.
const float CROWDED = 0.2;
// As high as the walls go. The same as WALLS_TO in indoors.gdshaderinc.
const float ROOFED_TO = 1.95;

bool under_roof(vec3 spot) {
	ivec2 cell = ivec2(floor(spot.xz));
	if (spot.y > ROOFED_TO || any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, textureSize(roofed, 0)))) {
		return false;
	}
	return texelFetch(roofed, cell, 0).r > 0.5;
}

// How much of a light reaches a spot: 1 at the lamp to 0 at its reach, in RINGS steps, with each step's edge broken by the
// same checker the finished picture uses, so rings don't crawl.
float pool(float far, float reach, vec2 pixel) {
	float left = clamp(1.0 - far / max(reach, 0.001), 0.0, 1.0);
	float stepped = clamp(floor(left * RINGS + checker(pixel) * EDGE + OUTWARD) / RINGS, 0.0, 1.0);
	return pow(stepped, FALLS);
}

// Every listed light's pool at this spot. pixel is the screen pixel stuck to the ground: FRAGCOORD.xy + ground_scroll.
// inside is whether the spot is under a roof, where only lights under a roof reach, so a fire outside doesn't flood the room
// beside it.
vec3 pools(vec3 spot, vec2 pixel, bool inside) {
	vec2 on_ground = floor(pixel);
	vec3 light = vec3(0.0);
	for (int i = 0; i < lamp_count; i++) {
		vec4 at = texelFetch(lamp_list, ivec2(i, 0), 0);
		float far = distance(spot, at.xyz);
		if (far < at.w && (!inside || under_roof(at.xyz))) {
			float lit = pool(far, at.w, on_ground);
			light += texelFetch(lamp_list, ivec2(i, 1), 0).rgb * lit * mix(AMBER, vec3(1.0), lit);
		}
	}
	// Several side by side don't burn it out.
	float much = max(light.r, max(light.g, light.b));
	return light / (1.0 + much * CROWDED);
}

// Only the lamps' pools, for a surface that gets the sky's light some other way.
vec3 lamplight(vec3 spot, vec2 pixel) {
	return pools(spot, pixel, under_roof(spot));
}

// The lamps' pools, and the sky's light the night took given back under a roof. Whether it's under a roof is looked up once.
vec3 night_light(vec3 spot, vec2 pixel) {
	bool inside = under_roof(spot);
	return pools(spot, pixel, inside) + (inside ? indoor_night : vec3(0.0));
}
#endif
