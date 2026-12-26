shader_type spatial;
render_mode unshaded;

// Whatever's in front of a see-through wall. walls_over.gdshader leaves this color out. A tree's moves in the wind as the tree does.
#include "wind.gdshaderinc"
uniform float tall = 0.0;

void vertex() {
	VERTEX = blown(VERTEX, MODEL_MATRIX, UV.x, tall, 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0, 0.0, 1.0);
}
