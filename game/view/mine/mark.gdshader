shader_type spatial;
render_mode unshaded, shadows_disabled;

// The corners round what I mean to dig (see DigLook), and the glint on an old lantern's glass (see LanternLook). They only show as well as
// the rock behind them does, or they'd float in the black.
#include "res://view/night.gdshaderinc"

uniform vec4 paint : source_color = vec4(1.0);
// How far nearer the camera it's drawn than it is, in tiles, so it's over whoever's in front of it. It looks no different for that, and
// it's lit as where it really is.
uniform float over = 0.0;
// How well it shows with no light on it at all, for what has to be seen all of at once.
uniform float least = 0.0;
// How much light shows them in full, and how little hides them.
const float FULL = 0.30;
const float NONE = 0.03;

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(spot, 1.0) + vec4(0.0, 0.0, over, 0.0));
}

void fragment() {
	float shows = 1.0;
	if (underground > 0.0) {
		vec3 light = lamps_underground(spot, vec3(0.0), vec2(0.0), FRAGCOORD.xy + ground_scroll, true);
		shows = max(least, smoothstep(NONE, FULL, max(light.r, max(light.g, light.b))));
	}
	if (shows <= 0.01) {
		discard;
	}
	ALBEDO = paint.rgb * mix(0.35, 1.0, shows);
}
