// Colored blocks. A vertex color with no alpha is a lamp or a window, lit by how dark it is outside.
uniform float lamps = 0.0;
// Nothing people use is ever quite black, however dark it gets.
uniform float lift = 0.13;

vec3 shine(vec4 color) {
	return color.rgb * (lift + (1.0 - color.a) * lamps * 1.4);
}
