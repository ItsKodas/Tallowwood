shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// For people, and what's in their hands. They never go thin.
#include "block.gdshaderinc"
#include "people.gdshaderinc"
// How much deeper colors come out than they were written.
uniform float depth = 2.2;
// Daylight in the room I'm in. See cutaway.gdshaderinc.
uniform vec3 bounce = vec3(0.0);
#include "sunglow.gdshaderinc"
#include "night.gdshaderinc"
varying vec3 spot;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(depth));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR) + ALBEDO * (bounce + sunglow(spot)) + ALBEDO * (lamplight(spot, FRAGCOORD.xy + ground_scroll) + night_back(spot));
}
