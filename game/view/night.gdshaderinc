// The light at night: warm pools round lanterns, string lights and campfires, and the sky's light given back under a roof.
// Main hands over the nearest lights each frame (see LampList), and what the night took from the sky (see SkyLight.taken()).
#ifndef NIGHT_INCLUDED
#define NIGHT_INCLUDED
#include "checker.gdshaderinc"
#include "twinkle.gdshaderinc"
#include "underground.gdshaderinc"

// Row 0 has where each light is and how far it reaches, and row 1 its color. Row 2 is only read underground: which way it shines
// and how wide either side of that, or nothing for all round. Only the first lamp_count are lights.
global uniform sampler2D lamp_list;
global uniform int lamp_count;
// The nearest strings of lights, one column each (see StringList): row 0 is one end and how many bulbs, row 1 the other end
// and how much it sags, row 2 how bright, which kind (1 for Christmas lights) and when it twinkles.
global uniform sampler2D string_list;
global uniform int string_count;
// One dot per tile, 1 in red under a roof, and in green which room it's in. See Houses.
global uniform sampler2D roofed;
// The sky's light the night has taken away that's given back under a roof: some of it at the stop, and all of it in town.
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
// Underground, a beam's sides go down in this many steps, and this share of it from the middle out is at full. Shadows of the rock
// have their edges broken over this much of a tile. Nothing's lit from one side only by the sun down there, so the light itself
// leaves whatever faces away from it this much.
const float BEAM_STEPS = 3.0;
const float BEAM_FULL = 0.45;
const float SHADOW_EDGE = 0.22;
const float FACES_AWAY = 0.4;
// Held back more than CROWDED, as a beam's close to what it's on, and a slab has to show its marks.
const float CLOSE_UP = 0.27;
// The edge of a beam goes to dusk, where a lamp's goes to AMBER.
const vec3 BEAM_EDGE = vec3(0.88, 0.78, 0.74);

bool under_roof(vec3 spot) {
	ivec2 cell = ivec2(floor(spot.xz));
	if (spot.y > ROOFED_TO || any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, textureSize(roofed, 0)))) {
		return false;
	}
	return texelFetch(roofed, cell, 0).r > 0.5;
}

// The same spot no higher than the walls, so what's up under a roof is lit as the room is. Only first person sees any of it.
vec3 in_room(vec3 spot) {
	return vec3(spot.x, min(spot.y, ROOFED_TO - 0.05), spot.z);
}

// Which room a spot's in, or 0 for outside, over the roof too.
float room_at(vec3 spot) {
	return under_roof(spot) ? texelFetch(roofed, ivec2(floor(spot.xz)), 0).g : 0.0;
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
				light += XMAS_LIGHT[int(mod(bulb_at, 4.0))] * twinkle(fract(how.z + bulb_at * TWINKLE_STEP), land_clock) * how.x * lit;
			} else {
				light += BULB_LIGHT * how.x * lit * mix(AMBER, vec3(1.0), lit);
			}
		}
	}
	return light;
}

// How much of a beam reaches a spot: 1 in the middle of it to 0 at its edge, in steps broken like a pool's.
float beam(vec2 to_spot, vec3 way, vec2 pixel) {
	float off = acos(clamp(dot(normalize(to_spot + vec2(0.0001)), way.xy), -1.0, 1.0));
	float left = clamp((1.0 - off / way.z) / (1.0 - BEAM_FULL), 0.0, 1.0);
	return clamp(floor(left * BEAM_STEPS + checker(pixel) * EDGE + 0.5) / BEAM_STEPS, 0.0, 1.0);
}

// The lamps' light in the mine, where rock stops it. facing is which way the surface faces, or nothing for someone and whatever they
// carry, which is lit all round. off_from is which way to step off the rock first, which is mostly the same.
vec3 lamps_underground(vec3 spot, vec3 facing, vec2 off_from, vec2 pixel, bool onto_rock) {
	vec2 on_ground = floor(pixel);
	vec2 seen_from = spot.xz + off_from * STEP_OFF;
	float ragged = checker(on_ground) * SHADOW_EDGE;
	vec3 light = vec3(0.0);
	for (int i = 0; i < lamp_count; i++) {
		vec4 at = texelFetch(lamp_list, ivec2(i, 0), 0);
		vec3 to_lamp = at.xyz - spot;
		float far = length(to_lamp);
		if (far >= at.w) {
			continue;
		}
		float lit = pool(far, at.w, on_ground);
		vec3 way = texelFetch(lamp_list, ivec2(i, 2), 0).xyz;
		float much = way.z > 0.0 ? beam(-to_lamp.xz, way, on_ground) : 1.0;
		if (lit * much <= 0.0) {
			continue;
		}
		vec2 aside = normalize(vec2(-to_lamp.z, to_lamp.x) + vec2(0.0001)) * ragged;
		if (!is_clear_line(at.xz + aside, seen_from, onto_rock)) {
			continue;
		}
		// The floor's lit the same all over, or a light held low would hardly show on it.
		if (dot(facing, facing) > 0.1 && abs(facing.y) < 0.7) {
			much *= mix(FACES_AWAY, 1.0, smoothstep(-0.1, 0.7, dot(normalize(facing.xz), normalize(to_lamp.xz + vec2(0.0001)))));
		}
		light += texelFetch(lamp_list, ivec2(i, 1), 0).rgb * lit * much * mix(way.z > 0.0 ? BEAM_EDGE : AMBER, vec3(1.0), lit);
	}
	float most = max(light.r, max(light.g, light.b));
	return light / (1.0 + most * CLOSE_UP);
}

// Every listed light's pool at this spot. pixel is the screen pixel stuck to the ground: FRAGCOORD.xy + ground_scroll.
// inside is whether the spot is under a roof. Light stops at the walls: only a lamp in the same room lights a spot indoors, so a
// fire outside doesn't flood the room beside it, and none of a room's light gets out.
vec3 pools(vec3 spot, vec2 pixel, bool inside) {
	vec2 on_ground = floor(pixel);
	vec3 light = vec3(0.0);
	float spots_room = inside ? room_at(spot) : 0.0;
	for (int i = 0; i < lamp_count; i++) {
		vec4 at = texelFetch(lamp_list, ivec2(i, 0), 0);
		float far = distance(spot, at.xyz);
		if (far < at.w && room_at(at.xyz) == spots_room) {
			float lit = pool(far, at.w, on_ground);
			light += texelFetch(lamp_list, ivec2(i, 1), 0).rgb * lit * mix(AMBER, vec3(1.0), lit);
		}
	}
	light += string_dots(spot, pixel, inside);
	// Several side by side don't burn it out.
	float much = max(light.r, max(light.g, light.b));
	return light / (1.0 + much * CROWDED);
}

// The same, or in the mine what gets past the rock. facing is from faces() in underground.gdshaderinc.
vec3 pools_or_mine(vec3 spot, vec3 facing, vec2 pixel, bool inside) {
	return underground > 0.0 ? lamps_underground(spot, facing, facing.xz, pixel, false) : pools(spot, pixel, inside);
}

// Only the lamps' pools, for a surface that gets the sky's light some other way.
vec3 lamplight(vec3 spot, vec2 pixel) {
	return pools_or_mine(spot, vec3(0.0), pixel, under_roof(spot));
}

// The lamps' pools, and the sky's light the night took given back under a roof. Whether it's under a roof is looked up once.
// facing is which way it faces, from faces(), or nothing for people.
vec3 night_light(vec3 spot, vec3 facing, vec2 pixel) {
	bool inside = under_roof(spot);
	return pools_or_mine(spot, facing, pixel, inside) + (inside ? indoor_night : vec3(0.0));
}
#endif
