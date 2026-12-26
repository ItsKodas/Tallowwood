shader_type spatial;
render_mode unshaded, shadows_disabled;
// So the edge round what takes the food I'm holding (serve_edge.gdshader) stays off them.
stencil_mode write, compare_always, 1;

// The corner marks round a tile, a build or a box. The mark's stretched to go round it, and this puts the corners back to
// one size, so round a big box they're no fatter than round a tile. Round anything smaller than a tile they shrink with it.
// The ring for how far I can reach uses it too. What's black in the mesh is a dark edge, only there while the grass is straw.
#include "season.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 edge : source_color = vec3(0.36, 0.17, 0.16);

void vertex() {
	vec2 corner = sign(VERTEX.xz) * 0.5;
	vec2 across = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX.xz = corner + (VERTEX.xz - corner) / max(across, vec2(1.0));
	if (COLOR.r < 0.5 && !is_straw()) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = COLOR.r < 0.5 ? edge : tint.rgb;
}
