shader_type spatial;
render_mode diffuse_lambert, specular_disabled, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Winter's mist, lying in the grass first thing. It's a few flat sheets, one over the other, so trunks and people stand up out of it. Its
// banks are in steps with checkered edges, as pools of light are, and drift slowly. See Mist.
#include "night.gdshaderinc"

uniform sampler2D patches : filter_linear, repeat_enable;
// How thick it is, from 0 to 1.
uniform float thick = 0.0;
// Of each sheet: nothing gets thicker than this, and the higher it is the less of it there is.
const float MOST = 0.28;
const float THINS_OUT = 0.3;
const float STEPS_OF = 4.0;
const vec3 MIST = vec3(0.86, 0.88, 0.90);
// Tiles across one go of the noise, and how fast it drifts, in tiles a second.
const float BANKS = 46.0;
const float DRIFTS = 0.22;

varying vec3 spot;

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
	ALPHA = clamp(much, 0.0, 1.0) * MOST * thick;
	ROUGHNESS = 1.0;
	// Lit all through, so it's paler than what it lies on.
	EMISSION = ALBEDO * 0.12;
}
