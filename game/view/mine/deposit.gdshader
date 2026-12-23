shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// A lump of ore (see DepositLook), painted in dots as the rock round it is (see mine_ground.gdshader), but in its own colours. Its ore
// lies in patches with a dark edge and bright bits in the middle.
#include "res://view/night.gdshaderinc"

uniform sampler2D grain : filter_nearest, repeat_enable;
// The ore in it: its colour, the darker one round the edge of a patch, and the bits that shine.
uniform vec3 ore : source_color = vec3(0.37, 0.68, 0.55);
uniform vec3 ore_edge : source_color = vec3(0.2, 0.4, 0.36);
uniform vec3 ore_bright : source_color = vec3(0.74, 0.57, 0.43);

const float GRAIN = 224.0;
// How much ore there has to be at a dot for it to show, how far off that its edge goes, and how ragged it is.
const float SHOWS = 0.56;
const float EDGE_WIDE = 0.05;
const float RAGGED = 0.05;
// How much darker it gets down where it meets the floor, and how high up that goes.
const float FOOT_DARK = 0.5;
const float FOOT_HIGH = 0.34;
// Light on one part of it finds its way round the rest: this share of what's on it, looked at from its middle and this far to each side.
const float ROUND_IT = 0.65;
// Loose lumps have COLOR.a at 0. They get no darker at the foot, and lean this much less than they do, for the light.
const float LOOSE_UP = 0.8;
const float LOOKS_AT = 0.6;

varying vec3 spot;
varying vec3 facing;
varying flat float dots;
varying flat vec3 round_it;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	dots = max(round(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 * sqrt(0.5)), 4.0);
	round_it = vec3(0.0);
	if (underground > 0.0) {
		vec3 middle = MODEL_MATRIX[3].xyz + vec3(0.0, 0.6, 0.0);
		for (int i = 0; i < 5; i++) {
			vec2 off = i == 0 ? vec2(0.0) : vec2(float((i & 1) * 2 - 1), float((i / 3) * 2 - 1)) * LOOKS_AT;
			round_it += lamps_underground(middle + vec3(off.x, 0.0, off.y), vec3(0.0), vec2(0.0), vec2(0.0), false) * ROUND_IT / 5.0;
		}
	}
}

void fragment() {
	vec3 way = normalize(facing);
	vec2 flat_at = way.y > 0.55 ? spot.xz : vec2(abs(way.x) > abs(way.z) ? spot.z : spot.x, spot.y * 1.2 + 7.0);
	vec2 dot_at = floor(flat_at * dots + 0.125) + 0.5;
	float speck = texture(grain, dot_at / GRAIN).r;
	// Down in the crack there's only the dark: UV.y is how far in it is.
	float in_crack = UV.y;
	vec3 color = COLOR.rgb * mix(mix(0.88, 1.12, speck), 1.0, in_crack);
	float much = UV.x + (speck - 0.5) * RAGGED * 2.0;
	if (in_crack <= 0.0 && much > SHOWS) {
		float shade = max(COLOR.r, max(COLOR.g, COLOR.b)) / 0.62;
		color = much < SHOWS + EDGE_WIDE ? ore_edge : speck > 0.86 ? ore_bright : ore * mix(0.86, 1.12, speck);
		color *= clamp(shade, 0.6, 1.15);
	}
	color *= mix(1.0 - FOOT_DARK, 1.0, max(smoothstep(0.0, FOOT_HIGH, spot.y), 1.0 - COLOR.a));
	color = pow(color, vec3(2.2));
	way = normalize(mix(way, vec3(0.0, 1.0, 0.0), (1.0 - COLOR.a) * LOOSE_UP));
	vec3 light = night_light(spot, underground > 0.0 ? way : vec3(0.0), FRAGCOORD.xy + ground_scroll) + round_it;
	ALBEDO = color;
	ROUGHNESS = 1.0;
	EMISSION = color * light * (1.0 - in_crack * 0.6);
}
