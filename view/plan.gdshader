shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;

// Something that's only planned: pale, and every other dot see-through, so the land shows behind it.
#include "cutaway.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.72, 0.86, 1.0);
uniform float amount = 0.62;

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	COLOR.rgb = mix(pow(COLOR.rgb, vec3(2.2)), tint, amount);
}

void fragment() {
	ivec2 dot = ivec2(FRAGCOORD.xy);
	if ((dot.x + dot.y) % 2 == 0 || is_cut_away(spot, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * 0.35;
}
