class_name WearSlot
extends BaseButton

# One thing I'm wearing or have with me, with what it's called underneath. Empty ones are only a word. Only one with a key does
# anything when it's pressed.

const CELLS := Vector2i(25, 25)
const BELOW := 16.0

var _picture: Texture2D
var _caption: String
var _key: String
# Small pictures, like a backpack's icon, are drawn bigger to fill the box like the clothes do.
var _scale := 1.0
# How big the box is, in chunky pixels. A backpack's doubled icon needs a little more.
var cells := CELLS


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


func show_picture(picture: Texture2D, tip: String, scale := 1.0) -> void:
	_picture = picture
	_scale = scale
	tooltip_text = tip
	queue_redraw()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var box := Vector2(cells) * Pixels.of(self)
	custom_minimum_size = Vector2(maxf(box.x, Brush.words_size(_caption, -1.0, Brush.WORDS - 2).x), box.y + _below()).ceil()
	queue_redraw()


# Room for what it's called. Letters are bigger beside the rest in a small window.
func _below() -> float:
	return maxf(BELOW, Brush.words_size(_caption, -1.0, Brush.WORDS - 2).y)


func _draw() -> void:
	var brush := Brush.new(self)
	var box := Vector2(cells) * brush.each
	var rect := Rect2(Vector2((size.x - box.x) / 2.0, 0.0), box)
	var is_lit := is_hovered() and not disabled
	brush.box(rect, ChunkyButton.LIT if is_lit else PlainLook.FIELD, Brush.LIGHT if is_lit else PlainLook.FAINT.darkened(0.35))
	if _picture != null:
		var wide := _picture.get_size() * brush.each * _scale
		draw_texture_rect(_picture, Rect2((rect.get_center() - wide / 2.0).floor(), wide), false)
	if _key != "":
		brush.words(_key, rect.position + Vector2(5.0, 5.0) * brush.each, Brush.WORDS - 2, Chunky.FAINT)
	brush.words(_caption, Vector2(rect.get_center().x, rect.end.y + _below() / 2.0 + 1.0), Brush.WORDS - 2, Chunky.FAINT)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
