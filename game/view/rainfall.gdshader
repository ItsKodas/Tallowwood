shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// Slanting streaks, a pixel wide, and splashes where they land, over the whole picture. Light rain has fewer streaks, not fainter
// ones, or the game's few colors would lose them. It's drawn over the world after everything else in it, so it can tell what's
// under each pixel: indoors, none falls on the room I'm in, but it still falls on everything outside, even what's in front.
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
// room, shut, ROOM_HIGH, ROOM_WALLS and is_by_room(). PixelScreen.keep_rain_out() sets the room and shut.
#include "cutaway.gdshaderinc"
// Seconds, like TIME, but it stops while the game's paused. See Main._hold_still.
global uniform float land_clock;
uniform vec2 scrolled;
uniform float strength = 0.0;
// How many streaks fall, from 0 to 1.
uniform float density = 1.0;

const vec3 RAIN = vec3(0.75, 0.85, 0.92);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec2 at = floor(SCREEN_UV * VIEWPORT_SIZE) + floor(vec2(scrolled.x, -scrolled.y));
	float alpha = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		float depth = float(layer);
		float column = floor(at.x + at.y * 0.25 + depth * 37.0);
		float speed = 260.0 + 90.0 * hash(vec2(column, depth));
		float along = at.y - land_clock * speed + hash(vec2(column, depth + 5.0)) * 500.0;
		float streak = floor(along / 64.0);
		if (hash(vec2(column, streak + depth * 91.0)) > 1.0 - 0.1 * density && fract(along / 64.0) > 0.86 - 0.04 * depth) {
			alpha = 0.5 - 0.15 * depth;
		}
	}
	vec2 drop = floor(at / vec2(9.0, 6.0));
	float beat = floor(land_clock * 7.0 + hash(drop) * 20.0);
	vec2 inside = mod(at, vec2(9.0, 6.0));
	if (hash(drop + beat) > 1.0 - 0.07 * density && inside.y == 3.0 && (inside.x == 3.0 || inside.x == 5.0)) {
		alpha = 0.55;
	}
	float rain = alpha * strength;
	if (rain > 0.0 && shut > 0.0) {
		vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).x * 2.0 - 1.0, 1.0);
		vec3 spot = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
		if (spot.y < ROOM_HIGH + 0.1 && is_by_room(spot.xz, ROOM_WALLS)) {
			rain *= 1.0 - shut;
		}
	}
	if (rain <= 0.0) {
		discard;
	}
	// The same color as when it was laid over the finished picture: 3D colors are made lighter on the way out.
	ALBEDO = pow(RAIN, vec3(2.2));
	ALPHA = rain;
}
