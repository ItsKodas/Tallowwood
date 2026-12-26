shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// A streak of wind: a line about a pixel wide that runs along its path and is gone. UV.x is how far along it is, UV.y which side,
// and NORMAL which way it runs.
#include "to_camera.gdshaderinc"
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
instance uniform float into = 0.0;
const float HALF_WIDE = 0.03;

varying float along;
varying vec3 spot;

void vertex() {
	along = UV.x;
	vec3 way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 side = cross(way, to_camera);
	VERTEX += (length(side) > 0.05 ? normalize(side) : vec3(0.0, 1.0, 0.0)) * mat3(MODEL_MATRIX) * UV.y * HALF_WIDE;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (is_indoors(spot) || is_cut_away(spot, FRAGCOORD.xy)) {
		discard;
	}
	float front = into * 1.5;
	float seen = smoothstep(front - 0.5, front - 0.12, along) * step(along, front);
	ALBEDO = vec3(1.0, 0.95, 0.82);
	ALPHA = seen * 0.42 * (1.0 - smoothstep(0.8, 1.0, into));
}
