shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The painted ground, laid over the map by position, so it can be cut into pieces. Wet ground is darker.
uniform sampler2D painting : source_color, filter_nearest, repeat_disable;
uniform vec2 corner;
uniform vec2 size;
uniform float wet = 0.0;
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	ALBEDO = texture(painting, (spot - corner) / size).rgb * mix(1.0, 0.62, wet);
	ROUGHNESS = 1.0;
}
