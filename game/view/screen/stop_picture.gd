class_name StopPicture
extends SubViewport

# A still picture of the whole stop from straight above, for the phone's maps to draw on: the M map's look, through the same finish, at a
# whole number of small pixels a tile. It's of the same world as the game's own camera sees, so Main dresses the world for it, takes it, and
# puts the world back, all inside one frame: see Main._take_stop_picture.

# How long after something changes it's taken again, so a lot of changes together are one picture, in seconds. Taking
# one costs about three ordinary frames' drawing, so not too soon.
const SETTLES_IN := 2.0
# What only shows at night or in the rain is on this layer, which the game's own camera sees like any other, and the midday picture leaves it out.
const NOT_AT_MIDDAY := 19

# No picture can be bigger than this.
const MOST_ACROSS := 16384.0
# Which way up it is: the same as the M map's stop.
const TURN: int = BigMap.TURNS[Town.STOP]

# How many small pixels a tile is in the picture there is, or 0 for none.
var dots := 0
# How long till it's taken again, or INF while nothing's changed.
var until_taken := INF

var _camera := Camera3D.new()
var _finish := ColorRect.new()


# finish is the paint that makes it the game's few colours.
func _init(finish: ShaderMaterial) -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	positional_shadow_atlas_size = 0
	size = Vector2i.ONE * 2
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = PixelScreen.FAR
	_camera.basis = Iso.camera_basis_at(TURN, Iso.TOP_DOWN, PixelScreen.SQUARES)
	_camera.set_cull_mask_value(PixelScreen.NOT_IN_PICTURES, false)
	_camera.set_cull_mask_value(NOT_AT_MIDDAY, false)
	var middle := MapView.AREA.get_center()
	_camera.position = Vector3(middle.x, 0.0, middle.y) + _camera.basis.z * PixelScreen.CAMERA_AWAY
	add_child(_camera)
	_finish.material = finish
	# Bigger than any picture and never changed, as a new size would only be drawn at the end of the frame, after the picture's taken.
	_finish.size = Vector2.ONE * MOST_ACROSS
	_finish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.add_child(_finish)
	add_child(layer)


# As big as the whole of the map at this many small pixels a tile. The next drawing of the world has this in it too.
func fit(to_dots: int) -> void:
	dots = to_dots
	until_taken = INF
	size = Vector2i(MapView.AREA.size) * dots
	_camera.size = size.y / float(dots)
	_finish.material.set_shader_parameter("scrolled", scrolled())
	render_target_update_mode = SubViewport.UPDATE_ONCE


# How far the picture's middle is from the ground's 0, 0, in small pixels right and up, for the patterns that stay with the ground.
func scrolled() -> Vector2:
	var seen := _camera.basis.inverse() * _camera.position * dots
	return Vector2(roundf(seen.x), roundf(seen.y))


# Something that shows has changed. More changes don't put it off any longer.
func change() -> void:
	if until_taken == INF:
		until_taken = SETTLES_IN


# There's none, and it takes up next to no memory.
func forget() -> void:
	if dots == 0:
		return
	dots = 0
	until_taken = INF
	size = Vector2i.ONE * 2
