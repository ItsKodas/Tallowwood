// Straight at the camera, which turns. The same as Iso.camera_basis().z, and PixelScreen.turn_to() sets it. thin.gdshaderinc
// needs it, and so might anything else that's included alongside it.
#ifndef TO_CAMERA_INCLUDED
#define TO_CAMERA_INCLUDED
global uniform vec3 to_camera;
#endif
