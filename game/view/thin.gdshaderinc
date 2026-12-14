// Treetops that cover me go thin, all of each one together, so there's never an edge cut through the leaves.
uniform vec3 me = vec3(0.0, -1000.0, 0.0);
// How high the middles of the lowest and highest leaves are, and how far from the trunk they can still cover me.
uniform float low = 3.4;
uniform float high = 4.3;
uniform float wide = 1.9;

// Straight at the camera, which never turns. The same as Iso.camera_basis().z.
const vec3 TOWARDS = vec3(0.6123724, 0.5, -0.6123724);
// One pixel in four is left at the thinnest, which makes an even pattern.
const float THINNEST = 0.75;

// How much the top of a tree standing here covers me, as seen on the screen: 0 for not at all, up to 1.
float covering(vec3 foot) {
	vec3 from_me = foot - me;
	vec3 across = from_me - TOWARDS * dot(from_me, TOWARDS);
	vec3 rise = vec3(0.0, 1.0, 0.0) - TOWARDS * TOWARDS.y;
	float at = clamp(-dot(across, rise) / dot(rise, rise), low, high);
	return (1.0 - smoothstep(wide * 0.58, wide, length(across + rise * at))) * smoothstep(0.0, 0.5, dot(from_me, TOWARDS));
}

// Trunks stay, so there's always something to see being cut. They're the only part that's redder than it's green without
// being yellow.
bool is_leaf(vec3 color) {
	return color.g > color.r * 0.98 || color.b < color.g * 0.4;
}

// Whether this pixel of the pattern is one of those left out.
bool is_gone(vec2 pixel, float covers) {
	const mat4 ORDER = mat4(vec4(0.0, 8.0, 2.0, 10.0), vec4(12.0, 4.0, 14.0, 6.0), vec4(3.0, 11.0, 1.0, 9.0), vec4(15.0, 7.0, 13.0, 5.0));
	ivec2 cell = ivec2(mod(pixel, 4.0));
	return (ORDER[cell.x][cell.y] + 0.5) / 16.0 < covers * THINNEST;
}
