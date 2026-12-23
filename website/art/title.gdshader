shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The same road as game/view/title/title_road.gdshader, except that it starts again after `stretch` units, so the website
// can slide one picture past forever.
uniform float stretch = 48.0;
uniform float far_edge = 3.6;
uniform vec3 tar : source_color = vec3(0.3);
uniform vec3 paint : source_color = vec3(0.9);
uniform vec3 gravel : source_color = vec3(0.6);
uniform vec3 grass : source_color = vec3(0.4);
uniform vec3 dry_grass : source_color = vec3(0.6);
uniform float track = 4.85;
uniform vec3 sleeper : source_color = vec3(0.3);
uniform vec3 rail : source_color = vec3(0.7);
varying vec2 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// by is how many patches there are to a unit. Along the road it's the nearest that fits a whole number in a stretch.
float noise(vec2 at, vec2 by) {
	float many = floor(stretch * by.x + 0.5);
	vec2 p = at * vec2(many / stretch, by.y);
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, many);
	float b = mod(i.x + 1.0, many);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 at = spot;
	float rough = noise(at, vec2(5.0));
	float outside = max(-at.y, at.y - far_edge);
	vec3 color = mix(grass, dry_grass, smoothstep(0.42, 0.62, noise(at, vec2(0.7, 1.6)) * 0.65 + rough * 0.35));
	color *= 0.86 + 0.28 * noise(at, vec2(9.0, 5.0));
	if (outside < 0.3 + rough * 0.3) {
		color = gravel * (0.88 + 0.24 * noise(at, vec2(12.0)));
	}
	if (outside < 0.0) {
		color = tar * (0.9 + 0.2 * noise(at, vec2(1.2, 8.0)));
		bool is_edge = abs(abs(at.y - far_edge * 0.5) - far_edge * 0.5 + 0.2) < 0.06;
		bool is_middle = abs(at.y - far_edge * 0.5) < 0.06 && mod(at.x, 3.0) < 1.5;
		color = is_edge || is_middle ? paint : color;
	}
	float off = abs(at.y - track);
	if (off < 0.42 + rough * 0.16) {
		color = gravel * (0.62 + 0.4 * noise(at, vec2(12.0)));
		if (off < 0.34 && mod(at.x, 0.5) < 0.2) {
			color = sleeper;
		}
		if (abs(off - 0.2) < 0.065) {
			color = rail;
		}
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
