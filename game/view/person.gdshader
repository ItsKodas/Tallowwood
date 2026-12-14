shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// For people, and what's in their hands. They never go thin.
#include "block.gdshaderinc"

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR);
}
