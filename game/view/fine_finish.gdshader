shader_type canvas_item;

// The finish without its chunky pixels, for the console's hd: the game's colours, but every shade between them too, and no pattern over them.
uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
// Palette.soft_colors(), laid out as finish.gdshaderinc's nearest_color is.
uniform sampler2D soft_color : filter_nearest, repeat_disable;

uniform vec4 wash = vec4(0.0);

const int STEPS = 16;

vec3 at(ivec3 slot) {
	return texelFetch(soft_color, ivec2(slot.r + slot.b * STEPS, slot.g), 0).rgb;
}

void fragment() {
	vec3 seen = clamp(mix(textureLod(picture, SCREEN_UV, 0.0).rgb, wash.rgb, wash.a) * float(STEPS) - 0.5, vec3(0.0), vec3(float(STEPS - 1)));
	ivec3 low = ivec3(floor(seen));
	ivec3 high = min(low + 1, ivec3(STEPS - 1));
	vec3 on = seen - vec3(low);
	vec3 near = mix(mix(at(low), at(ivec3(high.r, low.gb)), on.r), mix(at(ivec3(low.r, high.g, low.b)), at(ivec3(high.rg, low.b)), on.r), on.g);
	vec3 far = mix(mix(at(ivec3(low.rg, high.b)), at(ivec3(high.r, low.g, high.b)), on.r), mix(at(ivec3(low.r, high.gb)), at(high), on.r), on.g);
	COLOR = vec4(mix(near, far, on.b), 1.0);
}
