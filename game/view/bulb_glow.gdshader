shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// The soft glow round every bulb on a string, in the bulb's own colour, always facing the camera. Each is faint and wider
// than the gap to the next bulb, so side by side they merge into one smooth band along the string. Things in front hide it.
// Each glow is one of a MultiMesh's instances, whose colour is the bulb's and whose alpha is when it twinkles. See
// StringsLook.
#include "twinkle.gdshaderinc"

// How strongly they glow: less at dusk than in the dark.
uniform float bright = 1.0;
uniform bool twinkles = false;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float left = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = left * left * COLOR.rgb * bright * (twinkles ? twinkle(COLOR.a, land_clock) : 1.0);
}
