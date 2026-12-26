shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, depth_draw_opaque;

// A pale edge around what my tool would hit: the same shape a little bigger, with only its far side drawn. Wherever that
// has gone thin there's no edge, or it would show through all over.
#include "thin.gdshaderinc"
#include "indoors.gdshaderinc"
#include "wind.gdshaderinc"
// As the thing itself has it, so its edge moves with it.
uniform float tall = 0.0;

uniform vec3 color : source_color = vec3(1.0, 0.95, 0.77);
uniform float thick = 0.09;

varying vec3 spot;
varying flat float all_over;

void vertex() {
	VERTEX = blown(VERTEX, MODEL_MATRIX, UV.x, tall, 1.0) + NORMAL * thick;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	all_over = gone_from_tree(MODEL_MATRIX[3].xyz);
}

void fragment() {
	if (is_indoors(spot) || hidden_count > 0 && gone_here(COLOR.rgb, spot, all_over) > 0.1) {
		discard;
	}
	ALBEDO = color;
}
