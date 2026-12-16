class_name PixelScreen
extends TextureRect

# Draws the 3D world at a third of the window's size and blows it up with sharp edges.
# The camera only ever stops on whole small pixels, so still things never shimmer. What's left over slides
# the big picture instead, so walking stays smooth. Text goes on top, at full size.

const SHRINK := 3
# Extra pixels around the edge, so sliding never shows a gap.
const SPARE := 1
const CAMERA_AWAY := 45.0
const FAR := 110.0
# How many units of the map fit from top to bottom, closest first.
const ZOOMS := [9.0, 11.5, 15.0, 20.0, 27.0]

var world := SubViewport.new()
# Nothing is drawn while something else covers all of it.
var rests := false:
	set(value):
		if rests != value:
			rests = value
			_set_updating()
# The map covers it, so it isn't drawn. Apart from rests, so nothing else can undo it.
var is_covered := false:
	set(value):
		if is_covered != value:
			is_covered = value
			_set_updating()

# The walls in front of the room I'm in, in a world of their own, and the picture of them.
var _walls := SubViewport.new()
var _walls_camera := Camera3D.new()
var _walls_picture := TextureRect.new()

var _camera := Camera3D.new()
# Rain and lightning, under the finish so they're in the game's few colors too.
var _rain := ColorRect.new()
var _raining := 0.0
var _flash := 0.0
var _finish := ColorRect.new()
# The same as in indoors_only.gdshader.
const MOST_PEOPLE := 16
# Over everything else in the world. It's only there when it's needed.
var _dark := _outline()
var _each_unit := 20.0
var _zoom := 2
var _left_over := Vector2.ZERO


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stretch_mode = TextureRect.STRETCH_SCALE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world.positional_shadow_atlas_size = 0
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = FAR
	world.add_child(_camera)
	_camera.add_child(_outline())
	_dark.material_override.shader = preload("res://view/indoors_only.gdshader")
	_dark.material_override.render_priority = Material.RENDER_PRIORITY_MAX
	_dark.visible = false
	_camera.add_child(_dark)
	_walls.own_world_3d = true
	_walls.transparent_bg = true
	_walls.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_walls.positional_shadow_atlas_size = 0
	_walls_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_walls_camera.far = FAR
	_walls.add_child(_walls_camera)
	# In there, so it's drawn first.
	world.add_child(_walls)
	_add_flat_layers()
	add_child(world)
	texture = world.get_texture()
	turn_to(Iso.turn)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _set_updating() -> void:
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED if rests or is_covered else SubViewport.UPDATE_ALWAYS


# Which way the camera looks, in quarter turns about the vertical. It's only this PC's view: nothing in the world turns.
func turn_to(turn: int) -> void:
	Iso.turn = posmod(turn, 4)
	glide(Iso.turn)
	if is_inside_tree():
		_fit()


# The camera partway round, in quarter turns, while everything else stays at Iso.turn. turn_to finishes it.
func glide(turns: float) -> void:
	Iso.camera_turns = turns
	_camera.basis = Iso.camera_basis_at(turns)
	_walls_camera.basis = _camera.basis
	# For what goes thin or is cut away in front of me. See thin.gdshaderinc.
	RenderingServer.global_shader_parameter_set("to_camera", _camera.basis.z)


# Once a frame, with the spot to have in the middle.
func look_at_spot(spot: Vector3) -> void:
	var snapped := Iso.snap(spot, _each_unit, _camera.basis)
	_left_over = snapped.left_over
	_camera.position = snapped.at + _camera.basis.z * CAMERA_AWAY
	_walls_camera.position = _camera.position
	var seen: Vector3 = _camera.basis.inverse() * snapped.at * _each_unit
	var scrolled := Vector2(roundf(seen.x), roundf(seen.y))
	for layer in [_rain.material, _finish.material]:
		layer.set_shader_parameter("scrolled", scrolled)
	# The same for the light at night, on every surface. See night.gdshaderinc.
	RenderingServer.global_shader_parameter_set("ground_scroll", Vector2(scrolled.x, -scrolled.y))
	var each := SHRINK * _window_scale()
	position = -(Vector2.ONE * SPARE + _left_over) * each
	size = Vector2(world.size) * each


# For being inside a building. See indoors_only.gdshader.
# people is where everyone is who I can see, so nobody's cut in half in the doorway.
# shut is how far in I am, from 0 to 1.
func darken(inside: Texture2D, outlook: Outlook, shut: float, people: Array) -> void:
	_dark.visible = shut > 0.0
	if not _dark.visible:
		return
	var paint: ShaderMaterial = _dark.material_override
	paint.set_shader_parameter("inside", inside)
	paint.set_shader_parameter("people", PackedVector2Array(people.slice(0, MOST_PEOPLE)))
	paint.set_shader_parameter("how_many", mini(people.size(), MOST_PEOPLE))
	paint.set_shader_parameter("outlook", outlook.picture)
	paint.set_shader_parameter("eye", outlook.eye)
	paint.set_shader_parameter("shut", shut)


# walls is everything that's gone from in front of the room I'm in, and gone is how far, from 0 to 1.
func show_through(walls: Node3D, gone: float) -> void:
	if walls.get_parent() == null:
		_walls.add_child(walls)
	_walls_picture.visible = gone > 0.0
	_walls_picture.material.set_shader_parameter("gone", gone)
	_walls.render_target_update_mode = SubViewport.UPDATE_ALWAYS if gone > 0.0 and not rests and not is_covered else SubViewport.UPDATE_DISABLED


# amount is how much rain shows, from 0 to 1, and density how many streaks fall.
func rain(amount: float, density: float) -> void:
	_raining = amount
	_rain.material.set_shader_parameter("strength", amount)
	_rain.material.set_shader_parameter("density", density)
	_rain.visible = _raining > 0.0 or _flash > 0.0


# How bright a flash of lightning is, from 0 to 1.
func lightning(flash: float) -> void:
	_flash = flash
	_rain.material.set_shader_parameter("flash", flash)
	_rain.visible = _raining > 0.0 or _flash > 0.0


# The spot this high up that's under a place in the window, on the map.
func on_level(at: Vector2, high: float) -> Vector2:
	var ground := on_ground(at)
	var towards := _camera.basis.z
	return ground + Vector2(towards.x, towards.z) * high / towards.y


# Where something in the world is in the window, for putting text on it.
func on_screen(spot: Vector3) -> Vector2:
	return position + _camera.unproject_position(spot) * SHRINK * _window_scale()


# The other way: the spot on the ground under a place in the window, on the map.
func on_ground(at: Vector2) -> Vector2:
	var seen := (at - position) / (SHRINK * _window_scale())
	var from := _camera.project_ray_origin(seen)
	var towards := _camera.project_ray_normal(seen)
	var ground := from - towards * from.y / towards.y
	return Vector2(ground.x, ground.z)


# The line from the camera through a place in the window: [from, towards].
func line_through(at: Vector2) -> Array:
	var seen := (at - position) / (SHRINK * _window_scale())
	return [_camera.project_ray_origin(seen), _camera.project_ray_normal(seen)]


# One step closer or further, if there is one.
func zoom(closer: int) -> void:
	_zoom = clampi(_zoom - closer, 0, ZOOMS.size() - 1)
	_fit()


# How big something a unit high is in the window.
func unit() -> float:
	return _each_unit * SHRINK * _window_scale()


func _fit() -> void:
	var window := get_window().size
	var small := Vector2i((Vector2(window) / SHRINK).ceil()) + Vector2i.ONE * SPARE * 2
	world.size = small.max(Vector2i.ONE * 16)
	_walls.size = world.size
	_walls_picture.size = world.size
	_each_unit = Iso.pixels_per_unit(window.y / SHRINK, ZOOMS[_zoom])
	_camera.size = world.size.y / _each_unit
	_walls_camera.size = _camera.size
	_finish.size = world.size
	_rain.size = world.size
	_rain.material.set_shader_parameter("pixels", Vector2(world.size))


# The window stretches text and panels with its height, so real pixels are a fraction of a unit here.
func _window_scale() -> float:
	return get_viewport_rect().size.y / get_window().size.y


func _outline() -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://view/outline.gdshader")
	# Before anything see-through, so fire and lamplight glow over the lines.
	material.render_priority = Material.RENDER_PRIORITY_MIN
	out.material_override = material
	out.extra_cull_margin = 16384.0
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position.z = -1.0
	return out


func _add_flat_layers() -> void:
	var layer := CanvasLayer.new()
	world.add_child(layer)
	_finish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finish.material = ShaderMaterial.new()
	_finish.material.shader = preload("res://view/finish.gdshader")
	_finish.material.set_shader_parameter("nearest_color", Palette.kept_colors(Palette.GREENS))
	_rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain.material = ShaderMaterial.new()
	_rain.material.shader = preload("res://view/rain.gdshader")
	_rain.visible = false
	layer.add_child(_rain)
	layer.add_child(_finish)
	_walls_picture.material = ShaderMaterial.new()
	_walls_picture.material.shader = preload("res://view/walls_over.gdshader")
	_walls_picture.texture = _walls.get_texture()
	_walls_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_walls_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_walls_picture.visible = false
	layer.add_child(_walls_picture)
