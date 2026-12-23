shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The pale stone water's laid down over a cavern's floor (see OldLook), painted in dots as the floor is (see mine_ground.gdshader). All one
// colour, it'd look like moss, water or lava, going by the light it's in.
#include "res://view/night.gdshaderinc"

uniform sampler2D grain : filter_nearest, repeat_enable;

const float GRAIN = 224.0;
// The dots are as many shades of it as the floor has, with crumbs of brighter stone.
const vec3 SHADES[3] = vec3[3](vec3(0.76, 0.74, 0.76), vec3(0.94, 0.92, 0.92), vec3(1.1, 1.08, 1.05));
const float CRUMBS = 1.28;
// How much of a light's own colour it loses. A lantern's so orange that anything pale would glow like coals by it.
const float WASHED = 0.4;

varying vec3 spot;
varying flat float dots;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dots = max(round(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 * sqrt(0.5)), 4.0);
}

void fragment() {
	vec2 dot_at = floor(spot.xz * dots + 0.125) + 0.5;
	vec2 at = dot_at / dots;
	// Not the floor's own dots over again, or its pattern would carry on through.
	float speck = texture(grain, (dot_at + vec2(97.0, 41.0)) / GRAIN).r;
	vec3 color = pow(COLOR.rgb * (speck > 0.93 ? vec3(CRUMBS) : SHADES[int(speck * 2.99)]), vec3(2.2));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	vec3 light = night_light(vec3(at.x, spot.y, at.y), vec3(0.0), FRAGCOORD.xy + ground_scroll);
	EMISSION = color * mix(light, vec3(dot(light, vec3(0.3, 0.59, 0.11))), WASHED);
}
