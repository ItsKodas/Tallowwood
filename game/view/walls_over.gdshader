shader_type canvas_item;

// Lays the picture of the walls that have gone over the finished one. Boards are hardly there, and posts and edges a bit more.
uniform float gone = 0.0;
const float BOARDS = 0.12;
const float POSTS = 0.42;

void fragment() {
	vec4 wall = texture(TEXTURE, UV);
	if (wall.r > 0.95 && wall.g < 0.05 && wall.b > 0.95) {
		// See hole.gdshader.
		discard;
	}
	float bright = smoothstep(0.3, 0.75, dot(wall.rgb, vec3(0.3, 0.6, 0.1)));
	COLOR = vec4(wall.rgb, wall.a * gone * mix(BOARDS, POSTS, bright));
}
