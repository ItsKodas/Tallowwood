shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// The plain and the big sky past the far side of the road. Everything is measured in pixels, so it stays sharp.
uniform vec3 sky : source_color;
uniform vec3 horizon : source_color;
uniform vec3 land : source_color;
uniform float stars = 0.0;
uniform float sunk = 0.0; // how far below the skyline the sun is, in pixels
uniform float sun_shows = 0.0;
uniform float clouds = 0.0;
uniform vec2 pixels = vec2(428.0, 242.0);
uniform vec2 scrolled; // how far the camera has gone, in pixels

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, 3.0)), hash(vec2(i + 1.0, 3.0)), f * f * (3.0 - 2.0 * f));
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
	// Pixels from the middle of the screen, up and across. The far view slides much less than the ground does.
	float zoom = pixels.y / 242.0;
	vec2 at = (floor(vec2(UV.x, 1.0 - UV.y) * pixels) - floor(pixels / 2.0)) / zoom;
	vec2 gone = scrolled / zoom + vec2(350.0, 0.0);
	vec2 far = at + floor(vec2(gone.x * 0.12, 0.0));
	float skyline = floor(40.0 + gone.y * 0.1);
	float above = at.y - skyline;
	float ranges = floor(noise(far.x * 0.02) * 12.0 + noise(far.x * 0.07) * 4.0 + 3.0);
	float near_ranges = floor(noise(far.x * 0.035 + 40.0) * 7.0);
	vec3 color;
	if (above > ranges) {
		float height = clamp(above / 110.0, 0.0, 1.0);
		color = mix(horizon, sky, pow(height, 0.95));
		vec2 sun = far - vec2(-176.0, skyline + 16.0 - sunk);
		float from_sun = length(sun);
		color = mix(color, horizon * 1.15, sun_shows * 0.5 * smoothstep(70.0, 12.0, from_sun));
		color = mix(color, vec3(1.0, 0.86, 0.5), sun_shows * step(from_sun, 12.5));
		float bank = noise2(vec2(far.x * 0.018, above * 0.085)) * 0.65 + noise2(vec2(far.x * 0.06, above * 0.2 + 9.0)) * 0.35;
		float cloud = smoothstep(0.62 - clouds * 0.35, 0.7 - clouds * 0.2, bank);
		color = mix(color, mix(horizon, sky, 0.35 + clouds * 0.4) * (1.1 - clouds * 0.35), cloud * 0.75);
		float star = step(0.9965, hash(far)) * stars * smoothstep(20.0, 60.0, above);
		color = mix(color, vec3(0.95, 0.9, 0.8), star);
	} else if (above > near_ranges) {
		color = mix(land, horizon, 0.42);
	} else {
		// The plain, darker towards us, with lines of scrub across it.
		float down = clamp(-above / 90.0, 0.0, 1.0);
		color = mix(mix(land, horizon, 0.28), land, sqrt(down));
		float row = floor(sqrt(max(-above, 0.0)) * 1.6);
		float scrub = step(0.62, noise(far.x * (0.22 - down * 0.08) + row * 17.0)) * step(0.35, fract(sqrt(max(-above, 0.0)) * 1.6));
		color *= 1.0 - 0.28 * scrub;
	}
	ALBEDO = color;
}
