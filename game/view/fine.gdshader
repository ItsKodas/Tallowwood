shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never, shadows_disabled;

// Like block.gdshader, for grass, wires and bulbs: too thin to have a dark line drawn around them.
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
uniform float lamps = 0.0;
// Nothing people use is ever quite black, however dark it gets.
uniform float lift = 0.13;

varying vec3 spot;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (is_indoors(spot) || is_cut_away(spot, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ALPHA = 1.0;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * (lift + (1.0 - COLOR.a) * lamps * 1.4) + ALBEDO * (lamplight(spot, FRAGCOORD.xy + ground_scroll) + night_back(spot));
}
