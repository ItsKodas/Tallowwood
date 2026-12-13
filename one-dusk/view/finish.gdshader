shader_type canvas_item;

// Turns the finished picture into the game's few colors. Between two colors it makes a checkered pattern,
// which is stuck to the ground, not the screen, so it doesn't crawl when the camera moves.
uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D nearest_color : filter_nearest, repeat_disable;
uniform vec2 scrolled;
uniform float blend = 0.028;

const float STEPS = 16.0;

float checker(vec2 at) {
	vec2 a = mod(at, 2.0);
	vec2 b = mod(floor(at / 2.0), 2.0);
	float fine = a.x * 2.0 + a.y * 3.0 - a.x * a.y * 4.0;
	float rough = b.x * 2.0 + b.y * 3.0 - b.x * b.y * 4.0;
	return (fine * 4.0 + rough + 0.5) / 16.0 - 0.5;
}

void fragment() {
	vec2 at = floor(FRAGCOORD.xy) + floor(vec2(scrolled.x, -scrolled.y));
	vec3 color = textureLod(picture, SCREEN_UV, 0.0).rgb + checker(at) * blend;
	vec3 slot = floor(clamp(color, 0.0, 0.9999) * STEPS);
	COLOR = vec4(texture(nearest_color, vec2((slot.r + slot.b * STEPS + 0.5) / (STEPS * STEPS), (slot.g + 0.5) / STEPS)).rgb, 1.0);
}
