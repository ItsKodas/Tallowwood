shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled, depth_draw_never;

// Leaves on the wind.
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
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
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = ALBEDO * 0.2 + ALBEDO * night_light(spot, vec3(0.0), FRAGCOORD.xy + ground_scroll);
}
