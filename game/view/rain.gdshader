shader_type canvas_item;

// Slanting streaks, a pixel wide, and splashes where they land. Light rain has fewer streaks, not fainter ones, or the
// game's few colors would lose them. Lightning washes the whole picture pale for a moment.
uniform vec2 pixels = vec2(428.0, 242.0);
uniform vec2 scrolled;
uniform float strength = 0.0;
// How many streaks fall, from 0 to 1.
uniform float density = 1.0;
uniform float flash = 0.0;

// Indoors, none falls over the room I'm in, or it'd be raining inside. room has a white pixel for each of its tiles, and shut
// is how far in I am, from 0 to 1. The camera's place, and how far its picture goes each way, say what's under each pixel.
// PixelScreen sets these.
uniform sampler2D room : filter_nearest, repeat_disable, hint_default_black;
uniform float shut = 0.0;
uniform vec3 eye;
uniform vec3 across;
uniform vec3 up;
uniform vec3 ahead = vec3(0.0, -1.0, 0.0);
// As high as the walls go, and how far they stand over the edge. The same as in cutaway.gdshaderinc.
const float ROOM_HIGH = 1.95;
const float ROOM_WALLS = 0.27;

bool is_room(vec2 at) {
	ivec2 cell = ivec2(floor(at));
	return all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, textureSize(room, 0))) && texelFetch(room, cell, 0).r > 0.5;
}

bool is_by_room(vec2 at) {
	return is_room(at + vec2(ROOM_WALLS)) || is_room(at - vec2(ROOM_WALLS)) || is_room(at + vec2(ROOM_WALLS, -ROOM_WALLS)) || is_room(at + vec2(-ROOM_WALLS, ROOM_WALLS));
}

// Whether the line from the camera through this pixel goes into the room, anywhere from the floor to the top of its walls.
bool looks_in(vec2 uv) {
	if (ahead.y > -0.001) {
		return false;
	}
	vec3 from = eye + across * (uv.x * 2.0 - 1.0) + up * (1.0 - uv.y * 2.0);
	for (int i = 0; i < 9; i++) {
		float high = ROOM_HIGH * (float(i) + 0.5) / 9.0;
		vec3 at = from + ahead * ((high - from.y) / ahead.y);
		if (is_by_room(at.xz)) {
			return true;
		}
	}
	return false;
}

const vec3 RAIN = vec3(0.75, 0.85, 0.92);
const vec3 LIGHTNING = vec3(0.92, 0.95, 1.0);
const float BRIGHTEST_FLASH = 0.45;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = floor(UV * pixels) + floor(vec2(scrolled.x, -scrolled.y));
	float alpha = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		float depth = float(layer);
		float column = floor(at.x + at.y * 0.25 + depth * 37.0);
		float speed = 260.0 + 90.0 * hash(vec2(column, depth));
		float along = at.y - TIME * speed + hash(vec2(column, depth + 5.0)) * 500.0;
		float streak = floor(along / 64.0);
		if (hash(vec2(column, streak + depth * 91.0)) > 1.0 - 0.1 * density && fract(along / 64.0) > 0.86 - 0.04 * depth) {
			alpha = 0.5 - 0.15 * depth;
		}
	}
	vec2 drop = floor(at / vec2(9.0, 6.0));
	float beat = floor(TIME * 7.0 + hash(drop) * 20.0);
	vec2 inside = mod(at, vec2(9.0, 6.0));
	if (hash(drop + beat) > 1.0 - 0.07 * density && inside.y == 3.0 && (inside.x == 3.0 || inside.x == 5.0)) {
		alpha = 0.55;
	}
	float rain = alpha * strength;
	if (rain > 0.0 && shut > 0.0 && looks_in(UV)) {
		rain *= 1.0 - shut;
	}
	float lit = flash * BRIGHTEST_FLASH;
	COLOR = rain > lit ? vec4(RAIN, rain) : vec4(LIGHTNING, lit);
}
