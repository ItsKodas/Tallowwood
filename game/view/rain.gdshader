shader_type canvas_item;

// Slanting streaks, a pixel wide, and splashes where they land. Light rain has fewer streaks, not fainter ones, or the
// game's few colors would lose them. Lightning washes the whole picture pale for a moment.
uniform vec2 pixels = vec2(428.0, 242.0);
uniform vec2 scrolled;
uniform float strength = 0.0;
// How many streaks fall, from 0 to 1.
uniform float density = 1.0;
uniform float flash = 0.0;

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
	float lit = flash * BRIGHTEST_FLASH;
	COLOR = rain > lit ? vec4(RAIN, rain) : vec4(LIGHTNING, lit);
}
