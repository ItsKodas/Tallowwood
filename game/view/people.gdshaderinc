// Light goes most of the way round people, and never bleaches them, so a face is one color with a little shade.
uniform float softly = 0.0;
uniform float sunlit = 1.0;

void light() {
	float facing = dot(NORMAL, LIGHT);
	float much = mix(clamp(facing, 0.0, 1.0), facing * 0.35 + 0.65, softly) * sunlit;
	DIFFUSE_LIGHT += much * ATTENUATION * LIGHT_COLOR / PI;
}
