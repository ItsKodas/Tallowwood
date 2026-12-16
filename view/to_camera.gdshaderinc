// Straight at the camera, which turns. The same as Iso.camera_basis().z, and PixelScreen.turn_to() sets it. Both
// thin.gdshaderinc and cutaway.gdshaderinc need it, and a shader can have both.
#ifndef TO_CAMERA_INCLUDED
#define TO_CAMERA_INCLUDED
global uniform vec3 to_camera;
#endif
