shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The highway on the title screen, its gravel shoulders and the grass on both sides, going by underneath, with the railway further back.
uniform float gone = 0.0; // how far it has gone, in units of the map
uniform float far_edge = 3.6; // the near edge of the tar is at 0
uniform vec3 tar : source_color = vec3(0.3);
uniform vec3 paint : source_color = vec3(0.9);
uniform vec3 gravel : source_color = vec3(0.6);
uniform vec3 grass : source_color = vec3(0.4);
uniform vec3 dry_grass : source_color = vec3(0.6);
uniform float track = 4.85; // the middle of the railway
uniform vec3 sleeper : source_color = vec3(0.3);
uniform vec3 rail : source_color = vec3(0.7);
varying vec2 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 at = vec2(spot.x - gone, spot.y);
	float rough = noise(at * 5.0);
	float outside = max(-at.y, at.y - far_edge);
	vec3 color = mix(grass, dry_grass, smoothstep(0.42, 0.62, noise(at * vec2(0.7, 1.6)) * 0.65 + rough * 0.35));
	color *= 0.86 + 0.28 * noise(at * vec2(9.0, 5.0));
	if (outside < 0.3 + rough * 0.3) {
		color = gravel * (0.88 + 0.24 * noise(at * 12.0));
	}
	if (outside < 0.0) {
		color = tar * (0.9 + 0.2 * noise(at * vec2(1.2, 8.0)));
		bool is_edge = abs(abs(at.y - far_edge * 0.5) - far_edge * 0.5 + 0.2) < 0.06;
		bool is_middle = abs(at.y - far_edge * 0.5) < 0.06 && mod(at.x, 3.0) < 1.5;
		color = is_edge || is_middle ? paint : color;
	}
	float off = abs(at.y - track);
	if (off < 0.42 + rough * 0.16) {
		color = gravel * (0.62 + 0.4 * noise(at * 12.0));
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
