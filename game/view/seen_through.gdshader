shader_type spatial;
render_mode unshaded;

// The walls between me and the room I'm in. They're drawn on their own and laid faintly over the finished picture, so they're smooth
// instead of dotted. See PixelScreen. There's no shadow on them, only which way they face.
uniform vec3 towards_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun = vec3(0.8);
uniform vec3 sky = vec3(0.4);
#include "night.gdshaderinc"
varying vec3 facing;
varying vec3 spot;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	facing = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(facing);
	vec3 light = sky + sun * max(dot(way, towards_sun), 0.0);
	// The light only tints it. If it got dark with everything else, it'd be gone by the evening.
	float most = max(max(light.r, max(light.g, light.b)), 0.01);
	// Paler than it was, and its tops and posts are the palest, or it'd be lost against the floor behind it.
	float pale = smoothstep(0.35, 0.75, dot(COLOR.rgb, vec3(0.3, 0.6, 0.1))) * 0.6 + step(0.5, way.y) * 0.8;
	ALBEDO = mix(COLOR.rgb, vec3(1.0), clamp(0.12 + pale, 0.0, 1.0)) * mix(vec3(1.0), light / most, 0.5) * mix(0.72, 0.85, clamp(most, 0.0, 1.0));
	// Lamps nearby light it too. The sky's light that's given back under a roof isn't added, as it was never taken from this.
	ALBEDO += ALBEDO * lamplight(spot, FRAGCOORD.xy + ground_scroll);
}
