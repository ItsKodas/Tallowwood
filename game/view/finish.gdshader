shader_type canvas_item;

// Turns the finished picture into the game's few colors. Between two colors it makes a checkered pattern,
// which is stuck to the ground, not the screen, so it doesn't crawl when the camera moves.
#include "finish.gdshaderinc"
uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 scrolled;
// The haze over everything: its colour, and how much of it.
uniform vec4 wash = vec4(0.0);

void fragment() {
	vec2 at = floor(FRAGCOORD.xy) + floor(vec2(scrolled.x, -scrolled.y));
	COLOR = vec4(finished(mix(textureLod(picture, SCREEN_UV, 0.0).rgb, wash.rgb, wash.a), at), 1.0);
}
