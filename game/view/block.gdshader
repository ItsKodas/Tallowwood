shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Wherever this covers a person, they can't be seen any more.
stencil_mode write, compare_always, 0;

#include "block.gdshaderinc"
