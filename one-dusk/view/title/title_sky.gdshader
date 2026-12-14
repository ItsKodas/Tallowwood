shader_type canvas_item;

// The sky behind the Glass House Mountains, the sun going down, and the ranges a long way further off.
#include "../finish.gdshaderinc"
uniform float each = 3.0; // how many pixels of the window one small pixel is across
uniform vec2 cells = vec2(427.0, 240.0);
uniform float ground = 168.0; // how many small pixels down the land starts
uniform vec2 sun = vec2(0.72, 40.0); // how far across, and how many small pixels up
uniform float drifted = 0.0; // how far the clouds have gone, in small pixels
uniform float gone = 0.0; // how far the ranges have slid, in small pixels
uniform vec3 high : source_color;
uniform vec3 low : source_color;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
	vec2 at = floor(UV * cells);
	float up = ground - at.y;
	float height = clamp(up / ground, 0.0, 1.0);
	vec3 color = mix(low, high, smoothstep(0.05, 0.95, height));
	float from_sun = length(vec2(at.x - floor(sun.x * cells.x), up - sun.y));
	color = mix(color, vec3(1.0, 0.78, 0.45), 0.55 * smoothstep(95.0, 14.0, from_sun));
	// Long flat banks of cloud, lit from underneath.
	vec2 bank = vec2((at.x + floor(drifted)) * 0.011, up * 0.07);
	float thick = noise(bank) * 0.6 + noise(bank * vec2(3.1, 2.3) + 7.0) * 0.4;
	float below = noise(bank - vec2(0.0, 0.16)) * 0.6 + noise((bank - vec2(0.0, 0.16)) * vec2(3.1, 2.3) + 7.0) * 0.4;
	float cloud = smoothstep(0.56, 0.6, thick) * smoothstep(0.12, 0.35, height);
	vec3 lit = mix(vec3(1.0, 0.62, 0.42), high * 1.35, smoothstep(0.25, 0.95, height));
	color = mix(color, mix(lit, mix(low, high, 0.75), smoothstep(0.5, 0.62, below)), cloud * 0.8);
	color = mix(color, vec3(1.0, 0.91, 0.62), step(from_sun, 15.5));
	float star = step(0.9972, hash(at)) * smoothstep(0.62, 0.95, height) * (1.0 - cloud);
	color = mix(color, vec3(0.95, 0.9, 0.82), star);
	float across = at.x + floor(gone);
	float ranges = floor(16.0 + noise(vec2(across * 0.014, 3.0)) * 20.0 + noise(vec2(across * 0.06, 8.0)) * 5.0);
	color = mix(color, mix(low, high, 0.42), step(up, ranges));
	COLOR = vec4(finished(color, at), 1.0);
}
