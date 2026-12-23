shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, specular_disabled, ambient_light_disabled, fog_disabled;

// The sun in the dusty air of a room. It's a stack of sheets, each lit only where the sun gets to it, so beams come in through
// every window and open door, and stop at whatever's in the way. See Sunbeams.
uniform float dust = 0.02;
// Seconds, like TIME, but it stops while the game's paused. See Main._hold_still.
global uniform float land_clock;
// Which way the sun is, so no other light counts.
uniform vec3 towards_sun = vec3(0.0, 1.0, 0.0);
uniform sampler2D room : filter_nearest, repeat_disable, hint_default_black;
varying vec3 spot;
// Where the light's looked for, which is a little to one side for the sheets that make up the halo. UV2 says how far.
varying vec3 lit_at;
varying float specks;
// How much brighter one is than a sheet.
const float SPECK_LIGHT = 14.0;
const float SPECKS = 14.0;
// Seen from the sun's side, looking the way the light goes, every sheet is stacked up in front of what it lights and it
// all goes to glare. Beams fade out from side-on (0) to there (FADED_BY), and only show looking across or into the light.
const float FADED_BY = 0.35;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 across = normalize(cross(towards_sun, vec3(0.0, 1.0, 0.001)));
	VERTEX += across * UV2.x + cross(across, towards_sun) * UV2.y;
	lit_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Smooth from one whole number to the next.
float spread(vec2 at) {
	vec2 from = floor(at);
	vec2 share = smoothstep(0.0, 1.0, at - from);
	vec4 ends = fract(sin(vec4(from.x, from.x + 1.0, from.x, from.x + 1.0) * 127.1 + vec4(from.y, from.y, from.y + 1.0, from.y + 1.0) * 311.7) * 43758.5453);
	return mix(mix(ends.x, ends.y, share.x), mix(ends.z, ends.w, share.x), share.y);
}

bool is_room(vec2 at) {
	ivec2 cell = ivec2(floor(at));
	return all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, textureSize(room, 0))) && texelFetch(room, cell, 0).r > 0.5;
}

void fragment() {
	// Outdoors is all lit, and none of that counts.
	if (UV.y > 0.5 && (lit_at.y > 1.8 || lit_at.y < 0.1 || !is_room(lit_at.xz + 0.14) || !is_room(lit_at.xz - 0.14) || !is_room(lit_at.xz + vec2(0.14, -0.14)) || !is_room(lit_at.xz + vec2(-0.14, 0.14)))) {
		discard;
	}
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
	// Looking straight along the light, so whatever's thicker there is thicker all the way down the beam. That's what makes rays of it.
	vec3 across = normalize(cross(towards_sun, vec3(0.0, 1.0, 0.001)));
	vec3 up = cross(across, towards_sun);
	vec2 at = vec2(dot(spot, across), dot(spot, up));
	float rays = spread(at * vec2(9.0, 4.0) + vec2(land_clock * 0.12, 0.0)) * 0.65 + spread(at * vec2(21.0, 7.0) - vec2(land_clock * 0.2, 0.0)) * 0.35;
	vec2 look = normalize(-INV_VIEW_MATRIX[2].xz + vec2(0.0001));
	vec2 going = normalize(-towards_sun.xz + vec2(0.0001));
	float facing = 1.0 - smoothstep(0.0, FADED_BY, dot(look, going));
	ALPHA = facing * UV.x * (UV.y > 0.5 ? 1.0 : mix(0.3, 1.25, smoothstep(0.3, 0.75, rays)));
	// Dust, one speck here and there, drifting down.
	vec3 drift = vec3(spot.x + sin(land_clock * 0.21 + spot.z * 2.0) * 0.12 + land_clock * 0.03, spot.y, spot.z + sin(land_clock * 0.17 + spot.x * 2.0) * 0.12);
	vec2 grain = floor(drift.xz * SPECKS);
	float speck = fract(sin(dot(vec3(grain, floor(spot.y * 22.0)), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	specks = (1.0 - UV.y) * step(0.9965, speck) * (0.5 + 0.5 * sin(land_clock * 1.3 + speck * 90000.0));
}

void light() {
	vec3 sun = normalize((VIEW_MATRIX * vec4(towards_sun, 0.0)).xyz);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * dust * (1.0 + specks * SPECK_LIGHT) * step(0.999, dot(LIGHT, sun));
}
