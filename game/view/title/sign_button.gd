class_name SignButton
extends BaseButton

# A button that's a small road sign. It turns yellow under the mouse, and grey means it can't be pressed yet.
# Only the mouse works it, like every other button in the game.

# In small pixels. All the big ones are as wide as the longest one needs.
const BIG := {"cells": Vector2i(83, 22), "letter": Vector2i(11, 12), "thick": 3.0, "gap": 3}
# The slimmer ones for New, Load and Co-op, so four fit across the narrowest window. CO-OP's letters need 67.
const SLIM := {"cells": Vector2i(75, 22), "letter": Vector2i(11, 12), "thick": 3.0, "gap": 3}
# A board as tall as the big ones, with the small letters, for a long word.
const LONG := {"cells": Vector2i(96, 22), "letter": Vector2i(7, 7), "thick": 2.0, "gap": 2}
const SMALL := {"cells": Vector2i(45, 15), "letter": Vector2i(7, 7), "thick": 2.0, "gap": 2}
# The small kind, wide enough for eight letters.
const SMALL_WIDE := {"cells": Vector2i(81, 15), "letter": Vector2i(7, 7), "thick": 2.0, "gap": 2}
const LIT := Color("f4d03f")
const CANT := [Color("3c4756"), Color("83929a")]

var words: String
var cells: Vector2i

var _sizes: Dictionary
var _plain: ImageTexture
var _lit: ImageTexture
var _cant: ImageTexture


func _init(says: String, on_press: Callable, sizes := BIG) -> void:
	words = says
	_sizes = sizes
	cells = sizes.cells
	_plain = _board(TitleSign.GREEN, TitleSign.WHITE)
	_lit = _board(LIT, TitleSign.EDGE)
	_cant = _board(CANT[0], CANT[1])
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for changed in [mouse_entered, mouse_exited, button_down, button_up]:
		changed.connect(queue_redraw)
	pressed.connect(on_press)


func _draw() -> void:
	draw_texture_rect(_cant if disabled else _lit if is_hovered() else _plain, Rect2(Vector2.ZERO, size), false)


func _board(fill: Color, ink: Color) -> ImageTexture:
	var image := Image.create_empty(cells.x, cells.y, false, Image.FORMAT_RGBA8)
	TitleSign.plate(image, Rect2i(Vector2i.ZERO, cells), fill, ink, 1)
	var letters := words.to_upper()
	SignLetters.write(image, letters, (cells - Vector2i(SignLetters.width(letters, _sizes.letter, _sizes.gap), _sizes.letter.y)) / 2, _sizes.letter, _sizes.gap, _sizes.thick, ink)
	return ImageTexture.create_from_image(image)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
