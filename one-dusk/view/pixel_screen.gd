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
const BACKDROP_AWAY := 105.0

var world := SubViewport.new()
# How many times closer than usual. A whole number, so cells stay whole pixels.
var closer := 1:
	set(value):
		closer = value
		if is_inside_tree():
			_fit()

# Nothing is drawn while something else covers all of it.
var rests := false:
	set(value):
		if rests != value:
			rests = value
			world.render_target_update_mode = SubViewport.UPDATE_DISABLED if value else SubViewport.UPDATE_ALWAYS

var _camera := Camera3D.new()
var _backdrop := MeshInstance3D.new()
var _rain := ColorRect.new()
var _finish := ColorRect.new()
var _each_unit := 20.0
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
	_camera.basis = Iso.camera_basis()
	world.add_child(_camera)
	_camera.add_child(_outline())
	_add_backdrop()
	_add_flat_layers()
	add_child(world)
	texture = world.get_texture()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# Once a frame, with the spot to have in the middle.
func look_at_spot(spot: Vector3) -> void:
	var snapped := Iso.snap(spot, _each_unit)
	_left_over = snapped.left_over
	_camera.position = snapped.at + _camera.basis.z * CAMERA_AWAY
	var seen: Vector3 = _camera.basis.inverse() * snapped.at * _each_unit
	var scrolled := Vector2(roundf(seen.x), roundf(seen.y))
	for layer in [_rain.material, _finish.material, _backdrop.material_override]:
		layer.set_shader_parameter("scrolled", scrolled)
	var each := SHRINK * _window_scale()
	position = -(Vector2.ONE * SPARE + _left_over) * each
	size = Vector2(world.size) * each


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


func show_light(light: Dictionary) -> void:
	var backdrop := _backdrop.material_override as ShaderMaterial
	for name in ["sky", "horizon", "stars"]:
		backdrop.set_shader_parameter(name, light[name])
	backdrop.set_shader_parameter("land", (light.ambient as Color).lerp(Color("8a5a3c"), 0.45) * lerpf(0.75, 0.3, light.lamps))
	backdrop.set_shader_parameter("sunk", 44.0 - light.sun_height * 3.4 if light.sun_height < 30.0 else -200.0)
	backdrop.set_shader_parameter("sun_shows", 0.0 if light.rain or light.lamps > 0.0 and light.sun_energy <= 0.0 else 1.0)
	backdrop.set_shader_parameter("clouds", 0.9 if light.rain else 0.15)
	_rain.visible = light.rain
	(_rain.material as ShaderMaterial).set_shader_parameter("strength", 1.0)


func _fit() -> void:
	var window := get_window().size
	var small := Vector2i((Vector2(window) / SHRINK).ceil()) + Vector2i.ONE * SPARE * 2
	world.size = small.max(Vector2i.ONE * 16)
	_each_unit = Iso.pixels_per_unit(window.y / SHRINK) * closer
	_camera.size = world.size.y / _each_unit
	for layer in [_rain, _finish]:
		layer.size = world.size
	_rain.material.set_shader_parameter("pixels", Vector2(world.size))
	(_backdrop.mesh as QuadMesh).size = Vector2(world.size) / _each_unit
	_backdrop.material_override.set_shader_parameter("pixels", Vector2(world.size))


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


func _add_backdrop() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://view/backdrop.gdshader")
	_backdrop.mesh = QuadMesh.new()
	_backdrop.material_override = material
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_backdrop.position.z = -BACKDROP_AWAY
	_camera.add_child(_backdrop)


func _add_flat_layers() -> void:
	var layer := CanvasLayer.new()
	world.add_child(layer)
	for rect in [_rain, _finish]:
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.material = ShaderMaterial.new()
		layer.add_child(rect)
	_rain.material.shader = preload("res://view/rain.gdshader")
	_finish.material.shader = preload("res://view/finish.gdshader")
	_finish.material.set_shader_parameter("nearest_color", Palette.kept_colors())
