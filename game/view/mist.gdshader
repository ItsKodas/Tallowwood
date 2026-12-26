shader_type spatial;
render_mode diffuse_lambert, specular_disabled, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Winter's mist, lying in the grass first thing. It's a few flat sheets, one over the other, so trunks and people stand up out of it. Its
// banks are in steps with checkered edges, as pools of light are, and drift slowly. See Mist.
#include "night.gdshaderinc"

uniform sampler2D patches : filter_linear, repeat_enable;
// How thick it is, from 0 to 1.
uniform float thick = 0.0;
// How thick this sheet ever gets, and the higher it is the less of it there is.
instance uniform float most = 0.28;
const float THINS_OUT = 0.3;
const float STEPS_OF = 4.0;
const vec3 MIST = vec3(0.86, 0.88, 0.90);
// Tiles across one go of the noise, and how fast it drifts, in tiles a second.
const float BANKS = 46.0;
const float DRIFTS = 0.22;

// Where it's thin: on bitumen, as a bank of it there would look like ice, and on dug soil, so what's coming up can be seen. That's the road
// right across, from edge to edge, and the stop's own roads and beds, as ground.gdshader has them. This much of it's left there.
uniform vec2 road = vec2(0.0);
uniform sampler2D dug : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D roads : filter_nearest, repeat_disable, hint_default_black;
const int ROADS_FROM = -2;
const float ASPHALT = 2.0;
const float LEFT_THERE = 0.2;

varying vec3 spot;

// The red in one of those pictures for a cell, or 0 off it, in 255ths.
float red_in(sampler2D picture, ivec2 cell) {
	bool is_off = any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, textureSize(picture, 0)));
	return is_off ? 0.0 : round(texelFetch(picture, cell, 0).r * 255.0);
}

bool is_thin(vec2 at) {
	ivec2 cell = ivec2(floor(at));
	return at.y > road.x && at.y < road.y || red_in(dug, cell) > 127.0 || red_in(roads, cell - ivec2(0, ROADS_FROM)) == ASPHALT;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Never in a room.
	if (thick <= 0.0 || under_roof(vec3(spot.x, 0.1, spot.z))) {
		discard;
	}
	vec2 at = spot.xz * vec2(0.8, 1.25);
	float bank = texture(patches, (at + vec2(land_clock * DRIFTS, spot.y * 9.0)) / BANKS).r * 0.65
			+ texture(patches, (at * 2.3 - vec2(land_clock * DRIFTS * 0.6, spot.y * 5.0)) / BANKS).r * 0.35;
	float much = smoothstep(0.32 + spot.y * THINS_OUT, 0.72, bank * mix(0.75, 1.0, thick));
	much = floor(much * STEPS_OF + checker(floor(FRAGCOORD.xy + ground_scroll)) * 0.9 + 0.5) / STEPS_OF;
	ALBEDO = pow(MIST, vec3(2.2));
	ALPHA = clamp(much, 0.0, 1.0) * most * thick * (is_thin(spot.xz) ? LEFT_THERE : 1.0);
	ROUGHNESS = 1.0;
	// Lit all through, so it's paler than what it lies on.
	EMISSION = ALBEDO * 0.12;
}
