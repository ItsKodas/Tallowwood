class_name GoodsRow
extends BaseButton

# One thing that could go on the sign: its picture, its name, what it sells for and how many there are. Orange when it's on.

const HIGH := 44.0
const PAD := 12.0
const APART := 18.0
# Room for this much, so the columns line up and stay put.
const MOST_STOCK := "999 in storage"

var is_on := false
var stock := 0
var kept := 0
# There's some nearby that drivers can't have.
var is_private := false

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


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# Wide enough for all of its words, which are bigger next to everything else in a small window.
func _fit() -> void:
	var names := _widest(Things.GOODS.map(func(item): return Things.ITEMS[item].on_sign))
	var picture := Icons.texture(_item).get_width() * Brush.new(self).each
	custom_minimum_size.x = ceilf(PAD * 3.0 + picture + names + APART + _prices() + APART + _widest([MOST_STOCK]))
	queue_redraw()


static func _prices() -> float:
	return _widest(Things.GOODS.map(func(item): return "$%d each" % Things.ITEMS[item].price))


static func _widest(all: Array) -> float:
	return all.map(func(words): return Brush.words_size(words).x).max()


func _draw() -> void:
	var brush := Brush.new(self)
	var fill := PlainLook.HIGHLIGHT if is_on else PlainLook.FIELD
	if is_hovered():
		fill = fill.lightened(0.15)
	var ink := Brush.DARK if is_on else Brush.LIGHT
	brush.box(Rect2(Vector2.ZERO, size), fill, Brush.LIGHT if is_on or is_hovered() else PlainLook.FAINT.darkened(0.4))
	var is_gone := is_on and stock <= kept
	var picture := Icons.struck(_item) if is_gone else Icons.texture(_item)
	brush.picture(picture, Vector2(PAD, (size.y - picture.get_height() * brush.each) / 2.0))
	var foot := (size.y + Brush.capital()) / 2.0
	var words: String = Things.ITEMS[_item].on_sign
	var from := Vector2(PAD * 2.0 + picture.get_width() * brush.each, foot)
	Brush.write(self, words, from, ink)
	if is_gone:
		draw_rect(Rect2(from.x - brush.each, roundf(foot - Brush.capital() / 2.0 - brush.each), Brush.words_size(words).x + brush.each * 2.0, brush.each * 2.0), Color("b23a34"))
	Brush.write(self, "$%d each" % Things.ITEMS[_item].price, Vector2(size.x - PAD - _widest([MOST_STOCK]) - APART - _prices(), foot), ink)
	var have := "All private" if stock == 0 and is_private else "Sold out" if stock == 0 and is_on else "None yet" if stock == 0 else "%d, all kept" % stock if stock <= kept else "%d in storage" % stock
	Brush.write(self, have, Vector2(size.x - PAD - Brush.words_size(have).x, foot), ink if is_on or stock > 0 else Chunky.FAINT)
