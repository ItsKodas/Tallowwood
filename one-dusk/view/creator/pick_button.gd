class_name PickButton
extends BaseButton

# One choice in a row: a picture in a small box, with a word beside it if it needs one, and orange when it's the one.

# In chunky pixels.
const ROOM := 2
const SIZE := 18

var _picture: Texture2D
var _words := ""


func _init(picture: Texture2D, tip: String, group: ButtonGroup, words := "") -> void:
	_picture = picture
	_words = words
	toggle_mode = true
	button_group = group
	tooltip_text = tip
	focus_mode = Control.FOCUS_NONE
	set_notify_transform(true)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for changed in [mouse_entered, mouse_exited, resized]:
		changed.connect(queue_redraw)
	toggled.connect(func(_is_on): queue_redraw())


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if not is_inside_tree():
		return
	var each := Brush.new(self).each
	custom_minimum_size = (_picture.get_size() + Vector2.ONE * ROOM * 2) * each
	if _words != "":
		custom_minimum_size += Vector2(_words_wide() + each * 9, each * 3)
	queue_redraw()


func _words_wide() -> float:
	return Brush.words_size(_words, -1.0, SIZE).x


func _draw() -> void:
	var brush := Brush.new(self)
	var fill := Strip.HIGHLIGHT if button_pressed else Brush.DARK
	if is_hovered():
		fill = fill.lightened(0.2) if button_pressed else ChunkyButton.LIT
	brush.box(Rect2(Vector2.ZERO, size), fill)
	var drawn := _picture.get_size() * brush.each
	if _words == "":
		brush.picture(_picture, ((size - drawn) / 2.0).round())
		return
	var wide := drawn.x + brush.each * 3 + _words_wide()
	var left := roundf((size.x - wide) / 2.0)
	brush.picture(_picture, Vector2(left, roundf((size.y - drawn.y) / 2.0)))
	brush.words(_words, Vector2(left + wide - _words_wide() / 2.0, size.y / 2.0), SIZE)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and Brush.pixel_font != null:
		queue_redraw()
