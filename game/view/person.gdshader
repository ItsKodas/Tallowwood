shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// For people, and what's in their hands. They never go thin.
#include "block.gdshaderinc"
#include "people.gdshaderinc"
// How much deeper colors come out than they were written.
uniform float depth = 2.2;
// Daylight in the room I'm in. See cutaway.gdshaderinc.
uniform vec3 bounce = vec3(0.0);
// Each person's own colours. Their shared shapes say how much of each every corner takes; see PersonLook. Nothing else
// carries those shares, so tools and what's in their hands come out as they're made.
instance uniform vec3 skin = vec3(0.0);
instance uniform vec3 shirt = vec3(0.0);
instance uniform vec3 pants = vec3(0.0);
instance uniform vec3 hair = vec3(0.0);
#include "sunglow.gdshaderinc"
#include "night.gdshaderinc"
varying vec3 spot;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb + UV.x * skin + UV.y * shirt + UV2.x * pants + UV2.y * hair, vec3(depth));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR, dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * (bounce + sunglow(spot)) + ALBEDO * night_light(spot, vec3(0.0), FRAGCOORD.xy + ground_scroll);
}
