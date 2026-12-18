class_name PlaceSwitch
extends BaseButton

# One switch for Place and Take down, in the tray's chunky style. The half that's on is lit and has the knob, and the key
# cap on the end says X flips it. Pressing it anywhere flips it. With neither on, as for Move and Roof, both halves are dark.

const PAD := Vector2(8.0, 6.0)
const ICON_PAD := Vector2(5.0, 6.0)
# The knob is this many chunky pixels across.
const KNOB := 2.0
const KNOB_GAP := 5.0
const HALVES := [BuildMode.PLACE, BuildMode.TAKE_DOWN]
const WORDS := {BuildMode.PLACE: "Place", BuildMode.TAKE_DOWN: "Take down"}
const ICONS := {BuildMode.PLACE: "plus", BuildMode.TAKE_DOWN: "bin"}
const KEY := [{"key": "X"}]

# Which half is on: Place, Take down, or "" for neither.
var on := "":
	set(value):
		on = value
		queue_redraw()
# Icons instead of words.
var is_short := false:
	set(value):
		is_short = value
		_fit()


func _init(short := false) -> void:
	is_short = short
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tooltip_text = "Place or Take down"
	for changed in [mouse_entered, mouse_exited, button_down, button_up, resized]:
		changed.connect(queue_redraw)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# What pressing it, or X, switches to.
func flipped() -> String:
	return BuildMode.PLACE if on == BuildMode.TAKE_DOWN else BuildMode.TAKE_DOWN


func _pad() -> Vector2:
	return ICON_PAD if is_short else PAD


func _parts(half: String) -> Array:
	return [{"icon": ICONS[half]}] if is_short else [{"words": WORDS[half]}]


# Both halves are as wide as the wider one, so the knob moving never changes the size.
func _half_size(brush: Brush) -> Vector2:
	var most := Vector2.ZERO
	for half in HALVES:
		most = most.max(brush.line_size(_parts(half)))
	return (most + _pad() * 2.0 + Vector2(KNOB * brush.each + KNOB_GAP, 0.0)).ceil()


func _fit() -> void:
	if not is_inside_tree():
		return
	var brush := Brush.new(self)
	var half := _half_size(brush)
	custom_minimum_size = Vector2(half.x * 2.0 + Brush.BEFORE_KEY + brush.line_size(KEY).x, half.y).ceil()
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	self_modulate = ChunkyButton.CANT if disabled else Color.WHITE
	var half := _half_size(brush)
	half.y = size.y
	for i in HALVES.size():
		var name: String = HALVES[i]
		var rect := Rect2(Vector2(half.x * i, 0.0), half)
		var is_lit := name == on
		var fill := PlainLook.HIGHLIGHT if is_lit else Brush.DARK
		if is_hovered() and not disabled:
			fill = fill.lightened(0.2) if is_lit else ChunkyButton.LIT
		var ink := Brush.DARK if is_lit else Brush.LIGHT
		brush.box(rect, fill)
		var words := brush.line_size(_parts(name))
		var knob := Vector2.ONE * KNOB * brush.each
		var at := rect.position + ((rect.size - words - Vector2(knob.x + KNOB_GAP, 0.0)) / 2.0).round()
		if is_lit:
			draw_rect(Rect2(Brush.snapped_on(self, at + Vector2(0.0, roundf((words.y - knob.y) / 2.0))), knob), Brush.DARK)
		brush.line(_parts(name), at + Vector2(knob.x + KNOB_GAP, 0.0), ink)
	var keys := brush.line_size(KEY)
	brush.line(KEY, Vector2(half.x * 2.0 + Brush.BEFORE_KEY, roundf((size.y - keys.y) / 2.0)))


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
