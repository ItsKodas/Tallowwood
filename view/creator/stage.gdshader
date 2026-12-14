shader_type canvas_item;

// Whoever is being dressed, in the game's few colors with a dark line around them.
#include "../finish.gdshaderinc"
uniform vec4 line : source_color = vec4(0.09, 0.075, 0.12, 1.0);

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	ivec2 at = ivec2(floor(UV * vec2(size)));
	vec4 seen = texelFetch(TEXTURE, at, 0);
	if (seen.a > 0.5) {
		COLOR = vec4(finished(seen.rgb, vec2(at)), 1.0);
	} else {
		float near = 0.0;
		near = max(near, texelFetch(TEXTURE, clamp(at + ivec2(1, 0), ivec2(0), size - 1), 0).a);
		near = max(near, texelFetch(TEXTURE, clamp(at - ivec2(1, 0), ivec2(0), size - 1), 0).a);
		near = max(near, texelFetch(TEXTURE, clamp(at + ivec2(0, 1), ivec2(0), size - 1), 0).a);
		near = max(near, texelFetch(TEXTURE, clamp(at - ivec2(0, 1), ivec2(0), size - 1), 0).a);
		COLOR = vec4(line.rgb, step(0.5, near));
	}
}
