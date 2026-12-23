class_name PickButton
extends BaseButton

# One choice in a row: a picture in a small box, with an orange frame when it's the one. With a word beside the picture,
# it goes orange all over.

# In chunky pixels.
const ROOM := 2
# Around small pictures, so the frame doesn't touch them.
const SWATCH_ROOM := 4
const SWATCH := 5
const FRAME := 2.0

var _picture: Texture2D
var words := ""


func _init(picture: Texture2D, tip: String, group: ButtonGroup, says := "") -> void:
	_picture = picture
	words = says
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
	custom_minimum_size = (_picture.get_size() + Vector2.ONE * (SWATCH_ROOM if _picture.get_height() == SWATCH else ROOM) * 2) * each
	if words != "":
		custom_minimum_size += Vector2(_words_wide() + each * 9, each * 3)
	queue_redraw()


func _words_wide() -> float:
	return Brush.words_size(words, -1.0, Brush.AS_ICONS).x


func _draw() -> void:
	var brush := Brush.new(self)
	var all := Rect2(Vector2.ZERO, size)
	var drawn := _picture.get_size() * brush.each
	var orange := PlainLook.HIGHLIGHT.lightened(0.2) if is_hovered() else PlainLook.HIGHLIGHT
	var dark := ChunkyButton.LIT if is_hovered() and not button_pressed else Brush.DARK
	brush.box(all, orange if button_pressed else dark)
	if words == "":
		if button_pressed:
			draw_rect(all.grow(-brush.each * (FRAME + 1.0)), dark)
		brush.picture(_picture, ((size - drawn) / 2.0).round())
		return
	var ink := Brush.DARK if button_pressed else Brush.LIGHT
	var wide := drawn.x + brush.each * 3 + _words_wide()
	var left := roundf((size.x - wide) / 2.0)
	# The pictures beside words are all one color.
	brush.picture(_picture, Vector2(left, roundf((size.y - drawn.y) / 2.0)), Color.WHITE if ink == Brush.LIGHT else ink)
	brush.words(words, Vector2(left + wide - _words_wide() / 2.0, size.y / 2.0), Brush.AS_ICONS, ink)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
