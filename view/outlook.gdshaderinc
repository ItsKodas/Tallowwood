// How well a spot on the map can be seen from where I stand, from 0 to 1. outlook is how far I can see each way round, and the rest
// is the same as in Outlook.
uniform sampler2D outlook : filter_nearest, repeat_enable, hint_default_black;
uniform vec2 eye;
const float INTO = 0.2;
const float SEES_TO = 17.0;
const float FADES_FROM = 10.0;
// How much wider the soft edge of a cone gets, in turns.
const float SOFT = 0.0022;

float seen_from_here(vec2 at) {
	vec2 off = at - eye;
	float far = length(off);
	float way = atan(off.y, off.x) / TAU;
	float out_of = 0.0;
	for (int i = -3; i <= 3; i++) {
		out_of += step(far, texture(outlook, vec2(way + float(i) * SOFT + 0.5 / float(textureSize(outlook, 0).x), 0.5)).r + INTO);
	}
	return out_of / 7.0 * (1.0 - smoothstep(FADES_FROM, SEES_TO, far));
}
