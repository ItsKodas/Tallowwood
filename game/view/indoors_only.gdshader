shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// While I'm inside a building, the land around it is black, apart from what I can see out of the windows and any open door.
// inside has a white pixel for every tile of the building, and outlook is how far I can see each way round: see Outlook.
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D inside : filter_nearest, repeat_disable, hint_default_white;
#include "outlook.gdshaderinc"
// How far indoors I am, from 0 to 1.
uniform float shut = 0.0;
// The walls stand this far over the edge, and the ground at the foot of them shows this far out.
const float WALLS = 0.19;
const float FOOT = 0.1;

// Everyone who's in sight, all of them down to their feet, and how far round each.
uniform vec2 people[16];
uniform int how_many = 0;
const float ROUND_THEM = 0.45;
const float FEET = 0.05;

bool is_someone(vec3 at) {
	for (int i = 0; i < how_many; i++) {
		if (at.y > FEET && distance(at.xz, people[i]) < ROUND_THEM) {
			return true;
		}
	}
	return false;
}

bool is_tile(vec2 at) {
	ivec2 cell = ivec2(floor(at));
	return all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, textureSize(inside, 0))) && texelFetch(inside, cell, 0).r > 0.5;
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).x * 2.0 - 1.0, 1.0);
	vec3 spot = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec2 at = spot.xz;
	float edge = spot.y < 0.03 ? FOOT : WALLS;
	float light = 1.0;
	if (!is_tile(at + vec2(edge)) && !is_tile(at - vec2(edge)) && !is_tile(at + vec2(edge, -edge)) && !is_tile(at + vec2(-edge, edge)) && !is_someone(spot)) {
		light = mix(1.0, seen_from_here(at), shut);
	}
	ALBEDO = vec3(light);
}
