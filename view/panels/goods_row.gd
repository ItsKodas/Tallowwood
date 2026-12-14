class_name GoodsRow
extends BaseButton

# One thing that could go on the sign: its picture, its name, what it sells for and how many there are. Orange when it's on.

const HIGH := 44.0
const PAD := 12.0
const PRICE_AT := 0.5

var is_on := false
var stock := 0

var _item: String


func _init(item: String, on_press: Callable) -> void:
	_item = item
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = HIGH
	for changed in [mouse_entered, mouse_exited, resized]:
		changed.connect(queue_redraw)
	pressed.connect(on_press)


func _draw() -> void:
	var brush := Brush.new(self)
	var fill := PlainLook.HIGHLIGHT if is_on else PlainLook.FIELD
	if is_hovered():
		fill = fill.lightened(0.15)
	var ink := Brush.DARK if is_on else Brush.LIGHT
	brush.box(Rect2(Vector2.ZERO, size), fill, Brush.LIGHT if is_on or is_hovered() else PlainLook.FAINT.darkened(0.4))
	var picture := Icons.texture(_item)
	brush.picture(picture, Vector2(PAD, (size.y - picture.get_height() * brush.each) / 2.0))
	var foot := (size.y + Brush.capital()) / 2.0
	Brush.write(self, Things.ITEMS[_item].on_sign, Vector2(PAD * 2.0 + picture.get_width() * brush.each, foot), ink)
	Brush.write(self, "$%d each" % Things.ITEMS[_item].price, Vector2(size.x * PRICE_AT, foot), ink)
	var have := "%d in storage" % stock if stock > 0 else "None yet"
	Brush.write(self, have, Vector2(size.x - PAD - Brush.words_size(have).x, foot), ink if is_on or stock > 0 else Chunky.FAINT)
