// Christmas lights step between three brightnesses, each bulb with its own timing. The bulbs (bulbs.gdshader) and the dots
// they light (night.gdshaderinc) use the same steps, so they match. See StringsLook.phase_of.
#ifndef TWINKLE_INCLUDED
#define TWINKLE_INCLUDED

const float TWINKLE_SECONDS = 4.0;
// Seconds, like TIME, but it stops while the game's paused. See Main._hold_still.
global uniform float land_clock;

float twinkle(float phase, float time) {
	float level = floor(fract(time / TWINKLE_SECONDS + phase) * 3.0);
	return level < 0.5 ? 0.35 : level < 1.5 ? 0.7 : 1.0;
}
#endif
