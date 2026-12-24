// Where the rain is, for the two that draw it: rain_flat.gdshader outdoors and rainfall.gdshader indoors. Both have the same streaks in the
// same places, so nothing jumps as I go in.
// Seconds, like TIME, but it stops while the game's paused. See Main._hold_still.
global uniform float land_clock;
uniform vec2 scrolled;
// See PixelScreen.is_chunky. The streaks stay as big as they were.
global uniform float dots_across;
uniform float strength = 0.0;
// How many streaks fall, from 0 to 1.
uniform float density = 1.0;

const vec3 RAIN = vec3(0.531, 0.699, 0.832);

// From 0 to 1 for a pair of whole numbers. In whole numbers all through, as the sine of a big one isn't the same on every graphics
// card, and on some it may be nothing at all.
float hash(vec2 p) {
	uvec2 at = uvec2(ivec2(p));
	uint mixed = (at.x * 1597334673u) ^ (at.y * 3812015801u);
	mixed = (mixed ^ (mixed >> 15u)) * 2246822519u;
	mixed = (mixed ^ (mixed >> 13u)) * 3266489917u;
	return float((mixed ^ (mixed >> 16u)) >> 8u) / 16777216.0;
}

// How solid the rain is at a small pixel of the picture, counted from its top left. Slanting streaks, a pixel wide, and splashes where they
// land. Light rain has fewer streaks, not fainter ones, or the game's few colors would lose them.
float rain_at(vec2 pixel) {
	vec2 at = floor((floor(pixel) + floor(vec2(scrolled.x, -scrolled.y))) / dots_across);
	float alpha = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		float depth = float(layer);
		float column = floor(at.x + at.y * 0.25 + depth * 37.0);
		float speed = 260.0 + 90.0 * hash(vec2(column, depth));
		float along = at.y - land_clock * speed + hash(vec2(column, depth + 5.0)) * 500.0;
		float streak = floor(along / 64.0);
		if (hash(vec2(column, streak + depth * 91.0)) > 1.0 - 0.1 * density && fract(along / 64.0) > 0.86 - 0.04 * depth) {
			alpha = 0.5 - 0.15 * depth;
		}
	}
	vec2 drop = floor(at / vec2(9.0, 6.0));
	float beat = floor(land_clock * 7.0 + hash(drop) * 20.0);
	vec2 inside = mod(at, vec2(9.0, 6.0));
	if (hash(drop + beat) > 1.0 - 0.07 * density && inside.y == 3.0 && (inside.x == 3.0 || inside.x == 5.0)) {
		alpha = 0.55;
	}
	return alpha * strength;
}
