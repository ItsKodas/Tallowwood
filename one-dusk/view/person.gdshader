shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Marks where people can be seen. covered.gdshader draws them everywhere else.
stencil_mode write, compare_always, 1;

#include "block.gdshaderinc"
