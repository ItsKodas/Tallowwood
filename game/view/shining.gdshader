shader_type spatial;
render_mode unshaded;

// What shines by itself, whatever the light. In the dark of the mine it's let down, so a mark isn't the brightest thing there.
#include "underground.gdshaderinc"
const float LEFT = 0.35;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(1.0, LEFT, dark_for(CAMERA_VISIBLE_LAYERS));
}
