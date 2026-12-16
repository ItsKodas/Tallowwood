shader_type spatial;
render_mode unshaded;

// Whatever's in front of a see-through wall. walls_over.gdshader leaves this color out.
void fragment() {
	ALBEDO = vec3(1.0, 0.0, 1.0);
}
