// While I'm indoors, the roof over the room I'm in isn't drawn, nor anything else that's over it, and the walls between the camera
// and the room go: a wall or a window drops to a low one, and a serving window goes see-through. Everything outside stays as it is. It goes bit
// by bit as I go in, and comes back as I leave. Blocks.cut_away() sets these.
uniform sampler2D room : filter_nearest, repeat_disable, hint_default_black;
// How far indoors I am, from 0 to 1.
uniform float shut = 0.0;
// 1 for a wall that goes as I come in, 2 for the low one that comes instead, and 0 for everything else. All that's left of a
// serving window that goes is how it looks in seen_through.gdshader.
uniform int fades = 0;
// How high up something is when it's over the room. It's lower for a roof, whose edges hang down past the walls.
uniform float over_from = 1.95;

// As high as the walls go, how far they stand over the edge, and how far a roof does.
const float ROOM_HIGH = 1.95;
const float ROOM_WALLS = 0.27;
const float ROOM_EAVES = 0.55;

bool is_room(vec2 at) {
	ivec2 cell = ivec2(floor(at));
	return all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, textureSize(room, 0))) && texelFetch(room, cell, 0).r > 0.5;
}

bool is_by_room(vec2 at, float within) {
	return is_room(at + vec2(within)) || is_room(at - vec2(within)) || is_room(at + vec2(within, -within)) || is_room(at + vec2(-within, within));
}

bool is_over_room(vec3 spot) {
	return spot.y > over_from && is_by_room(spot.xz, ROOM_EAVES);
}

// Daylight that's come in and bounced around the room, so one with more windows on the sunny side is brighter.
uniform vec3 bounce = vec3(0.0);
#include "sunglow.gdshaderinc"

vec3 bounced(vec3 spot) {
	return shut > 0.0 && spot.y < ROOM_HIGH && is_by_room(spot.xz, ROOM_WALLS) ? (bounce + sunglow(spot)) * shut : vec3(0.0);
}

bool is_cut_away(vec3 spot, vec2 pixel) {
	if (shut <= 0.0) {
		return fades == 2;
	}
	ivec2 at = ivec2(mod(floor(pixel), 4.0));
	int both = at.x ^ at.y;
	float order = float((both & 1) * 8 + (at.y & 1) * 4 + ((both >> 1) & 1) * 2 + ((at.y >> 1) & 1));
	float share = (order + 0.5) / 16.0;
	if (fades > 0) {
		return (share < shut) == (fades == 1);
	}
	return share < shut && is_over_room(spot);
}
