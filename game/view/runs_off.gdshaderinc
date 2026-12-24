// How hard it's raining, for the rain that runs off roofs: down them in roof.gdshader, and off them in roof_water.gdshader.
// Blocks.rain_on_roofs() sets both.
uniform float wet = 0.0;
uniform float heavy = 0.0;

// From 0 to 1 for a pair of whole numbers, the same on every graphics card, as in rain_streaks.gdshaderinc.
float chance(vec2 p) {
	uvec2 at = uvec2(ivec2(p));
	uint mixed = (at.x * 1597334673u) ^ (at.y * 3812015801u);
	mixed = (mixed ^ (mixed >> 15u)) * 2246822519u;
	mixed = (mixed ^ (mixed >> 13u)) * 3266489917u;
	return float((mixed ^ (mixed >> 16u)) >> 8u) / 16777216.0;
}
