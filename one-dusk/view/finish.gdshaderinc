// The game's few colors, and the checkered pattern between two of them.
uniform sampler2D nearest_color : filter_nearest, repeat_disable;
uniform float blend = 0.028;

const float STEPS = 16.0;

float checker(vec2 at) {
	vec2 a = mod(at, 2.0);
	vec2 b = mod(floor(at / 2.0), 2.0);
	float fine = a.x * 2.0 + a.y * 3.0 - a.x * a.y * 4.0;
	float rough = b.x * 2.0 + b.y * 3.0 - b.x * b.y * 4.0;
	return (fine * 4.0 + rough + 0.5) / 16.0 - 0.5;
}

// at is the small pixel, counted on whatever the pattern should stick to.
vec3 finished(vec3 seen, vec2 at) {
	vec3 color = seen + checker(at) * blend;
	vec3 slot = floor(clamp(color, 0.0, 0.9999) * STEPS);
	return texture(nearest_color, vec2((slot.r + slot.b * STEPS + 0.5) / (STEPS * STEPS), (slot.g + 0.5) / STEPS)).rgb;
}
