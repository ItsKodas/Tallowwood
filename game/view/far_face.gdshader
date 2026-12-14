shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;

// The eyes, brows and mouth of someone out on the land. See FarFace. Every one is a few whole pixels, so it's as sharp as if it
// was drawn right on the picture. They're put on the nearest pixel together, or they'd jiggle about while someone walks.
#include "block.gdshaderinc"
#include "people.gdshaderinc"
uniform vec3 middle;
// How wide a face is, and how many pixels of that each drawing starts from.
uniform float face_width = 0.25;
uniform vec4 starts = vec4(0.0, 4.3, 7.2, 11.5);
// Turned further away than this and it can't be seen.
const float SEEN = 0.1;
// Far enough out that a fringe or a brim never covers a bit of an eye one moment and not the next.
const float STANDS_OUT = 0.16;

void vertex() {
	// How many pixels a unit is. Up is down on some of what it draws to.
	vec2 each = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE * 0.5;
	float wide = face_width * each.x;
	float drawing = wide >= starts.w ? 3.0 : wide >= starts.z ? 2.0 : wide >= starts.y ? 1.0 : 0.0;
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 here = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 centre = MODELVIEW_MATRIX * vec4(middle, 1.0);
	vec4 at = PROJECTION_MATRIX * centre;
	vec2 pixel = floor((at.xy / at.w * 0.5 + 0.5) * VIEWPORT_SIZE) + round((here.xy - centre.xy) * each);
	// Everything gets narrower as it turns away, towards the nose.
	vec2 corner = vec2(round(mix(UV2.y, UV.x, clamp(view_normal.z / 0.7, 0.0, 1.0))), UV.y);
	vec4 deep = PROJECTION_MATRIX * vec4(here.xy, here.z + STANDS_OUT, 1.0);
	POSITION = vec4(((pixel + corner * sign(each)) / VIEWPORT_SIZE * 2.0 - 1.0) * deep.w, deep.zw);
	if (abs(UV2.x - drawing) > 0.1 || view_normal.z < SEEN) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
	COLOR.rgb = pow(COLOR.rgb, vec3(1.2));
	// Lit the same whichever way it faces.
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR);
}
