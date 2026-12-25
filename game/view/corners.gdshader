shader_type spatial;
render_mode unshaded, shadows_disabled;
// So the edge round what takes the food I'm holding (serve_edge.gdshader) stays off them.
stencil_mode write, compare_always, 1;

// The corner marks round a tile, a build or a box. The mark's stretched to go round it, and this puts the corners back to
// one size, so round a big box they're no fatter than round a tile. Round anything smaller than a tile they shrink with it.
uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	vec2 corner = sign(VERTEX.xz) * 0.5;
	vec2 across = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX.xz = corner + (VERTEX.xz - corner) / max(across, vec2(1.0));
}

void fragment() {
	ALBEDO = tint.rgb;
}
