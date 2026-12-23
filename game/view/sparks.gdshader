shader_type spatial;
render_mode unshaded, blend_mix;

// Flames, smoke and chips, which shine by themselves. In the dark of the mine they're only lit by whatever lamps reach them, or a
// pickaxe's chips would light up in the black.
#include "night.gdshaderinc"

varying vec3 spot;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	float dark = dark_for(CAMERA_VISIBLE_LAYERS);
	if (dark > 0.0) {
		ALBEDO *= mix(vec3(1.0), min(lamplight(spot, FRAGCOORD.xy + ground_scroll), vec3(1.0)), dark);
	}
	ALPHA = COLOR.a;
}
