shader_type canvas_item;

// Lightning washes the whole picture pale for a moment. The rain itself is rainfall.gdshader.
uniform float flash = 0.0;

const vec3 LIGHTNING = vec3(0.92, 0.95, 1.0);
const float BRIGHTEST_FLASH = 0.45;

void fragment() {
	COLOR = vec4(LIGHTNING, flash * BRIGHTEST_FLASH);
}
