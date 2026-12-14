class_name TitleStrip
extends SubViewport

# A long picture of something far away, drawn once, for the title screen to slide past. It looks straight at it from
# the side, with the ground along the bottom.

const CAMERA_AWAY := 300.0


# each_unit is how many small pixels one unit of the blocks is.
func _init(what: Blocks, cells: Vector2i, each_unit: float, light: Dictionary) -> void:
	own_world_3d = true
	transparent_bg = true
	positional_shadow_atlas_size = 0
	size = cells
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = cells.y / each_unit
	camera.far = CAMERA_AWAY * 2.0
	camera.position = Vector3(cells.x, cells.y, 0.0) / each_unit / 2.0 + Vector3(0.0, 0.0, CAMERA_AWAY)
	add_child(camera)
	var node := what.node()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	TitleLight.add_to(self, light, Vector3(0.75, 0.5, 0.45), Vector3(0.2, -0.4, -1.0))
