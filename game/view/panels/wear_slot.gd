class_name WearSlot
extends BaseButton

# One thing I'm wearing or have with me, with what it's called underneath. Empty ones are only a word. Only one with a key does
# anything when it's pressed. One without a caption is only its box, and says what it's called when pointed at.

const CELLS := Vector2i(25, 25)
const BELOW := 16.0

var _picture: Texture2D
var _caption: String
var _key: String
# Small pictures, like a backpack's icon, are drawn bigger to fill the box like the clothes do.
var _scale := 1.0
# How big the box is, in chunky pixels. A backpack's doubled icon needs a little more.
var cells := CELLS
# Whether what it's called is written under it. Without, the tooltip starts with it.
var captioned := true:
	set(value):
		captioned = value
		_show_tip()
		if is_node_ready():
			_fit()
var _tip := ""


func _init(caption: String, picture: Texture2D, tip: String, key := "") -> void:
	_caption = caption
	_picture = picture
	_key = key
	_tip = tip
	_show_tip()
	disabled = key == ""
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for changed in [mouse_entered, mouse_exited, resized]:
		changed.connect(queue_redraw)


func show_picture(picture: Texture2D, tip: String, scale := 1.0) -> void:
	_picture = picture
	_scale = scale
	_tip = tip
	_show_tip()
	queue_redraw()


# The same picture, drawn bigger or smaller, as for a box that's been shrunk.
func scale_picture(scale: float) -> void:
	_scale = scale
	queue_redraw()


func _show_tip() -> void:
	tooltip_text = _tip if captioned else _caption if _tip == "" else "%s: %s" % [_caption, _tip]


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var box := Vector2(cells) * Pixels.of(self)
	if not captioned:
		custom_minimum_size = box.ceil()
	else:
		custom_minimum_size = Vector2(maxf(box.x, Brush.words_size(_caption, -1.0, Brush.WORDS - 2).x), box.y + BELOW).ceil()
	queue_redraw()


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
	if captioned:
		brush.words(_caption, Vector2(rect.get_center().x, rect.end.y + BELOW / 2.0 + 1.0), Brush.WORDS - 2, Chunky.FAINT)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
