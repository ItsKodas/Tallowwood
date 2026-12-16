// Colored blocks. A vertex color with no alpha is a lamp or a window, lit by how dark it is outside.
uniform float lamps = 0.0;
// Nothing people use is ever quite black, however dark it gets.
uniform float lift = 0.13;

// A small floor of light that comes up as the night gets dark, for people and what they work on.
global uniform float night_floor;
uniform float lifts_at_night = 0.0;

vec3 shine(vec4 color) {
	return color.rgb * (lift + (1.0 - color.a) * lamps * 1.4 + night_floor * lifts_at_night);
}
