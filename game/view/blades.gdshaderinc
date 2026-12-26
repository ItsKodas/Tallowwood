// Blades that bend in the wind, for blades.gdshader and turf.gdshader. Each blade faces the camera, so it's never too thin to see, and there's no dark line
// round it. Blades (blades.gd) says what a corner carries. How long a plant has grown is how much taller than wide it's been made, so
// nothing else has to be handed over for each one.
#include "indoors.gdshaderinc"
#include "cutaway.gdshaderinc"
#include "night.gdshaderinc"
#include "season.gdshaderinc"
#include "wind.gdshaderinc"
#include "to_camera.gdshaderinc"
uniform float lamps = 0.0;
// Nothing people use is ever quite black, however dark it gets.
uniform float lift = 0.13;
// How long the shortest blade of a plant that's only just come up is, next to a full one.
const float SHOOT = 0.14;
// How many blades only go part of the way with the season.
const float GREENER = 0.36;
const vec3 LESS_RED = vec3(0.95, 1.0, 1.0);
// How low and red the sun is, from 0 to 1. See SkyLight.low_sun.
uniform float low_sun = 0.0;
#ifdef TURF
// As ground.gdshader has them, for the colour of the ground a blade's standing on, and how soaked that is.
uniform sampler2D grain : filter_nearest, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_enable;
uniform float soaked = 0.0;
const float GRAIN = 224.0;
const float TILE = 32.0;
const float SOAKED_DARKER = 0.2;
// How light the roots are next to the ground, and the tips of the pale blades and the dark ones. The same as the ground, they'd be lost.
const float ROOTS = 0.72;
const float PALE_TIPS = 1.6;
const float DARK_TIPS = 0.68;
#endif

varying vec3 spot;

void vertex() {
	vec3 foot = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float grown = length(MODEL_MATRIX[1].xyz) / size;
	float luck = luck_of(foot.xz);
	// They don't all come up together, so a short plant is ragged.
	float tall = clamp(grown * 1.35 - luck * 0.35, SHOOT, 1.0);
	vec3 from_foot = VERTEX - foot;
	float high = from_foot.y / max(grown, 0.01) * tall;
	from_foot.xz *= tall;

	float gust = gust_at(foot.xz);
	float lean = lean_at(gust);
	float shiver = sin(wind.w * (4.0 + luck * 4.0) + luck * 40.0) * (0.03 * stirs() + lean * 0.16);
	vec2 over = wind.xy * (lean * (0.75 + luck * 0.5) + shiver) + vec2(-wind.y, wind.x) * shiver * 0.6;
	// Where someone's walked it's pushed out of the way, and lying flat it hides less of them.
	vec2 pushed = pushed_at(foot.xz);
	float press = min(length(pushed), 1.0);
	over = over * (1.0 - press * 0.85) + pushed * 1.25;
	high *= 1.0 - smoothstep(0.12, 0.8, press) * 0.78;
	float far = length(over);
	// Tall grass goes over further than short.
	float bend = min(far * mix(0.7, 1.2, smoothstep(0.1, 0.6, high)), 1.42) * pow(UV2.x, 0.7);
	from_foot.xz += (far > 0.001 ? over / far : vec2(0.0)) * sin(bend) * high;
	from_foot.y = high * cos(bend);
	vec3 side = abs(to_camera.y) > 0.99 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), to_camera));
	VERTEX = foot + from_foot + side * UV2.y * size;

#ifdef TURF
	float speck = textureLod(grain, foot.xz * 11.0 / GRAIN, 0.0).r;
	float patch = textureLod(patches, foot.xz / TILE / 1.7, 0.0).r;
	float wet = textureLod(patches, foot.xz / TILE / 0.6 + vec2(0.31, 0.77), 0.0).r;
	vec3 color = pow(grass_today(speck, patch, wet) * (1.0 - SOAKED_DARKER * soaked), vec3(2.2)) * mix(ROOTS, luck < 0.6 ? PALE_TIPS : DARK_TIPS, UV2.x);
	// None on bare ground, and little where the wildflowers are, or they'd be lost in it.
	bool is_gone = wet > 0.72 || luck_of(foot.zx) < season_dry.a * smoothstep(0.3, 0.6, patch) * 0.8;
	VERTEX = is_gone ? foot : VERTEX;
#else
	// Straw goes less red as the sun does more, or at dusk a paddock of it would all be orange, with people and goods lost in it.
	bool is_leaf = COLOR.g > COLOR.r * 0.9 && COLOR.b < COLOR.g * 0.75;
	vec3 own = in_season(COLOR.rgb, luck_of(foot.zx) < GREENER * low_sun ? 0.75 : 1.0);
	vec3 color = pow(is_leaf ? own * mix(vec3(1.0), LESS_RED, season_blades.a * low_sun) : own, vec3(2.2));
#endif
	// Its pale side shows as a gust rolls over it. Straw's as pale as it can be already.
	float pales = 0.45 * (1.0 - smoothstep(0.25, 0.6, color.g));
	COLOR.rgb = color * (1.0 + (gust * pales - 0.04) * UV2.x);
	// Flat grass is pale, with a dark edge where the rest is pushed aside.
	COLOR.rgb *= mix(1.0 - press * 0.7, 1.7 + pales, smoothstep(0.5, 0.85, press));
	spot = VERTEX;
}

void fragment() {
	if (is_indoors(spot) || is_cut_away(spot, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ALPHA = 1.0;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = COLOR.rgb * lift * (1.0 - dark_for(CAMERA_VISIBLE_LAYERS)) + ALBEDO * night_light(spot, vec3(0.0, 1.0, 0.0), FRAGCOORD.xy + ground_scroll);
}
