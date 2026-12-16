// What the sun lights up as it comes in: a soft glow along each beam, and a bigger one round whatever it lands on. Houses works out
// where they go, and Blocks.cut_away() sets these.
const int MOST_BEAMS = 12;
// The last number is how strong it is.
uniform vec4 beams_from[MOST_BEAMS];
uniform vec3 beams_to[MOST_BEAMS];
uniform int beam_count = 0;
uniform vec3 beam_color = vec3(0.0);
const float BESIDE_SHARE = 0.3;
const float BESIDE_WIDE = 0.45;
const float LANDS_WIDE = 1.15;

vec3 sunglow(vec3 spot) {
	float much = 0.0;
	for (int i = 0; i < beam_count; i++) {
		vec3 way = beams_to[i] - beams_from[i].xyz;
		float share = clamp(dot(spot - beams_from[i].xyz, way) / max(dot(way, way), 0.0001), 0.0, 1.0);
		float aside = distance(spot, beams_from[i].xyz + way * share) / BESIDE_WIDE;
		float from_end = distance(spot, beams_to[i]) / LANDS_WIDE;
		much += beams_from[i].w * max(exp(-from_end * from_end), BESIDE_SHARE * exp(-aside * aside));
	}
	// Several side by side don't burn it out.
	return beam_color * much / (1.0 + much * 0.5);
}
