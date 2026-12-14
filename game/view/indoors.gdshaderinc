// Plants stop at the walls: whatever reaches over a floor that's walled in isn't drawn. Only plants and rocks are ever given
// the floors, so everything else draws as it always does.
uniform sampler2D floors : filter_nearest, repeat_disable, hint_default_black;

// Branches go on over the top. A little more than PieceLook.HIGH.
const float WALLS_TO = 1.95;

bool is_indoors(vec3 spot) {
	ivec2 cell = ivec2(floor(spot.xz));
	if (spot.y > WALLS_TO || any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, textureSize(floors, 0)))) {
		return false;
	}
	return texelFetch(floors, cell, 0).r > 0.5;
}
