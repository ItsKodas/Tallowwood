shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
stencil_mode write, compare_always, 0;

// Like block.gdshader, for trees and bushes. Leaves between me and the camera are left out, so I can always see myself.
uniform float lamps = 0.0;
uniform float lift = 0.13;
uniform vec3 me = vec3(0.0, -1000.0, 0.0);
uniform float hole = 1.7;

// Straight at the camera, which never turns. The same as Iso.camera_basis().z.
const vec3 TOWARDS = vec3(0.6123724, 0.5, -0.6123724);
// Anything lower can't hide me.
const float LOWEST = 1.0;

varying vec3 place;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 from_me = place - me;
	float nearer = dot(from_me, TOWARDS);
	// Trunks stay, however close, so there's always something to see being cut. They're the only part that's redder than
	// it's green without being yellow.
	bool is_leaf = COLOR.g > COLOR.r * 0.98 || COLOR.b < COLOR.g * 0.4;
	if (!IN_SHADOW_PASS && is_leaf && place.y > LOWEST && nearer > 0.3 && length(from_me - TOWARDS * nearer) < hole) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * (lift + (1.0 - COLOR.a) * lamps * 1.4);
}
