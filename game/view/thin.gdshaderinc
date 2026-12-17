// Whatever completely hides someone goes thin around them: gone in front of them, then less and less further out. A tree
// that hides them thins out all over as well. view/hiding.gd says who's hidden.
const int MOST = 10;
// The middle of each of them, and how hidden they are, from 0 to 1.
uniform vec4 hidden[MOST];
uniform int hidden_count = 0;
// For a tree: how high the middles of its lowest and highest leaves are, and how far out from the trunk they go.
uniform float low = 0.0;
uniform float high = 0.0;
uniform float wide = 0.0;

#include "to_camera.gdshaderinc"
// How far from the middle of them it's all gone, and where it's all there again.
const float CLEAR = 0.75;
const float WHOLE = 2.3;
// How much of the rest of the tree goes.
const float TREE_SHARE = 0.5;
// Trunks never go altogether, so there's always something to see being cut.
const float TRUNK_SHARE = 0.8;

// How much of whatever is here goes, from 0 to 1. Its foot stays, so it's plain that something's there.
float gone_around(vec3 spot) {
	float out_of = 0.0;
	for (int i = 0; i < hidden_count; i++) {
		vec3 from_them = spot - hidden[i].xyz;
		float nearer = dot(from_them, to_camera);
		float far = length(from_them - to_camera * nearer);
		out_of = max(out_of, hidden[i].w * smoothstep(0.2, 0.5, nearer) * (1.0 - smoothstep(CLEAR, WHOLE, far)));
	}
	return out_of * smoothstep(0.12, 0.4, spot.y);
}

// How much of the whole top of a tree standing here goes.
float gone_from_tree(vec3 foot) {
	float out_of = 0.0;
	if (wide > 0.0) {
		for (int i = 0; i < hidden_count; i++) {
			vec3 from_them = foot - hidden[i].xyz;
			vec3 across = from_them - to_camera * dot(from_them, to_camera);
			vec3 rise = vec3(0.0, 1.0, 0.0) - to_camera * to_camera.y;
			// Looking straight down nothing rises towards the camera, and 0 / 0 would blank the tree.
			float at = clamp(-dot(across, rise) / max(dot(rise, rise), 0.0001), low, high);
			float covers = (1.0 - smoothstep(wide * 0.58, wide, length(across + rise * at))) * smoothstep(0.0, 0.5, dot(from_them, to_camera));
			out_of = max(out_of, hidden[i].w * covers * TREE_SHARE);
		}
	}
	return out_of;
}

// How much of this part of a tree goes. Trunks are the only part that's redder than it's green without being yellow, and they
// only go right around someone. all_over is from gone_from_tree().
float gone_here(vec3 color, vec3 spot, float all_over) {
	bool is_leaf = color.g > color.r * 0.98 || color.b < color.g * 0.4;
	return is_leaf ? max(gone_around(spot), all_over) : gone_around(spot) * TRUNK_SHARE;
}

// Where the pattern starts. It's the same for everything and stuck to the ground, so it doesn't crawl when the camera moves,
// and the gaps in one thing line up with the gaps in the next.
vec2 pattern_start(mat4 to_screen, vec2 screen) {
	vec4 middle = to_screen * vec4(0.0, 0.0, 0.0, 1.0);
	return round((middle.xy / middle.w * 0.5 + 0.5) * screen);
}

// Whether this pixel of the pattern is one of those left out.
bool is_gone(vec2 pixel, float share) {
	const mat4 ORDER = mat4(vec4(0.0, 8.0, 2.0, 10.0), vec4(12.0, 4.0, 14.0, 6.0), vec4(3.0, 11.0, 1.0, 9.0), vec4(15.0, 7.0, 13.0, 5.0));
	ivec2 cell = ivec2(mod(pixel, 4.0));
	return (ORDER[cell.x][cell.y] + 0.5) / 16.0 < share;
}
