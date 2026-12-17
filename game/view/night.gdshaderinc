// The light at night: warm pools round lanterns, string lights and campfires, and the sky's light given back under a roof.
// Main hands over the nearest lights each frame (see LampList), and what the night took from the sky (see SkyLight.taken()).
#ifndef NIGHT_INCLUDED
#define NIGHT_INCLUDED
#include "checker.gdshaderinc"
#include "twinkle.gdshaderinc"

// Row 0 has where each light is and how far it reaches, and row 1 its color. Only the first lamp_count are lights.
global uniform sampler2D lamp_list;
global uniform int lamp_count;
// The nearest strings of lights, one column each (see StringList): row 0 is one end and how many bulbs, row 1 the other end
// and how much it sags, row 2 how bright, which kind (1 for Christmas lights) and when it twinkles.
global uniform sampler2D string_list;
global uniform int string_count;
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
// Each bulb on a string lights a patch of ground round it, and side by side they make a band of light under the string. Up
// a wall, a post or a person it only reaches ankle high, so a post a string hangs from doesn't glow. DOT_REACH is
// StringList.DOT, and a spot looks at the bulbs DOT_NEAR either side of the nearest, enough to reach DOT_REACH.
const float DOT_REACH = 0.9;
const float DOT_RINGS = 3.0;
const float DOT_NEAR = 2.0;
const float ANKLE_HIGH = 0.3;
// A deck or boards are lit in full, as the ground is.
const float BOARDS_HIGH = 0.12;
const vec3 BULB_LIGHT = vec3(3.0, 1.45, 0.48);
// Christmas bulbs light the ground in their own colour, with no amber, and blue a little stronger so it shows on grass. Red,
// green, blue and yellow, as StringsLook.XMAS.
const vec3 XMAS_LIGHT[4] = vec3[](vec3(3.4, 0.35, 0.25), vec3(0.35, 2.6, 0.5), vec3(0.4, 0.8, 3.8), vec3(3.0, 2.3, 0.3));
// Each bulb twinkles this far round from the one before. The same as StringsLook.TWINKLE_STEP.
const float TWINKLE_STEP = 0.37;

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

float dot_pool(float far, vec2 pixel) {
	float left = clamp(1.0 - far / DOT_REACH, 0.0, 1.0);
	float stepped = clamp(floor(left * DOT_RINGS + checker(pixel) * EDGE + OUTWARD) / DOT_RINGS, 0.0, 1.0);
	return pow(stepped, FALLS);
}

// The dots of every listed string's bulbs at this spot. A spot only looks at the bulbs either side of where it's nearest the
// string, so a string costs about the same however many bulbs it has.
vec3 string_dots(vec3 spot, vec2 pixel, bool inside) {
	vec3 light = vec3(0.0);
	for (int i = 0; i < string_count; i++) {
		vec4 a = texelFetch(string_list, ivec2(i, 0), 0);
		vec4 b = texelFetch(string_list, ivec2(i, 1), 0);
		vec2 along = b.xz - a.xz;
		float along_t = clamp(dot(spot.xz - a.xz, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		if (distance(spot.xz, a.xz + along * along_t) >= DOT_REACH) {
			continue;
		}
		vec4 how = texelFetch(string_list, ivec2(i, 2), 0);
		float last = a.w - 1.0;
		float nearest = round(along_t * last);
		for (float bulb_at = max(nearest - DOT_NEAR, 0.0); bulb_at <= min(nearest + DOT_NEAR, last); bulb_at += 1.0) {
			float u = bulb_at / last;
			vec3 bulb = mix(a.xyz, b.xyz, u) - vec3(0.0, b.w * 4.0 * u * (1.0 - u), 0.0);
			float far = distance(spot.xz, bulb.xz);
			if (far >= DOT_REACH || inside && !under_roof(vec3(bulb.x, min(bulb.y, ROOFED_TO - 0.01), bulb.z))) {
				continue;
			}
			float lit = dot_pool(far, pixel) * clamp(1.0 - (spot.y - BOARDS_HIGH) / ANKLE_HIGH, 0.0, 1.0);
			if (how.y > 0.5) {
				light += XMAS_LIGHT[int(mod(bulb_at, 4.0))] * twinkle(fract(how.z + bulb_at * TWINKLE_STEP), TIME) * how.x * lit;
			} else {
				light += BULB_LIGHT * how.x * lit * mix(AMBER, vec3(1.0), lit);
			}
		}
	}
	return light;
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
	light += string_dots(spot, pixel, inside);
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
