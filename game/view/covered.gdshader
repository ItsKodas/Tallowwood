shader_type spatial;
render_mode diffuse_lambert, specular_disabled, blend_mix, depth_draw_always, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

// Someone behind a tree, a crate or a truck: their own colors, in shade, over whatever covers them.
// One pixel in four is left out, so they look like they're behind it.
uniform float lift = 0.13;
uniform vec3 shade : source_color = vec3(0.17, 0.27, 0.25);
uniform float shaded = 0.42;

// Far enough towards the camera to be in front of the tallest tree, and the same for every part, so they still cover each other.
const float NEARER = 12.0;

// The pattern goes with them, so it doesn't crawl when the camera moves.
varying flat vec2 ground;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, NEARER, 0.0));
	vec4 middle = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	ground = round((middle.xy / middle.w * 0.5 + 0.5) * VIEWPORT_SIZE);
}

void fragment() {
	if (all(lessThan(mod(floor(FRAGCOORD.xy) - ground, 2.0), vec2(0.5)))) {
		discard;
	}
	ALBEDO = mix(COLOR.rgb, shade, shaded);
	ALPHA = 1.0;
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * lift;
}
