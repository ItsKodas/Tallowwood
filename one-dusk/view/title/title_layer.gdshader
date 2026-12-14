shader_type canvas_item;

// One layer of the title screen: a picture of small pixels, blown up with sharp edges and turned into the game's few
// colors. It can slide past forever, one pixel of the window at a time, and its pattern slides with it.
#include "../finish.gdshaderinc"
uniform float each = 3.0; // how many pixels of the window one small pixel is across
uniform vec2 cells = vec2(427.0, 240.0); // how many small pixels of it are showing
uniform float gone = 0.0; // how far it has slid, in pixels of the window
uniform float pattern_gone = 0.0; // how far what's in the picture has slid by itself, in small pixels
uniform vec3 haze : source_color = vec3(1.0);
uniform float haze_at_top = 0.0;
uniform float haze_at_bottom = 0.0;

void fragment() {
	vec2 at = floor((floor(UV * cells * each) + vec2(gone, 0.0)) / each);
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec4 seen = textureLod(TEXTURE, (vec2(mod(at.x, size.x), at.y) + 0.5) / size, 0.0);
	vec3 color = mix(seen.rgb, haze, mix(haze_at_top, haze_at_bottom, at.y / size.y));
	COLOR = vec4(finished(color, at + vec2(floor(pattern_gone), 0.0)), step(0.5, seen.a));
}
