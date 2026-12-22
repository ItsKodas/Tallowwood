shader_type spatial;
render_mode unshaded, shadows_disabled;

// The corners round what I mean to dig (see DigLook). They only show as well as the rock behind them does, or they'd float in the black.
#include "res://view/night.gdshaderinc"

uniform vec4 paint : source_color = vec4(1.0);
// How much light shows them in full, and how little hides them.
const float FULL = 0.30;
const float NONE = 0.03;

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float shows = 1.0;
	if (underground > 0.0) {
		vec3 light = lamps_underground(spot, vec3(0.0), vec2(0.0), FRAGCOORD.xy + ground_scroll, true);
		shows = smoothstep(NONE, FULL, max(light.r, max(light.g, light.b)));
	}
	if (shows <= 0.01) {
		discard;
	}
	ALBEDO = paint.rgb * mix(0.35, 1.0, shows);
}
