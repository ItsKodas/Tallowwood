shader_type canvas_item;

// Rain over the whole picture, while I'm outdoors. It's a flat layer like the finish, as one friend's PC never drew the 3D one (see
// rainfall.gdshader), which is only for indoors now, where it has to know what's under each pixel.
#include "rain_streaks.gdshaderinc"

void fragment() {
	COLOR = vec4(RAIN, rain_at(FRAGCOORD.xy));
}
