// The checkered pattern the finished picture uses between two colors, from -0.5 to 0.5. at is the small pixel, counted on
// whatever the pattern should stick to. Both finish.gdshaderinc and night.gdshaderinc need it.
#ifndef CHECKER_INCLUDED
#define CHECKER_INCLUDED
float checker(vec2 at) {
	vec2 a = mod(at, 2.0);
	vec2 b = mod(floor(at / 2.0), 2.0);
	float fine = a.x * 2.0 + a.y * 3.0 - a.x * a.y * 4.0;
	float rough = b.x * 2.0 + b.y * 3.0 - b.x * b.y * 4.0;
	return (fine * 4.0 + rough + 0.5) / 16.0 - 0.5;
}
#endif
