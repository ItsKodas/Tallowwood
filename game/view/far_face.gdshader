shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;

// The eyes, brows and mouth of someone out on the land. See FarFace. Every one is a few whole pixels, so it's as sharp as if it
// was drawn right on the picture. They're put on the nearest pixel together, or they'd jiggle about while someone walks.
#include "block.gdshaderinc"
#include "people.gdshaderinc"
uniform vec3 middle;
// How many dots one of the game's small pixels is across: 1, or more with the chunky pixels off. See PixelScreen.is_chunky.
global uniform float dots_across;
// Daylight in the room I'm in. See cutaway.gdshaderinc.
uniform vec3 bounce = vec3(0.0);
#include "sunglow.gdshaderinc"
#include "night.gdshaderinc"
varying flat vec3 glow;
varying vec3 spot;
// How wide a face is, and how many pixels of that each drawing starts from.
uniform float face_width = 0.25;
uniform vec4 starts = vec4(0.0, 4.3, 7.2, 11.5);
// Turned further away than this and it can't be seen.
const float SEEN = 0.1;
// Far enough out that a fringe or a brim never covers a bit of an eye one moment and not the next.
const float STANDS_OUT = 0.16;
// Seen from above, eyes come out lower on the front of a face than on the side of one. They're drawn to suit the front, so from
// the side they go down this much, or they'd be up in the fringe.
uniform float side_on = 0.05;
// They stay a pixel back from the front edge, or this much if a pixel's more, so they never hang off it. Part way round, the
// cheek on the far side is the edge, so they go forward by this much of how far round they still have to go. Less from far off, where a pixel's a lot.
const float BEHIND_EDGE = 0.035;
const vec4 TO_CHEEK = vec4(0.0, 0.02, 0.05, 0.1);

// How far round an eye has to be on this side before it looks to the front. See FarFace.OUTWARDS.
const float LOOKS_FROM = 0.3;

void vertex() {
	// How many pixels a unit is. Up is down on some of what it draws to.
	vec2 each = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE * 0.5;
	// In first person things are bigger the nearer they are. Up close, or with small dots, each of the drawing's has to be more than one.
	float dot_size = 1.0;
	bool is_first_person = PROJECTION_MATRIX[2][3] != 0.0;
	if (is_first_person) {
		each /= max(-(MODELVIEW_MATRIX * vec4(middle, 1.0)).z, 0.05);
	}
	if (is_first_person || dots_across > 1.0) {
		dot_size = face_width * abs(each.x) / 14.0;
		// With small dots it's as big as the head whatever size that is. With the game's own, each is still whole.
		dot_size = max(dots_across > 1.0 ? dot_size : round(dot_size), 1.0);
	}
	float wide = face_width * each.x;
	float drawing = wide >= starts.w ? 3.0 : wide >= starts.z ? 2.0 : wide >= starts.y ? 1.0 : 0.0;
	float to_front = abs((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).z) / length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	float to_side = 1.0 - clamp(to_front / 0.8, 0.0, 1.0);
	if (abs(UV2.y - 0.5) > 0.1) {
		VERTEX.yz -= vec2(side_on, min(1.0 / each.x, BEHIND_EDGE) - TO_CHEEK[int(drawing)] * to_front) * smoothstep(0.1, 0.8, to_side);
	}
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 here = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 centre = MODELVIEW_MATRIX * vec4(middle, 1.0);
	vec4 at = PROJECTION_MATRIX * centre;
	vec2 pixel = floor((at.xy / at.w * 0.5 + 0.5) * VIEWPORT_SIZE) + round((here.xy - centre.xy) * each);
	// Everything gets narrower as it turns away, towards the nose.
	float much = clamp(view_normal.z / 0.7, 0.0, 1.0);
	vec2 corner = vec2(round(mix(UV2.y, UV.x, much)), UV.y);
	if (abs(UV2.y - 0.5) > 0.1 && UV2.x > 0.5) {
		float on_this_side = (UV2.y > 0.5 ? -1.0 : 1.0) * normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz).z;
		bool is_swapped = fract(UV2.x) > 0.02 && on_this_side > LOOKS_FROM;
		float dark = is_swapped ? 0.5 : 1.5;
		// Eyes get narrower from both sides towards the second pixel out from the nose, which is the dark one.
		float from_nose = UV2.y > 0.5 ? 1.0 - UV.x : UV.x;
		from_nose = (is_swapped ? 2.0 - from_nose : from_nose) - dark;
		float squeezed = floor(abs(from_nose) * much + 0.5 + 0.001 * step(abs(from_nose), 0.6)) + 0.5;
		from_nose = dark + sign(from_nose) * max(min(squeezed, abs(from_nose)), 0.5);
		corner.x = UV2.y > 0.5 ? 1.0 - from_nose : from_nose;
	}
	vec4 deep = PROJECTION_MATRIX * vec4(here.xy, here.z + STANDS_OUT, 1.0);
	POSITION = vec4(((pixel + corner * dot_size * sign(each)) / VIEWPORT_SIZE * 2.0 - 1.0) * deep.w, deep.zw);
	if (abs(UV2.x - drawing) > 0.1 || view_normal.z < SEEN) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
	COLOR.rgb = pow(COLOR.rgb, vec3(1.2));
	glow = sunglow((MODEL_MATRIX * vec4(middle, 1.0)).xyz);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Lit the same whichever way it faces.
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR, dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * (bounce + glow) + ALBEDO * night_light(spot, vec3(0.0), FRAGCOORD.xy + ground_scroll);
}
