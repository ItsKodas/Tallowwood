shader_type canvas_item;

// Slanting streaks, a pixel wide, and splashes where they land.
uniform vec2 pixels = vec2(428.0, 242.0);
uniform vec2 scrolled;
uniform float strength = 0.0;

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
		if (hash(vec2(column, streak + depth * 91.0)) > 0.9 && fract(along / 64.0) > 0.86 - 0.04 * depth) {
			alpha = 0.5 - 0.15 * depth;
		}
	}
	vec2 drop = floor(at / vec2(9.0, 6.0));
	float beat = floor(TIME * 7.0 + hash(drop) * 20.0);
	vec2 inside = mod(at, vec2(9.0, 6.0));
	if (hash(drop + beat) > 0.93 && inside.y == 3.0 && (inside.x == 3.0 || inside.x == 5.0)) {
		alpha = 0.55;
	}
	COLOR = vec4(0.75, 0.85, 0.92, alpha * strength);
}
