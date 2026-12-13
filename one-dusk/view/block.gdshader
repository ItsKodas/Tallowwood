shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Colored blocks. A vertex color with no alpha is a lamp or a window, lit by how dark it is outside.
uniform float lamps = 0.0;
// Nothing people use is ever quite black, however dark it gets.
uniform float lift = 0.13;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * (lift + (1.0 - COLOR.a) * lamps * 1.4);
}
