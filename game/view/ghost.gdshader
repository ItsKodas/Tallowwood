shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Something about to be placed: its own colors, a little paler, or red where it can't go.
uniform vec3 tint : source_color = vec3(1.0);
uniform float amount = 0.15;

void vertex() {
	COLOR.rgb = mix(pow(COLOR.rgb, vec3(2.2)), tint, amount);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * 0.3;
}
