class_name Portrait
extends Control

# Someone up close, as on the character's screen, anywhere a panel wants them. BUST is for talking and WHOLE is head to foot.

# How many units of the map show from top to bottom, and what's in the middle, for a man. Women are a little shorter.
const BUST := {"high": 1.24, "middle": 1.46}
const WHOLE := {"high": 2.12, "middle": 0.97}
const SHORTER := 0.07
# How much more of them is drawn either side, as a share of the width, so an arm or a tool held out is never cut off.
const SPILLS := 0.5
const TURN_BY_DRAG := 0.011

var figure := Figure.new()
# For one that can be turned round by dragging.
var can_turn := false

var _view: Dictionary
var _world := SubViewport.new()
var _camera := Camera3D.new()
var _picture := TextureRect.new()
var _is_dragging := false


func _init(view: Dictionary, size_of_it: Vector2, turn := 0.0) -> void:
	_view = view
	custom_minimum_size = size_of_it
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.own_world_3d = true
	_world.transparent_bg = true
	_world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = view.high
	_world.add_child(_camera)
	Stage.light_figure(_world)
	figure.rotation.y = turn
	_world.add_child(figure)
	add_child(_world)
	_picture.texture = _world.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.material = TitleView._material(preload("res://view/creator/stage.gdshader"))
	add_child(_picture)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()


# Someone's face in a chat is at middle height, so the camera's on it. All of me shows whatever my height.
func wear(look: Dictionary) -> void:
	figure.wear(look.merged({"height": "middle"}, true) if _view == BUST else look)
	_camera.position = Vector3(0.0, _view.middle - (SHORTER if look.gender == "female" else 0.0), 4.0)


# As chunky as the panel around it, however small the window is.
func _fit() -> void:
	if not is_inside_tree():
		return
	var scale := Brush.screen_scale()
	var each := roundi(Pixels.of(self) * scale)
	var spills := ceilf(size.x * SPILLS * scale / each)
	var cells := Vector2i((size * scale / each).ceil()).max(Vector2i.ONE * 8)
	_world.size = cells + Vector2i(roundi(spills) * 2, 0)
	_picture.position = Brush.snapped_on(self, Vector2(-spills * each / scale, 0.0))
	_picture.size = Vector2(_world.size) * each / scale


func _gui_input(event: InputEvent) -> void:
	if not can_turn:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed
		accept_event()
	elif event is InputEventMouseMotion and _is_dragging:
		_is_dragging = event.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
		figure.rotation.y += event.relative.x * TURN_BY_DRAG


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
