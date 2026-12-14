shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, depth_draw_opaque;

// A pale edge around what my tool would hit: the same shape a little bigger, with only its far side drawn.
uniform vec3 color : source_color = vec3(1.0, 0.95, 0.77);
uniform float thick = 0.07;

void vertex() {
	VERTEX += NORMAL * thick;
}

void fragment() {
	ALBEDO = color;
}
