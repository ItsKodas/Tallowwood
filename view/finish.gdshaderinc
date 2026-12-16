// The game's few colors, and the checkered pattern between two of them.
uniform sampler2D nearest_color : filter_nearest, repeat_disable;
uniform float blend = 0.028;

const float STEPS = 16.0;

#include "checker.gdshaderinc"

// at is the small pixel, counted on whatever the pattern should stick to.
vec3 finished(vec3 seen, vec2 at) {
	vec3 color = seen + checker(at) * blend;
	vec3 slot = floor(clamp(color, 0.0, 0.9999) * STEPS);
	return texture(nearest_color, vec2((slot.r + slot.b * STEPS + 0.5) / (STEPS * STEPS), (slot.g + 0.5) / STEPS)).rgb;
}
