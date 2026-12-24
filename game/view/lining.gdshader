shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// What's up under a roof, seen from in the room: only in first person. It's lit as the room is.
#include "block.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"

varying vec3 spot;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = shine(COLOR, dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * bounced(spot) + ALBEDO * night_light(in_room(spot), faces(NORMAL, INV_VIEW_MATRIX), FRAGCOORD.xy + ground_scroll);
}
