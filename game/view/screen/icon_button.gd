class_name IconButton
extends BaseButton

# A button that's only a picture from Icons. Its box shows under the mouse, and turns orange while it's switched on.
# Only the mouse works it, so it never takes WASD, Tab or E.

# In chunky pixels.
const ROOM := 15.0

var _room: float
var picture := "":
	set(value):
		picture = value
		queue_redraw()


func _init(shows: String, room := ROOM) -> void:
	_room = room
	picture = shows
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for changed in [mouse_entered, mouse_exited]:
		changed.connect(queue_redraw)
	toggled.connect(func(_is_on): queue_redraw())


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if is_inside_tree():
		custom_minimum_size = Vector2.ONE * _room * Pixels.of(self)
		queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	if button_pressed or is_hovered():
		brush.box(Rect2(Vector2.ZERO, size), PlainLook.HIGHLIGHT if button_pressed else Brush.DARK)
	var texture := Icons.texture(picture)
	brush.picture(texture, ((size - texture.get_size() * brush.each) / 2.0).round())


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
