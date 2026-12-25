shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
// Off the thing itself (serve_fill.gdshader), and each pixel once.
stencil_mode read, write, compare_not_equal, 1;

// A chunky edge round what takes the food I'm holding: the same shape with every face pushed out by whole pixels. Behind a wall or
// somebody it's every other pixel, so it can still be found. See ServePulse.
uniform vec3 tint : source_color = vec3(1.0);
// What it brightens to at the top of a breath.
uniform vec3 shine : source_color = vec3(1.0);
uniform float strength = 1.0;
uniform float beat = 1.0;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;

const float WIDE = 2.0;
// Never quite gone, so it's found at a glance however the pulse is.
const float LEAST = 0.4;
const float BEHIND = 0.3;

void vertex() {
	// A face that's level across the screen, as a top is, goes out both ways from its middle, or the edge would have gaps at the sides.
	vec3 faces = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	vec3 from_middle = mat3(MODELVIEW_MATRIX) * vec3(VERTEX.x, 0.0, VERTEX.z);
	vec2 way = sign(mix(from_middle.xy, faces.xy, step(vec2(0.1), abs(faces.xy))));
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// Up is down here when it's drawn upside down, as a picture is in OpenGL.
	way.y *= sign(PROJECTION_MATRIX[1][1]);
	POSITION.xy += way * WIDE * 2.0 / VIEWPORT_SIZE * POSITION.w;
}

void fragment() {
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).x * 2.0 - 1.0, 1.0);
	ivec2 dot = ivec2(FRAGCOORD.xy);
	if (seen.z / seen.w > VERTEX.z + BEHIND && (dot.x + dot.y) % 2 == 0) {
		discard;
	}
	ALBEDO = mix(tint, shine, beat);
	ALPHA = mix(LEAST, 1.0, beat) * strength;
}
