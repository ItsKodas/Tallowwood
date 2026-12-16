class_name WearSlot
extends BaseButton

# One thing I'm wearing or have with me, with what it's called underneath. Empty ones are only a word. Only one with a key does
# anything when it's pressed.

const CELLS := Vector2i(25, 25)
const BELOW := 16.0

var _picture: Texture2D
var _caption: String
var _key: String


func _init(caption: String, picture: Texture2D, tip: String, key := "") -> void:
	_caption = caption
	_picture = picture
	_key = key
	tooltip_text = tip
	disabled = key == ""
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for changed in [mouse_entered, mouse_exited, resized]:
		changed.connect(queue_redraw)


func show_picture(picture: Texture2D, tip: String) -> void:
	_picture = picture
	tooltip_text = tip
	queue_redraw()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var box := Vector2(CELLS) * Pixels.of(self)
	custom_minimum_size = Vector2(maxf(box.x, Brush.words_size(_caption, -1.0, Brush.WORDS - 2).x), box.y + BELOW).ceil()
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var box := Vector2(CELLS) * brush.each
	var rect := Rect2(Vector2((size.x - box.x) / 2.0, 0.0), box)
	var is_lit := is_hovered() and not disabled
	brush.box(rect, ChunkyButton.LIT if is_lit else PlainLook.FIELD, Brush.LIGHT if is_lit else PlainLook.FAINT.darkened(0.35))
	if _picture != null:
		brush.picture(_picture, rect.get_center() - _picture.get_size() * brush.each / 2.0)
	if _key != "":
		brush.words(_key, rect.position + Vector2(5.0, 5.0) * brush.each, Brush.WORDS - 2, Chunky.FAINT)
	brush.words(_caption, Vector2(rect.get_center().x, rect.end.y + BELOW / 2.0 + 1.0), Brush.WORDS - 2, Chunky.FAINT)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
