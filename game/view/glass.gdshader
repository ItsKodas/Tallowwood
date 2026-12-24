shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, shadows_disabled, cull_disabled, unshaded;

// A window pane: hardly there, with a couple of streaks across it where the sky catches it. It never keeps the sun out. From outside
// it glows once there's a lamp on in the room behind it.
#include "thin.gdshaderinc"
#include "cutaway.gdshaderinc"
// What color the sky is, and how bright. Houses sets it.
uniform vec3 sky = vec3(0.6, 0.75, 0.85);
const float TINT = 0.16;
const float STREAK = 0.5;

// One dot per tile, 1 in red under a roof, and in blue how lit the room is. See Houses.
global uniform sampler2D roofed;
const vec3 GLOW = vec3(1.0, 0.66, 0.24);
const vec3 GLOW_HIGH = vec3(1.0, 0.8, 0.42);
const float GLOWS = 0.92;

varying vec3 spot;
varying vec3 out_way;
varying flat vec2 start;

vec3 room_beside(vec2 at) {
	ivec2 cell = ivec2(floor(at));
	return any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, textureSize(roofed, 0))) ? vec3(0.0) : texelFetch(roofed, cell, 0).rgb;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The pane runs along its own x, so this is straight out through it.
	out_way = normalize(MODEL_MATRIX[2].xyz);
	start = pattern_start(PROJECTION_MATRIX * VIEW_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	if (is_cut_away(spot, FRAGCOORD.xy) || hidden_count > 0 && is_gone(floor(FRAGCOORD.xy) - start, gone_around(spot))) {
		discard;
	}
	float across = fract((spot.x + spot.z) * 2.0 + spot.y * 1.3);
	float streak = step(0.3, across) * step(across, 0.48) + step(0.58, across) * step(across, 0.64);
	ALBEDO = sky;
	ALPHA = mix(TINT, STREAK, streak);
	vec3 to_eye = PROJECTION_MATRIX[2][3] != 0.0 ? CAMERA_POSITION_WORLD - spot : INV_VIEW_MATRIX[2].xyz;
	vec2 off = out_way.xz * (dot(out_way, to_eye) < 0.0 ? -0.5 : 0.5);
	float glow = room_beside(spot.xz + off).r > 0.5 ? 0.0 : room_beside(spot.xz - off).b;
	ALBEDO = mix(ALBEDO, mix(GLOW, GLOW_HIGH, max(streak, smoothstep(1.0, 1.4, spot.y))), glow);
	ALPHA = mix(ALPHA, GLOWS, glow);
}
