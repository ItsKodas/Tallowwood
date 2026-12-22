// Colored blocks. A vertex color with no alpha is a lamp or a window, lit by how dark it is outside.
#include "underground.gdshaderinc"
uniform float lamps = 0.0;
// Nothing people use is ever quite black, however dark it gets, but in the mine.
uniform float lift = 0.13;

// A small floor of light that comes up as the night gets dark, for people and what they work on.
global uniform float night_floor;
uniform float lifts_at_night = 0.0;

// dark is how dark the mine is, from dark_for(). Down there lamps are lit whatever the hour.
vec3 shine(vec4 color, float dark) {
	return color.rgb * (lift * (1.0 - dark) + (1.0 - color.a) * max(lamps, dark) * 1.4 + night_floor * lifts_at_night);
}
