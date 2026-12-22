shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The mine's ground, its rock and the hill over it, painted in dots as the stop's ground is (see ground.gdshader). All of it is in the
// mine's own cells, as Mine has them. The rock is one shape however the camera's turned: each cell of it is cut down to a height read
// from cuts, one for the hill as it's seen from the yard and one for the walls as they're seen from inside. The hill opens as I go
// in, by how dark it is.
#include "res://view/night.gdshaderinc"

const int GROUND = 0;
const int ROCK = 1;
const int LID = 2;
// Which of the three this is: the floor, the rock, or the hill over the tunnels, which goes as I step in.
uniform int part = 0;
uniform sampler2D grain : filter_nearest, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_enable;
// One dot a cell: how high the hill or the rock is, from the yard in red and from inside in green. See MineLook.
uniform sampler2D cuts : filter_nearest, repeat_disable;
// The mouth: from here in, no daylight.
uniform float mouth = 27.0;
// The track along the front of the yard: where it starts, and the middle of where cabs drive.
uniform vec2 track = vec2(36.0, 36.9);
// How soaked it is after rain, from 0 to 1.
uniform float soaked = 0.0;

const float GRAIN = 224.0;
const float TILE = 32.0;
const vec3 GRASS[4] = vec3[4](vec3(0.33, 0.48, 0.27), vec3(0.43, 0.57, 0.30), vec3(0.49, 0.62, 0.31), vec3(0.60, 0.68, 0.36));
const vec3 DRY = vec3(0.70, 0.66, 0.42);
const vec3 SOIL = vec3(0.58, 0.52, 0.36);
// The yard: red dirt, and gravel where trucks have been.
const vec3 DIRT[3] = vec3[3](vec3(0.59, 0.46, 0.35), vec3(0.64, 0.51, 0.39), vec3(0.71, 0.58, 0.45));
const vec3 GRAVEL[3] = vec3[3](vec3(0.70, 0.60, 0.50), vec3(0.76, 0.67, 0.56), vec3(0.83, 0.75, 0.64));
// Where wheels go on the track: two ruts this far either side of the middle, and about this wide.
const float RUTS = 0.42;
const float RUT = 0.17;
// The tunnels' floor: trodden stone, with crumbs of it along the walls.
const vec3 STONE[3] = vec3[3](vec3(0.44, 0.41, 0.40), vec3(0.50, 0.46, 0.44), vec3(0.57, 0.53, 0.49));
const vec3 CRUMBS = vec3(0.66, 0.58, 0.52);
const float SOAKED_DARKER = 0.2;
// How far in daylight gets before the mine has closed over me, in tiles.
const float DAYLIGHT = 3.0;
// Past this high it's the top of whole rock, which is black from above.
const float WHOLE = 1.0;
// How much of the light on the floor beside it a wall cut low shows on its top.
const float STUB_LIT = 0.3;

varying vec3 spot;
varying vec3 facing;
varying flat vec2 wall;
varying flat float dots;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (part != GROUND) {
		// UV2 is the cell. Off the edge there's nothing to look up: only the yard's way of seeing it is ever on screen.
		vec2 cut = UV2.x < 0.0 ? vec2(-UV2.y, 0.3) : texelFetch(cuts, ivec2(UV2), 0).rg;
		// Each row of stones is cut a hair lower than the one under it, so their tops never fight.
		VERTEX.y = min(VERTEX.y, (part == LID ? cut.r : mix(cut.r, cut.g, underground)) - COLOR.a * 0.05);
		spot.y = VERTEX.y;
	}
	facing = NORMAL;
	// The way the wall faces, however its stones do, or nothing for the top of the rock.
	wall = UV;
	dots = max(round(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 * sqrt(0.5)), 4.0);
}

vec3 grass(float speck, float patch, float wet) {
	if (wet > 0.73 + speck * 0.12) {
		return mix(DRY, SOIL, step(0.86, wet + speck * 0.1));
	}
	return GRASS[clamp(int((speck * 0.45 + patch * 0.75 - 0.1) * 4.0), 0, 3)];
}

void fragment() {
	// The hill goes dot by dot.
	if (part == LID && checker(floor(FRAGCOORD.xy)) + 0.5 < underground) {
		discard;
	}
	vec3 way = normalize(facing);
	bool is_top = way.y > 0.7;
	// Painted on whichever way it faces, so dots are square on a wall too.
	vec2 flat_at = is_top ? spot.xz : vec2(abs(way.x) > abs(way.z) ? spot.z : spot.x, spot.y * 1.2 + 7.0);
	vec2 dot_at = floor(flat_at * dots + 0.125) + 0.5;
	vec2 at = dot_at / dots;
	float speck = texture(grain, dot_at / GRAIN).r;
	float patch = texture(patches, at / TILE / 1.7).r;
	float wet = texture(patches, at / TILE / 0.6 + vec2(0.31, 0.77)).r;
	vec3 color;
	vec3 light;
	// How much of the sun and sky gets to it: none, inside, while the hill's over it.
	float open = 1.0;
	vec2 pixel = FRAGCOORD.xy + ground_scroll;
	if (part == GROUND) {
		if (spot.z >= mouth) {
			// The track's nearly all gravel, but for its ruts and a ragged edge.
			float in_track = min(at.y - track.x, track.x + 4.0 - at.y);
			float rut = min(abs(abs(at.y - track.y) - RUTS), abs(abs(at.y - track.y - 1.9) - RUTS));
			bool is_track = in_track > 0.1 + speck * 0.35 && rut > RUT * (0.6 + speck * 0.6);
			color = wet > (is_track ? 0.2 : 0.6) + speck * 0.2 ? GRAVEL[int(speck * 2.99)] : DIRT[int(speck * 2.99)];
		} else {
			color = speck > 0.93 ? CRUMBS : STONE[int(speck * 2.99)];
			open = clamp(1.0 - (mouth - spot.z) / DAYLIGHT, 0.0, 1.0);
			// In stepped dots, like everything else that fades.
			open = clamp(floor(open * 4.0 + checker(floor(pixel)) + 0.5) / 4.0, 0.0, 1.0);
		}
		light = night_light(vec3(at.x, spot.y, at.y), vec3(0.0), pixel);
	} else if (dot(wall, wall) > 0.1) {
		// A stone in a wall. Its own colour comes with it.
		color = COLOR.rgb * mix(0.82, 1.16, speck);
		open = spot.z >= mouth - 0.3 ? 1.0 : 0.0;
		vec3 faces_out = underground > 0.0 ? way : vec3(0.0);
		if (is_top && underground > 0.0 && spot.y > WHOLE) {
			light = vec3(0.0);
			open = 0.0;
		} else {
			light = underground > 0.0 ? lamps_underground(spot, faces_out, wall, pixel, false) : night_light(spot, faces_out, pixel);
		}
	} else {
		// The top of the rock, or its side where the next is cut lower: the hill's grass from the yard, and black from inside, but
		// for a rim on the top of a wall cut low, which shows where the floor stops.
		vec3 above = is_top ? grass(speck, patch, wet) : DIRT[int(speck * 2.99)] * 0.8;
		bool is_inside = checker(floor(FRAGCOORD.xy)) + 0.5 < underground;
		color = is_inside ? COLOR.rgb * mix(0.82, 1.16, speck) : above;
		light = vec3(0.0);
		if (is_top && spot.y < WHOLE && underground > 0.0) {
			light = lamps_underground(spot, vec3(0.0), vec2(0.0), pixel, true) * STUB_LIT;
		} else if (underground <= 0.0) {
			light = night_light(spot, vec3(0.0), pixel);
		}
		open = is_inside ? 0.0 : 1.0;
	}
	color = pow(color * (1.0 - SOAKED_DARKER * soaked * (spot.z >= mouth || part == LID ? 1.0 : 0.0)), vec3(2.2));
	// Once it's dark, all that's left of the light from round about is Brighter underground's, which is even.
	ALBEDO = color * (part == GROUND || dot(wall, wall) > 0.1 && !(is_top && spot.y > WHOLE) ? mix(open, 1.0, underground) : open);
	ROUGHNESS = 1.0;
	EMISSION = color * light;
}
