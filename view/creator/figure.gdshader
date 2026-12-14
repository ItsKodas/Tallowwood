shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// People up close. Colors come out much nearer to how they were written than on the land's blocks, or skin and hair
// would all turn red.
uniform float depth = 1.2;
uniform float lift = 0.05;

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(depth));
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * lift;
}
