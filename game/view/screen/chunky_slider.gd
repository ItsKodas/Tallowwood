class_name ChunkySlider
extends HSlider

# A small slider in the same chunky pixels as the icons. Only the mouse works it.

# Once a change is over, for keeping it: let go of, or one turn of the wheel.
signal settled

# In chunky pixels.
const LONG := 30.0
const HIGH := 15.0
const TRACK := 4.0
const KNOB := Vector2(5.0, 9.0)
const FILLED := Color("ffd45c")


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	var nothing := StyleBoxEmpty.new()
	for part in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(part, nothing)
	for part in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(part, ImageTexture.new())


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	value_changed.connect(func(_value): queue_redraw())
	drag_ended.connect(func(_changed): settled.emit())
	_fit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# After it's moved.
		settled.emit.call_deferred()


func _fit() -> void:
	custom_minimum_size = Vector2(LONG, HIGH) * Pixels.of(self)
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var each := brush.each
	var track := Rect2(0.0, roundf((size.y - TRACK * each) / 2.0), size.x, TRACK * each)
	brush.box(track)
	var gone := roundf((size.x - KNOB.x * each) * ratio)
	draw_rect(Rect2(track.position + Vector2.ONE * each, Vector2(gone, track.size.y - each * 2.0)), FILLED)
	brush.box(Rect2(Vector2(gone, roundf((size.y - KNOB.y * each) / 2.0)), KNOB * each), Brush.LIGHT, Brush.DARK)


# In pixel letters, like every other tip.
func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
