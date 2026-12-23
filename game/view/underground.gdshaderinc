// The dark of the mine. underground is 0 above ground and 1 once I'm past the mouth, and MineLook sets it. At 1 there's no light but
// lamps, and none of it gets through rock. Above ground none of this runs: everything here is behind underground > 0.0.
#ifndef UNDERGROUND_INCLUDED
#define UNDERGROUND_INCLUDED

global uniform float underground;
// What each cell of the mine round me is made of, a dot each from the cell mine_from on, as Mine.picture has it: 0 is floor. Off the edge it's
// all rock.
global uniform sampler2D mine_rock;
global uniform ivec2 mine_from;

// Only the game's own cameras leave this layer out (see PixelScreen), so little pictures drawn in a world of their own, which are
// made once and kept, are never dark.
const uint NOT_IN_PICTURES = 1u << 19u;
// How far off a wall to look at the light from. Drawn rock is never further than 0.2 from its cell's edge.
const float STEP_OFF = 0.3;
// The most cells a light's line goes through. No lamp reaches as far as that.
const int MOST_CELLS = 12;

// How dark it is here for this camera: CAMERA_VISIBLE_LAYERS says which it is.
float dark_for(uint layers) {
	return (layers & NOT_IN_PICTURES) == 0u ? underground : 0.0;
}

// Which way a surface faces in the world, for stepping off it. Above ground nobody asks, so it isn't worked out.
vec3 faces(vec3 normal, mat4 to_world) {
	return underground > 0.0 ? (to_world * vec4(normal, 0.0)).xyz : vec3(0.0);
}

// Whether there's a dot for a cell, this many along and down from mine_from.
bool is_in_window(ivec2 at) {
	return all(greaterThanEqual(at, ivec2(0))) && all(lessThan(at, textureSize(mine_rock, 0)));
}

bool is_mine_rock(ivec2 cell) {
	ivec2 at = cell - mine_from;
	return !is_in_window(at) || texelFetch(mine_rock, at, 0).r > 0.002;
}

// Whether a line crosses no rock, cell by cell, as Mine.clear_line has it. A line through the very corner where two rocks meet
// doesn't get through. With onto_rock its last cell may be rock, for the top of a wall that's cut low.
bool is_clear_line(vec2 from, vec2 to, bool onto_rock) {
	ivec2 cell = ivec2(floor(from));
	ivec2 last = ivec2(floor(to));
	if (is_mine_rock(cell)) {
		return false;
	}
	vec2 way = to - from;
	ivec2 to_next = ivec2(sign(vec2(last - cell)));
	vec2 each = vec2(to_next.x == 0 ? 1e6 : abs(1.0 / way.x), to_next.y == 0 ? 1e6 : abs(1.0 / way.y));
	vec2 next = vec2(
		to_next.x == 0 ? 1e6 : (float(cell.x + max(to_next.x, 0)) - from.x) / way.x,
		to_next.y == 0 ? 1e6 : (float(cell.y + max(to_next.y, 0)) - from.y) / way.y);
	for (int i = 0; i < MOST_CELLS && cell != last; i++) {
		if (abs(next.x - next.y) < 1e-5) {
			if (is_mine_rock(cell + ivec2(to_next.x, 0)) && is_mine_rock(cell + ivec2(0, to_next.y))) {
				return false;
			}
			cell += to_next;
			next += each;
		} else {
			// Rounding could step past the end.
			bool is_across = next.x < next.y ? cell.x != last.x : cell.y == last.y;
			if (is_across) {
				cell.x += to_next.x;
				next.x += each.x;
			} else {
				cell.y += to_next.y;
				next.y += each.y;
			}
		}
		if (is_mine_rock(cell)) {
			return onto_rock && cell == last;
		}
	}
	return cell == last;
}
#endif
