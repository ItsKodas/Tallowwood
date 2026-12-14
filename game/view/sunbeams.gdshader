shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, specular_disabled, ambient_light_disabled, fog_disabled;

// The sun in the dusty air of a room. It's a stack of sheets, each lit only where the sun gets to it, so beams come in through
// every window and open door, and stop at whatever's in the way. See Sunbeams.
uniform float dust = 0.02;
// Which way the sun is, so no other light counts.
uniform vec3 towards_sun = vec3(0.0, 1.0, 0.0);
varying vec3 spot;
varying float specks;
// How much brighter one is than a sheet.
const float SPECK_LIGHT = 14.0;
const float SPECKS = 14.0;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Smooth from one whole number to the next.
float spread(vec2 at) {
	vec2 from = floor(at);
	vec2 share = smoothstep(0.0, 1.0, at - from);
	vec4 ends = fract(sin(vec4(from.x, from.x + 1.0, from.x, from.x + 1.0) * 127.1 + vec4(from.y, from.y, from.y + 1.0, from.y + 1.0) * 311.7) * 43758.5453);
	return mix(mix(ends.x, ends.y, share.x), mix(ends.z, ends.w, share.x), share.y);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
	// Looking straight along the light, so whatever's thicker there is thicker all the way down the beam. That's what makes rays of it.
	vec3 across = normalize(cross(towards_sun, vec3(0.0, 1.0, 0.001)));
	vec3 up = cross(across, towards_sun);
	vec2 at = vec2(dot(spot, across), dot(spot, up));
	float rays = spread(at * vec2(9.0, 4.0) + vec2(TIME * 0.12, 0.0)) * 0.65 + spread(at * vec2(21.0, 7.0) - vec2(TIME * 0.2, 0.0)) * 0.35;
	ALPHA = mix(0.25, 1.6, smoothstep(0.3, 0.75, rays));
	// Dust, one speck here and there, drifting down.
	vec3 drift = vec3(spot.x + sin(TIME * 0.21 + spot.z * 2.0) * 0.12 + TIME * 0.03, spot.y, spot.z + sin(TIME * 0.17 + spot.x * 2.0) * 0.12);
	vec2 grain = floor(drift.xz * SPECKS);
	float speck = fract(sin(dot(vec3(grain, floor(spot.y * 22.0)), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	specks = step(0.9965, speck) * (0.5 + 0.5 * sin(TIME * 1.3 + speck * 90000.0));
}

void light() {
	vec3 sun = normalize((VIEW_MATRIX * vec4(towards_sun, 0.0)).xyz);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * dust * (1.0 + specks * SPECK_LIGHT) * step(0.999, dot(LIGHT, sun));
}
