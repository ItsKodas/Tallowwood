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
# How many units of the map fit from top to bottom, closest first. A game starts at START.
const ZOOMS := [7.0, 9.0, 11.5, 15.0, 20.0, 27.0]
const START := 15.0
# Looking straight down shows about half as much land top to bottom, so there are two more steps out, each this much more.
const TOP_DOWN_STEP := 1.35
# From a corner, this many quarter turns more has the tiles square to the screen. See _square_eighth.
const SQUARES := -0.5
# The layer nothing's on, that only the game's own cameras leave out: it's how the shaders tell them from a little picture's, which is
# never dark because I'm down the mine. NOT_IN_PICTURES in underground.gdshaderinc.
const NOT_IN_PICTURES := 20
# In first person: how much is seen from top to bottom, in degrees, and how near and far.
const SEES := 65.0
const SEES_FROM := 0.04
const SEES_TO := 220.0

var world := SubViewport.new()
# Nothing is drawn while something else covers all of it.
var rests := false:
	set(value):
		if rests != value:
			rests = value
			_set_updating()
# The picture there is stays up a moment longer, as it's all in view and hardly moving: see BigMap.holds_still.
var is_held := false:
	set(value):
		if is_held != value:
			is_held = value
			_set_updating()
# The map covers it, so it isn't drawn. Apart from rests, so nothing else can undo it.
var is_covered := false:
	set(value):
		if is_covered != value:
			is_covered = value
			_set_updating()

# The serving windows in front of the room I'm in, in a world of their own, and the picture of them.
var _walls := SubViewport.new()
var _walls_camera := Camera3D.new()
var _walls_picture := TextureRect.new()

var _camera := Camera3D.new()
# Rain, over everything else in the world, and lightning. Both are under the finish, so they're in the game's few colors too. There are two
# kinds of rain and only one shows: _rain while I'm indoors at all, which knows what to keep dry, and _open_rain otherwise.
var _rain := _over_all(preload("res://view/rainfall.gdshader"), Material.RENDER_PRIORITY_MAX)
var _open_rain := ColorRect.new()
var _is_raining := false
var _is_indoors := false
# In the dark of the mine, a faint line round everyone. It's before anything see-through, as the dark lines are.
var _people_edge := _over_all(preload("res://view/people_edge.gdshader"), Material.RENDER_PRIORITY_MIN + 1)
# It's drawn once with nothing to show, on arriving at the mine, so stepping in doesn't stop for it.
var _has_drawn_edge := false
var _flash := ColorRect.new()
var _finish := ColorRect.new()
var _chunky_finish := ShaderMaterial.new()
var _washed := Color(0.0, 0.0, 0.0, 0.0)
var _each_unit := 20.0
var _zoom := ZOOMS.find(START)
var _left_over := Vector2.ZERO
var _ground_scroll := Vector2.ZERO
# How far towards straight down, from 0 to 1.
var _tip := 0.0
# For the map: how many small pixels a tile is, looking straight down, or 0 for the camera I play with. That one goes on being turned and
# tipped underneath, so it's as it was once the map goes. _above_turn is which way up the map is.
var _above := 0.0
var _above_turn := 0
# Whether it's what I'd see with my own eyes: the console's fpv.
var is_first_person := false
# Off, the world's drawn at the window's own size, in all its colours: the console's hd. Words and panels stay as they are.
var is_chunky := true:
	set(value):
		if is_chunky != value:
			is_chunky = value
			_change_dots()
# How many of the window's pixels each of the picture's is across.
var _shrink := SHRINK
var _outline := _over_all(preload("res://view/outline.gdshader"), Material.RENDER_PRIORITY_MIN)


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
	# Before anything see-through, so fire and lamplight glow over the lines.
	_camera.add_child(_outline)
	_rain.visible = false
	_camera.add_child(_rain)
	_people_edge.visible = false
	_camera.add_child(_people_edge)
	for camera: Camera3D in [_camera, _walls_camera]:
		camera.set_cull_mask_value(NOT_IN_PICTURES, false)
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
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED if rests or is_covered or is_held else SubViewport.UPDATE_ALWAYS


# Which way the camera looks, in eighths of a turn about the vertical. It's only this PC's view: nothing in the world
# turns.
func turn_to(turn: int) -> void:
	Iso.turn = posmod(turn, Iso.TURNS)
	Iso.eighth = _square_eighth() * _tip
	glide(Iso.turn)
	if is_inside_tree():
		_fit()


# The camera partway round, in eighths of a turn, while everything else stays at Iso.turn. turn_to finishes it.
func glide(turns: float) -> void:
	Iso.camera_turns = turns
	_aim()


# Straight down for the map, or as I play. The map's own way round is none of Iso's business, but how steep it is is: Houses cuts nothing
# away for a camera that's right overhead.
func _aim() -> void:
	if is_first_person:
		return
	Iso.slope = Iso.TOP_DOWN if is_for_map() else lerpf(Iso.SLOPE, Iso.TOP_DOWN, _tip)
	_camera.basis = Iso.camera_basis_at(_above_turn, Iso.TOP_DOWN, SQUARES) if is_for_map() else Iso.camera_basis_at(Iso.camera_turns)
	_walls_camera.basis = _camera.basis
	# For what goes thin or is cut away in front of me. See thin.gdshaderinc.
	RenderingServer.global_shader_parameter_set("to_camera", _camera.basis.z)


# The map's camera: straight above, square to the tiles, with this many small pixels to a tile, and a corner view's turn for which way up it
# is. 0 for the tile puts back the camera I play with, just as it was.
func look_from_above(tile: float, turn := 0) -> void:
	if _above == tile and _above_turn == turn:
		return
	_above = tile
	_above_turn = turn
	_aim()
	if is_inside_tree():
		_fit()


# First person, from an eye in the world: facing is which way on the map, as people's is, and tilt how far up, in radians. The view I play with
# goes on underneath, so look_down() puts it back as it was.
func look_out(eye: Vector3, facing: float, tilt: float) -> void:
	if not is_first_person:
		is_first_person = true
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = SEES
		_camera.near = SEES_FROM
		_camera.far = SEES_TO
		# The ground's far edge would be all lines.
		_outline.visible = false
		_rain.material_override.set_shader_parameter("looks_out", true)
	Iso.eyes = Basis(Vector3.UP, -facing - PI / 2.0) * Basis(Vector3.RIGHT, tilt)
	_camera.basis = Iso.eyes
	_camera.position = eye
	RenderingServer.global_shader_parameter_set("to_camera", _camera.basis.z)
	# As near as the finish's pattern can stay with what's behind it as I look round.
	var each := world.size.y / 2.0 / tan(deg_to_rad(SEES) / 2.0)
	_scroll(Vector2(roundf(facing * each), roundf(tilt * each)))
	_left_over = Vector2.ZERO
	_put_picture()


func look_down() -> void:
	if not is_first_person:
		return
	is_first_person = false
	Iso.eyes = null
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = _walls_camera.near
	_camera.far = FAR
	_outline.visible = true
	_rain.material_override.set_shader_parameter("looks_out", false)
	_aim()
	_fit()


# A picture of the whole stop from straight above, for the phone's maps, at this many small pixels a tile. The world has to be lit for it
# first. It's drawn off the screen and only it is: the game's own picture stays as it is, and what every shader's told goes back after.
# RenderingServer.frame_post_draw goes off for it too, part way through a frame.
func take_from_above(picture: StopPicture, dots: int) -> void:
	picture.fit(dots)
	var scrolled := picture.scrolled()
	RenderingServer.global_shader_parameter_set("to_camera", Vector3.UP)
	RenderingServer.global_shader_parameter_set("ground_scroll", Vector2(scrolled.x, -scrolled.y))
	RenderingServer.global_shader_parameter_set("dots_across", 1.0)
	# What covers the game's own picture covers any camera's in this world: the dark lines are wanted, and the rain isn't.
	var covers := {_outline: true, _rain: false, _people_edge: false}
	var was := covers.keys().map(func(one: MeshInstance3D) -> bool: return one.visible)
	for one: MeshInstance3D in covers:
		one.visible = covers[one]
	# Kept out of it by the server alone, so they're drawn again as they were set to be.
	var others: Array[SubViewport] = [world, _walls]
	for other in others:
		RenderingServer.viewport_set_update_mode(other.get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_DISABLED)
	RenderingServer.force_draw(false)
	for other in others:
		RenderingServer.viewport_set_update_mode(other.get_viewport_rid(), other.render_target_update_mode as RenderingServer.ViewportUpdateMode)
	for i in was.size():
		covers.keys()[i].visible = was[i]
	RenderingServer.global_shader_parameter_set("to_camera", _camera.basis.z)
	RenderingServer.global_shader_parameter_set("ground_scroll", _ground_scroll)
	RenderingServer.global_shader_parameter_set("dots_across", float(SHRINK) / _shrink)


# Who takes it, for Main to keep. It's in the game's own world.
func make_picture() -> StopPicture:
	var paint := ShaderMaterial.new()
	paint.shader = _chunky_finish.shader
	paint.set_shader_parameter("nearest_color", _chunky_finish.get_shader_parameter("nearest_color"))
	var out := StopPicture.new(paint)
	world.add_child(out)
	return out


func is_for_map() -> bool:
	return _above > 0.0


# From 0, as we play, to 1, straight down and square to the tiles. Past halfway the tiles count as square.
func tip(amount: float) -> void:
	var was_square := is_square()
	_tip = clampf(amount, 0.0, 1.0)
	Iso.eighth = _square_eighth() * _tip
	_zoom = mini(_zoom, zooms().size() - 1)
	glide(Iso.camera_turns)
	if is_inside_tree() and is_square() != was_square:
		_fit()


# From a corner, looking down turns an eighth back, anticlockwise, half a quarter, to have the tiles square, and from the
# first view that leaves the highway along the bottom. Straight on they already are.
func _square_eighth() -> float:
	return SQUARES if posmod(Iso.turn, 2) == 0 else 0.0


func is_square() -> bool:
	return _tip > 0.5


# The zoom steps there are now: two more out while looking down.
func zooms() -> Array:
	if not is_square():
		return ZOOMS
	var last: float = ZOOMS.back()
	return ZOOMS + [last * TOP_DOWN_STEP, last * TOP_DOWN_STEP * TOP_DOWN_STEP]


# Once a frame, with the spot to have in the middle.
func look_at_spot(spot: Vector3) -> void:
	if is_first_person:
		return
	var snapped := Iso.snap(spot, _each_unit, _camera.basis)
	_left_over = snapped.left_over
	_camera.position = snapped.at + _camera.basis.z * CAMERA_AWAY
	_walls_camera.position = _camera.position
	var seen: Vector3 = _camera.basis.inverse() * snapped.at * _each_unit
	_scroll(Vector2(roundf(seen.x), roundf(seen.y)))
	_put_picture()


# The haze over the whole picture: its colour, with how much of it as the alpha.
func wash(by: Color) -> void:
	if by != _washed:
		_washed = by
		_finish.material.set_shader_parameter("wash", Vector4(by.r, by.g, by.b, by.a))


# How far the picture's gone, in small pixels right and up, for the patterns that stay with the ground.
func _scroll(scrolled: Vector2) -> void:
	for layer in [_rain.material_override, _open_rain.material, _chunky_finish]:
		layer.set_shader_parameter("scrolled", scrolled)
	# The same for the light at night, on every surface. See night.gdshaderinc.
	_ground_scroll = Vector2(scrolled.x, -scrolled.y)
	RenderingServer.global_shader_parameter_set("ground_scroll", _ground_scroll)


func _put_picture() -> void:
	var each := _shrink * _window_scale()
	position = -(Vector2.ONE * SPARE + _left_over) * each
	size = Vector2(world.size) * each


# walls is the serving windows that have gone from in front of the room I'm in, and gone is how far, from 0 to 1.
func show_through(walls: Node3D, gone: float) -> void:
	if walls.get_parent() == null:
		_walls.add_child(walls)
	_walls_picture.visible = gone > 0.0
	_walls_picture.material.set_shader_parameter("gone", gone)
	_walls.render_target_update_mode = SubViewport.UPDATE_ALWAYS if gone > 0.0 and not rests and not is_covered else SubViewport.UPDATE_DISABLED


# Indoors, no rain falls on the room I'm in: room has a white pixel for each of its tiles, and shut is how far in I am, from
# 0 to 1. It still falls on everything else. See rainfall.gdshader.
func keep_rain_out(room: Texture2D, shut: float) -> void:
	_rain.material_override.set_shader_parameter("room", room)
	_rain.material_override.set_shader_parameter("shut", shut)
	_is_indoors = shut > 0.0
	_pick_rain()


# amount is how much rain shows, from 0 to 1, and density how many streaks fall.
func rain(amount: float, density: float) -> void:
	for paint: ShaderMaterial in [_rain.material_override, _open_rain.material]:
		paint.set_shader_parameter("strength", amount)
		paint.set_shader_parameter("density", density)
	_is_raining = amount > 0.0
	_pick_rain()


# The next picture has the indoor rain in it with none falling, as the first time it's drawn stops the game a moment. For while nobody can
# see: rain() and keep_rain_out() put it right the frame after.
func ready_indoor_rain() -> void:
	_rain.material_override.set_shader_parameter("strength", 0.0)
	_rain.visible = true


func _pick_rain() -> void:
	_rain.visible = _is_raining and _is_indoors
	_open_rain.visible = _is_raining and not _is_indoors


# A faint line round everyone, for the dark: people is where they stand, and dark how dark it is, from 0 to 1.
func edge_people(people: Array, dark: float) -> void:
	_people_edge.visible = not people.is_empty() and (dark > 0.0 or not _has_drawn_edge)
	if not _people_edge.visible:
		return
	_has_drawn_edge = true
	var spots := PackedVector4Array()
	for at: Vector2 in people.slice(0, Session.MOST_PLAYERS):
		spots.append(Vector4(at.x, 0.0, at.y, dark))
	var count := spots.size()
	spots.resize(Session.MOST_PLAYERS)
	_people_edge.material_override.set_shader_parameter("people", spots)
	_people_edge.material_override.set_shader_parameter("count", count)


# How bright a flash of lightning is, from 0 to 1.
func lightning(flash: float) -> void:
	_flash.material.set_shader_parameter("flash", flash)
	_flash.visible = flash > 0.0


# The spot this high up that's under a place in the window, on the map.
func on_level(at: Vector2, high: float) -> Vector2:
	var ground := on_ground(at)
	var towards := _camera.basis.z
	return ground + Vector2(towards.x, towards.z) * high / towards.y


# Where something in the world is in the window, for putting text on it.
func on_screen(spot: Vector3) -> Vector2:
	return position + _camera.unproject_position(spot) * _shrink * _window_scale()


# Where something's heard from, across the window. In first person what's behind me has no place in it, but it's still to one side of me.
func heard_at(spot: Vector3) -> Vector2:
	if not is_first_person:
		return on_screen(spot)
	var across := (spot - _camera.position).slide(Vector3.UP).normalized().dot(_camera.basis.x)
	return get_viewport_rect().size * Vector2(0.5 + across * 0.5, 0.5)


# The other way: the spot on the ground under a place in the window, on the map.
func on_ground(at: Vector2) -> Vector2:
	var seen := (at - position) / (_shrink * _window_scale())
	var from := _camera.project_ray_origin(seen)
	var towards := _camera.project_ray_normal(seen)
	var ground := from - towards * from.y / towards.y
	return Vector2(ground.x, ground.z)


# The line from the camera through a place in the window: [from, towards].
func line_through(at: Vector2) -> Array:
	var seen := (at - position) / (_shrink * _window_scale())
	return [_camera.project_ray_origin(seen), _camera.project_ray_normal(seen)]


# Half the screen's width and height, in units, measured square on to the camera.
func half_seen() -> Vector2:
	return Vector2(world.size) / _each_unit / 2.0


# Which way the camera faces. It glides round as the view turns.
func camera_facing() -> Basis:
	return _camera.basis


# One step closer or further, if there is one.
func zoom(closer: int) -> void:
	_zoom = clampi(_zoom - closer, 0, zooms().size() - 1)
	_fit()


# How many units fit from top to bottom now.
func view_height() -> float:
	return zooms()[_zoom]


# How many of the picture's chunky dots a unit is, along the front of something turned this far, and up. See Builds.sign_dots.
func sign_dots(facing: float) -> Vector2:
	var each := _each_unit * _shrink / SHRINK
	var across := absf(Iso.right().dot(Vector2.from_angle(facing)))
	# Seen from its end there's nothing to read.
	return Vector2(each * (across if across > 0.5 else sqrt(0.5)), each * cos(Iso.SLOPE))


# How big something a unit high is in the window.
func unit() -> float:
	return _each_unit * _shrink * _window_scale()


func _fit() -> void:
	var window := get_window().size
	var small := Vector2i((Vector2(window) / _shrink).ceil()) + Vector2i.ONE * SPARE * 2
	world.size = small.max(Vector2i.ONE * 16)
	_walls.size = world.size
	_walls_picture.size = world.size
	# As much of the land either way, however many dots it's drawn with.
	_each_unit = (_above if is_for_map() else Iso.pixels_per_unit(window.y / SHRINK, zooms()[_zoom], is_square())) * SHRINK / _shrink
	_camera.size = world.size.y / _each_unit
	_walls_camera.size = _camera.size
	_finish.size = world.size
	_flash.size = world.size
	_open_rain.size = world.size


func _fine_finish() -> ShaderMaterial:
	return Blocks.keep("fine finish", func() -> ShaderMaterial:
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/fine_finish.gdshader")
		out.set_shader_parameter("soft_color", Palette.soft_colors(Palette.GREENS))
		return out)


func _change_dots() -> void:
	_shrink = SHRINK if is_chunky else 1
	RenderingServer.global_shader_parameter_set("dots_across", float(SHRINK) / _shrink)
	_finish.material = _chunky_finish if is_chunky else _fine_finish()
	_finish.material.set_shader_parameter("wash", Vector4(_washed.r, _washed.g, _washed.b, _washed.a))
	# Not the walls' own picture: walls_over.gdshader needs its edges clean.
	world.msaa_3d = Viewport.MSAA_DISABLED if is_chunky else Viewport.MSAA_4X
	if is_inside_tree():
		_fit()
	# It's a new size, so it's empty until it's drawn, even while it's not being kept up.
	if world.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		world.render_target_update_mode = SubViewport.UPDATE_ONCE


# The window stretches text and panels with its height, so real pixels are a fraction of a unit here.
func _window_scale() -> float:
	return get_viewport_rect().size.y / get_window().size.y


# Covers the whole picture, in front of the camera. priority says when it's drawn, among everything else that's see-through.
func _over_all(shader: Shader, priority: int) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	out.material_override = material
	out.extra_cull_margin = 16384.0
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position.z = -1.0
	return out


func _add_flat_layers() -> void:
	var layer := CanvasLayer.new()
	world.add_child(layer)
	_finish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finish.material = _chunky_finish
	_finish.material.shader = preload("res://view/finish.gdshader")
	_finish.material.set_shader_parameter("nearest_color", Palette.kept_colors(Palette.GREENS))
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.material = ShaderMaterial.new()
	_flash.material.shader = preload("res://view/lightning.gdshader")
	_flash.visible = false
	_open_rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_open_rain.material = ShaderMaterial.new()
	_open_rain.material.shader = preload("res://view/rain_flat.gdshader")
	_open_rain.visible = false
	layer.add_child(_open_rain)
	layer.add_child(_flash)
	layer.add_child(_finish)
	_walls_picture.material = ShaderMaterial.new()
	_walls_picture.material.shader = preload("res://view/walls_over.gdshader")
	_walls_picture.texture = _walls.get_texture()
	_walls_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_walls_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_walls_picture.visible = false
	layer.add_child(_walls_picture)
