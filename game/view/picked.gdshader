shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, depth_draw_opaque;

// A pale edge around what my tool would hit: the same shape a little bigger, with only its far side drawn. Treetops that
// have gone thin don't get one, or it would show through all over them.
#include "thin.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.95, 0.77);
uniform float thick = 0.09;

varying flat float covers;

void vertex() {
	VERTEX += NORMAL * thick;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	covers = covering(MODEL_MATRIX[3].xyz);
}

void fragment() {
	if (covers > 0.1 && is_leaf(COLOR.rgb)) {
		discard;
	}
	ALBEDO = color;
}
