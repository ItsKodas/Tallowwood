shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// The rain while I'm indoors: see rain_flat.gdshader for outdoors. It's drawn over the world after everything else in it, so it can tell
// what's under each pixel: none falls on the room I'm in, but it still falls on everything outside, even what's in front.
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
// room, shut, ROOM_HIGH, ROOM_WALLS and is_by_room(). PixelScreen.keep_rain_out() sets the room and shut.
#include "cutaway.gdshaderinc"
#include "rain_streaks.gdshaderinc"
// In first person I'm in the room and look out of it, so its ceiling's dry too.
uniform bool looks_out = false;

void vertex() {
	// Halfway into what the camera sees, not on the very edge of it, where a graphics card could cut it off.
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

void fragment() {
	float rain = rain_at(SCREEN_UV * VIEWPORT_SIZE);
	if (rain > 0.0 && shut > 0.0) {
		vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).x * 2.0 - 1.0, 1.0);
		vec3 spot = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
		if ((looks_out || spot.y < ROOM_HIGH + 0.1) && is_by_room(spot.xz, ROOM_WALLS)) {
			rain *= 1.0 - shut;
		}
	}
	if (rain <= 0.0) {
		discard;
	}
	ALBEDO = RAIN;
	ALPHA = rain;
}
