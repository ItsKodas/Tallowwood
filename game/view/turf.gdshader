shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never, shadows_disabled, world_vertex_coords, cull_disabled;

// Short grass, in the ground's own colours. See Turf.
#define TURF
#include "blades.gdshaderinc"
