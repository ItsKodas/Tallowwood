shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// In the dark of the mine, a faint line a pixel wide round everyone, so nobody's ever lost sight of. It goes over the finished
// picture, like outline.gdshader: a pixel next to one that's on someone, and further back than it, is on the line. PixelScreen shows
// it only underground.
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
const int MOST = 10;
// Where everyone stands, and how strong their line is.
uniform vec4 people[MOST];
uniform int count = 0;
// More than a sixteenth, or it'd be lost: the finished picture has 16 steps to a colour. See finish.gdshaderinc.
uniform vec3 color : source_color = vec3(0.36, 0.31, 0.5);
// How far from their middle someone still is, and from what height, so the floor they stand on is never them.
const float WIDE = 0.5;
// This near their middle it's them for certain, so an arm in front of them has no line round it.
const float SURELY = 0.27;
const float LOW = 0.05;
const float HIGH = 1.75;
const float STEP_BACK = 0.12;
// Where a lamp's on someone they can be seen without it, so it goes: from this bright to this bright.
const float LIT_FROM = 0.16;
const float LIT_TO = 0.4;

void vertex() {
	// Off the very edge of what the camera sees, as rainfall.gdshader is.
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

vec3 seen_at(vec2 uv, mat4 from_screen) {
	vec4 seen = from_screen * vec4(uv * 2.0 - 1.0, texture(depths, uv).x * 2.0 - 1.0, 1.0);
	return seen.xyz / seen.w;
}

float on_someone(vec3 seen, float wide, mat4 to_world) {
	vec3 spot = (to_world * vec4(seen, 1.0)).xyz;
	float much = 0.0;
	if (spot.y > LOW && spot.y < HIGH) {
		for (int i = 0; i < count; i++) {
			if (distance(spot.xz, people[i].xz) < wide) {
				much = max(much, people[i].w);
			}
		}
	}
	return much;
}

void fragment() {
	vec2 pixel = 1.0 / VIEWPORT_SIZE;
	vec3 here = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float line = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 off = i == 0 ? vec2(pixel.x, 0.0) : i == 1 ? vec2(-pixel.x, 0.0) : i == 2 ? vec2(0.0, pixel.y) : vec2(0.0, -pixel.y);
		vec3 beside = seen_at(SCREEN_UV + off, INV_PROJECTION_MATRIX);
		if (beside.z - here.z > STEP_BACK) {
			vec3 there = max(textureLod(picture, SCREEN_UV + off, 0.0).rgb, textureLod(picture, SCREEN_UV, 0.0).rgb);
			line = max(line, on_someone(beside, WIDE, INV_VIEW_MATRIX) * (1.0 - smoothstep(LIT_FROM, LIT_TO, max(there.r, max(there.g, there.b)))));
		}
	}
	if (line <= 0.0 || on_someone(here, SURELY, INV_VIEW_MATRIX) > 0.0) {
		discard;
	}
	ALBEDO = color;
	ALPHA = line;
}
