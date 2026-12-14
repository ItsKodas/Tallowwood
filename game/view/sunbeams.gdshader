shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, specular_disabled, ambient_light_disabled, fog_disabled;

// The sun in the dusty air of a room. It's a stack of sheets, each lit only where the sun gets to it, so beams come in through
// every window and open door, and stop at whatever's in the way. See Sunbeams.
uniform float dust = 0.02;
// Which way the sun is, so no other light counts.
uniform vec3 towards_sun = vec3(0.0, 1.0, 0.0);
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	// Thicker in some places than others, and slowly on the move.
	vec3 at = spot * 2.3 + vec3(TIME * 0.06, -TIME * 0.03, TIME * 0.04);
	AO = 1.0;
	EMISSION = vec3(0.0);
	SPECULAR = 0.0;
	METALLIC = 0.0;
	ALPHA = 0.75 + 0.25 * sin(at.x + sin(at.z * 1.7)) * sin(at.y * 1.3 + at.z);
}

void light() {
	vec3 sun = normalize((VIEW_MATRIX * vec4(towards_sun, 0.0)).xyz);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * dust * step(0.999, dot(LIGHT, sun));
}
