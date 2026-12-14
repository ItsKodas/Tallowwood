shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never, shadows_disabled;

// Like block.gdshader, for grass, wires and bulbs: too thin to have a dark line drawn around them.
uniform float lamps = 0.0;
// Nothing people use is ever quite black, however dark it gets.
uniform float lift = 0.13;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = 1.0;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * (lift + (1.0 - COLOR.a) * lamps * 1.4);
}
