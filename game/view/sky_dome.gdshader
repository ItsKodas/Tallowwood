shader_type sky;
render_mode disable_fog;

// The sky in first person (the console's fpv): its colours by the hour, clouds, stars, the sun or the moon, and the Glass House Mountains
// along the skyline. SkyDome sets all of it. The finish puts it in the game's few colours, as it does everything else.
global uniform float land_clock;
#include "season.gdshaderinc"

uniform vec3 high : source_color = vec3(0.4, 0.6, 0.8);
uniform vec3 low : source_color = vec3(0.9, 0.85, 0.7);
uniform vec3 disc : source_color = vec3(1.0);
uniform vec3 round_disc : source_color = vec3(1.0);
uniform vec3 towards_disc = vec3(0.0, 1.0, 0.0);
// How much of the disc shows, from 0 to 1, how wide it is in radians, and whether it's the moon.
uniform float shines = 1.0;
uniform float wide = 0.05;
uniform bool is_moon = false;
uniform float stars = 0.0;
uniform float wet = 0.0;
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.7);

// Peaks.whole(): one dot is this many radians across, both ways, and this column of it is straight behind the land.
uniform sampler2D peaks : source_color, filter_nearest, repeat_disable;
uniform float dot_wide = 0.0053;
uniform float middle = 0.0;
// The light on the mountains from all round, and from the sun or the moon, which is less with it behind them.
uniform vec3 peaks_shade = vec3(0.4);
uniform vec3 peaks_sun = vec3(0.5);
// The land past where it's drawn, a shade of the season's grass.
const vec3 LAND = vec3(0.485, 0.5, 0.593);

// From 0 to 1 for three whole numbers. In whole numbers all through, as in rain_streaks.gdshaderinc.
float hash(vec3 p) {
	uvec3 at = uvec3(ivec3(floor(p)));
	uint mixed = (at.x * 1597334673u) ^ (at.y * 3812015801u) ^ (at.z * 2798796415u);
	mixed = (mixed ^ (mixed >> 15u)) * 2246822519u;
	mixed = (mixed ^ (mixed >> 13u)) * 3266489917u;
	return float((mixed ^ (mixed >> 16u)) >> 8u) / 16777216.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(vec3(i, 0.0)), hash(vec3(i + vec2(1.0, 0.0), 0.0)), f.x), mix(hash(vec3(i + vec2(0.0, 1.0), 0.0)), hash(vec3(i + 1.0, 0.0)), f.x), f.y);
}

float thick_at(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.3 + 7.0) * 0.27 + noise(p * 5.1 + 19.0) * 0.15 + noise(p * 11.0 + 3.0) * 0.08;
}

void sky() {
	// Nothing's lit by this, so what the renderer keeps for that is only one colour.
	if (AT_CUBEMAP_PASS) {
		COLOR = low;
	} else {
		float flat_far = max(length(EYEDIR.xz), 0.0001);
		float up = EYEDIR.y;
		vec3 color = mix(low, high, smoothstep(0.0, 0.62, up));
		float round_it = acos(clamp(dot(EYEDIR, towards_disc), -1.0, 1.0));
		// The sky's warmer round the sun, most of all as it's going down.
		float glow = exp(-round_it * 3.2) * shines * (1.0 - wet) * (is_moon ? 0.12 : 0.5);
		color = mix(color, round_disc, glow);
		if (up > 0.0) {
			float star = step(0.9965, hash(floor(EYEDIR * 150.0))) * stars * smoothstep(0.1, 0.35, up) * (1.0 - wet);
			color = mix(color, vec3(0.9, 0.86, 0.75), star);
			color = mix(color, disc, step(round_it, wide) * smoothstep(0.0, 0.25, shines) * (1.0 - wet));
			// Flat banks of it, longer than they're high, seen from under so they're thinner and closer together low down. Rain's one grey
			// sheet, only a little uneven.
			vec2 at = vec2(-EYEDIR.x, EYEDIR.z) / (up + 0.22) * vec2(1.5, 2.6) + vec2(land_clock * 0.006, 0.0);
			float thick = thick_at(at);
			float cloud = smoothstep(0.0, 0.03, thick - 0.565) * smoothstep(0.02, 0.12, up) * (1.0 - wet);
			float shade = smoothstep(0.0, 0.05, thick_at(at + vec2(0.0, 0.22)) - 0.56);
			color = mix(color, mix(cloud_lit, cloud_shade, shade), cloud * 0.9);
			color = mix(color, cloud_shade, wet * 0.5 * smoothstep(0.42, 0.62, thick) * smoothstep(0.05, 0.3, up));
		}
		vec2 size = vec2(textureSize(peaks, 0));
		// Left to right as it's seen: facing away from the highway, the right is towards the low side of the land.
		vec2 dots = vec2(middle + atan(-EYEDIR.x, EYEDIR.z) / dot_wide, size.y - up / flat_far / dot_wide);
		if (up < 0.0) {
			color = mix(pow(season_grass[0].rgb * LAND, vec3(2.2)) * (peaks_shade + peaks_sun * 0.5), low, 0.25);
		} else if (dots.x >= 0.0 && dots.x < size.x && dots.y >= 0.0 && dots.y < size.y) {
			vec4 peak = texelFetch(peaks, ivec2(dots), 0);
			float faces = 0.5 - 0.5 * dot(EYEDIR.xz / flat_far, normalize(towards_disc.xz + vec2(0.0001)));
			vec3 lit = peak.rgb * (peaks_shade + peaks_sun * mix(0.25, 1.0, faces));
			color = mix(color, mix(lit, low, mix(0.16, 0.6, wet)), step(0.5, peak.a));
		}
		COLOR = color;
	}
}
