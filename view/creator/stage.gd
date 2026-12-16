class_name Stage
extends Control

# Where you see who you're making: standing on a pallet beside the highway, with the Glass House Mountains behind.
# Drag to turn them, and the wheel goes closer. One small pixel is as big as on the title screen.

const PALLET := Color("b98a5a")
const LAND := 74
const HOUR := 18.0
const TURN_BY_DRAG := 0.011
const TURN_SPEED := 2.6
# How many units of the map the picture is from top to bottom, and how high its middle is.
const WHOLE := {"high": 2.45, "middle": 0.8}
const FACE := {"high": 0.98, "middle": 1.5}
# How much of WHOLE is below their feet, for when it has to show more to fit them in.
const UNDER := 0.173
# How many units of the map they need from side to side.
const WIDE := 1.4
const FIRST_TURN := 0.45
const ARROW := """
....WW.
...WWW.
..WWWW.
.WWWWW.
..WWWW.
...WWW.
....WW."""
const GLASS := """
..WWWW...
.W....W..
W......W.
W......W.
W......W.
.W....W..
..WWWWWW.
.......WW
........W"""

var figure := Figure.new()
# -1 or 1 while an arrow's held down.
var turning := 0.0
var is_close := false

# The share of the screen that's theirs, from the left. The rest is under what there is to choose.
var _room := 0.5
var _buttons: HBoxContainer
var _world := SubViewport.new()
var _camera := Camera3D.new()
var _spinner := Node3D.new()
var _picture := TextureRect.new()
# Each is {rect, up, behind}: how far it stands above the land, and which part of it is behind them, in small pixels.
var _layers: Array[Dictionary] = []
var _sky := ColorRect.new()
var _turn := FIRST_TURN
var _shown := {"high": WHOLE.high, "middle": WHOLE.middle, "turn": FIRST_TURN}
var _is_dragging := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var light := DayLight.at(HOUR)
	_sky.material = TitleView._material(preload("res://view/title/title_sky.gdshader"))
	_sky.material.set_shader_parameter("high", light.sky)
	_sky.material.set_shader_parameter("low", light.horizon)
	add_child(_sky)
	# Beerwah to one side of them and Coonowrin to the other.
	_add_layer(Peaks.picture(), 50, 438)
	_add_layer(Pines.picture(Vector2i(840, 44), 4, 8.0, 10.0, 0.2, 0.2, 0.15, 5), 14, 200)
	# A row into the dirt, or the sky can show between them.
	_add_layer(Pines.picture(Vector2i(960, 53), 3, 16.0, 17.0, 0.34, 0.0, 0.5, 9), -1, 400)
	_add_layer(_dirt(), -LAND, 200)
	_build_world()
	_picture.texture = _world.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.material = TitleView._material(preload("res://view/creator/stage.gdshader"))
	add_child(_picture)
	for child in get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_buttons()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _process(delta: float) -> void:
	_turn += turning * TURN_SPEED * delta
	var wanted := _wanted()
	var share := 1.0 - exp(-delta * 9.0)
	_shown.high = lerpf(_shown.high, wanted.high, share)
	_shown.middle = lerpf(_shown.middle, wanted.middle, share)
	_shown.turn = lerpf(_shown.turn, _turn, 1.0 - exp(-delta * 16.0))
	_spinner.rotation.y = _shown.turn
	_camera.size = _shown.high
	_camera.position = Vector3(0.0, _shown.middle, 0.0) + _camera.basis.z * 6.0
	_camera.h_offset = (0.5 - _room / 2.0) * _shown.high * _world.size.x / _world.size.y


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_is_dragging = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				is_close = true
			MOUSE_BUTTON_WHEEL_DOWN:
				is_close = false
	elif event is InputEventMouseMotion and _is_dragging:
		# The button can come up over another program.
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_turn += event.relative.x * TURN_BY_DRAG
		else:
			_is_dragging = false


# What's drawn first, one after the other.
func parts() -> Array:
	return get_children().filter(func(part): return part is Control and part != _buttons) + _spinner.get_children()


# For someone new, facing the way they always do at first.
func start() -> void:
	turning = 0.0
	is_close = false
	_is_dragging = false
	_turn = FIRST_TURN
	_shown.turn = FIRST_TURN


# Everything left of this is theirs.
func stand_beside(panel: Control) -> void:
	_room = clampf(panel.get_global_rect().position.x / get_viewport_rect().size.x, 0.1, 1.0)
	_buttons.anchor_left = _room / 2.0
	_buttons.anchor_right = _room / 2.0
	# Dragging still turns them when there isn't room.
	_buttons.visible = panel.get_global_rect().position.x > _buttons.get_combined_minimum_size().x + 12.0
	_fit()


# Where the turning buttons are. Worked out, because they only move there once the frame's over.
func buttons_at() -> Rect2:
	var all := get_viewport_rect().size
	var wide := _buttons.get_combined_minimum_size()
	return Rect2(Vector2(all.x * _room / 2.0 - wide.x / 2.0, all.y - 18.0 - wide.y), wide) if _buttons.visible else Rect2()


# In a narrow window the whole of them has to be smaller to fit.
func _wanted() -> Dictionary:
	if is_close:
		return FACE
	var high := maxf(WHOLE.high, WIDE * _world.size.y / (_world.size.x * _room))
	return {"high": high, "middle": high * (0.5 - UNDER)}


func _add_buttons() -> void:
	var turns := []
	for way in [-1.0, 1.0]:
		var button := ChunkyButton.new([{"picture": Creator.drawn(ARROW, way > 0.0)}])
		button.tooltip_text = "Turn around. You can drag to turn as well"
		button.button_down.connect(func(): turning = way)
		button.button_up.connect(func(): turning = 0.0)
		turns.append(button)
	var closer := ChunkyButton.new([{"picture": Creator.drawn(GLASS)}], func(): is_close = not is_close)
	closer.tooltip_text = "Closer, or the whole figure"
	_buttons = Chunky.row([turns[0], closer, turns[1]], 10)
	_buttons.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_buttons.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_buttons.offset_bottom = -18.0
	_buttons.offset_top = -18.0
	add_child(_buttons)


func _fit() -> void:
	if not is_inside_tree():
		return
	var window := Vector2(get_window().size)
	var each := TitleView.size_of_each(window)
	var unit := each * get_viewport_rect().size.y / window.y
	var cells := Vector2i((window / each).ceil())
	_sky.size = Vector2(cells) * unit
	_sky.material.set_shader_parameter("cells", Vector2(cells))
	_sky.material.set_shader_parameter("ground", float(cells.y - LAND))
	for layer in _layers:
		var high: int = layer.rect.texture.get_height()
		layer.rect.position = Vector2(0.0, (cells.y - LAND - high - layer.up) * unit)
		layer.rect.size = Vector2(cells.x, high) * unit
		layer.rect.material.set_shader_parameter("each", float(each))
		layer.rect.material.set_shader_parameter("cells", Vector2(cells.x, high))
		layer.rect.material.set_shader_parameter("gone", float((layer.behind - roundi(cells.x * _room / 2.0)) * each))
	_world.size = cells
	_picture.size = Vector2(cells) * unit


func _add_layer(picture: Image, up: int, behind: int) -> void:
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(picture)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.material = TitleView._material(preload("res://view/title/title_layer.gdshader"))
	add_child(rect)
	_layers.append({"rect": rect, "up": up, "behind": behind})


# The same for the little heads on the buttons.
static func light_figure(where: SubViewport) -> void:
	var light := {"sun": Color("ffe0c4"), "sun_energy": 0.52, "ambient": Color("d2bccb"), "ambient_energy": 0.33}
	TitleLight.add_to(where, light, Vector3(0.75, 0.75, 0.9), Vector3(0.7, -0.25, -0.8), 0.45)


func _build_world() -> void:
	_world.own_world_3d = true
	_world.transparent_bg = true
	_world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.basis = Basis.looking_at(Vector3(0.0, -0.16, -1.0))
	_world.add_child(_camera)
	light_figure(_world)
	_spinner.add_child(figure)
	var pallet := Blocks.new()
	for i in 5:
		pallet.box(Vector3(0.0, -0.02, -0.36 + i * 0.18), Vector3(0.92, 0.04, 0.13), PALLET.lightened(0.08 * (i % 2)))
	for i in 3:
		pallet.box(Vector3(-0.4 + i * 0.4, -0.085, 0.0), Vector3(0.1, 0.09, 0.84), PALLET.darkened(0.35))
		pallet.box(Vector3(0.0, -0.145, -0.36 + i * 0.36), Vector3(0.92, 0.03, 0.13), PALLET.darkened(0.15))
	_spinner.add_child(pallet.node(Figure.cloth()))
	_world.add_child(_spinner)
	add_child(_world)


# The dirt beside the road, with grass along the far edge.
static func _dirt() -> Image:
	var out := Image.create_empty(600, LAND, false, Image.FORMAT_RGBA8)
	var rough := FastNoiseLite.new()
	rough.seed = 4
	rough.frequency = 0.05
	var dirt := [Color("5c4a3a"), Color("7a5c43"), Color("95704e"), Color("a98159")]
	var grass := [Color("35604a"), Color("5a7a4a"), Color("7f9a55")]
	for x in out.get_width():
		for y in LAND:
			var patch := rough.get_noise_2d(x, y * 2.6) + rough.get_noise_2d(x * 4.0, y * 9.0) * 0.5
			var color: Color = dirt[clampi(roundi(1.6 + patch * 3.0), 0, 3)]
			if y < 9 + patch * 12.0:
				color = grass[clampi(roundi(1.0 + patch * 2.5), 0, 2)]
			out.set_pixel(x, y, color)
	return out
