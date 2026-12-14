shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, depth_draw_opaque;

// A pale edge around what my tool would hit: the same shape a little bigger, with only its far side drawn.
uniform vec3 color : source_color = vec3(1.0, 0.95, 0.77);
uniform float thick = 0.07;
uniform vec3 me = vec3(0.0, -1000.0, 0.0);

// The same leaves are left out as in tree.gdshader, or this would fill in where they were.
const vec3 TOWARDS = vec3(0.6123724, 0.5, -0.6123724);

varying vec3 place;

void vertex() {
	VERTEX += NORMAL * thick;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 from_me = place - me;
	float nearer = dot(from_me, TOWARDS);
	bool is_leaf = COLOR.g > COLOR.r * 0.98 || COLOR.b < COLOR.g * 0.4;
	if (is_leaf && place.y > 1.0 && nearer > 0.3 && length(from_me - TOWARDS * nearer) < 1.8) {
		discard;
	}
	ALBEDO = color;
}
