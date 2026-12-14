class_name SignButton
extends BaseButton

# A button that's a small road sign. It turns yellow under the mouse, and grey means it can't be pressed yet.
# Only the mouse works it, like every other button in the game.

const LETTER := Vector2i(11, 12)
const THICK := 3.0
const GAP := 3
# All of them are as wide as the longest one needs.
const CELLS := Vector2i(83, 22)
const LIT := Color("f4d03f")
const CANT := [Color("3c4756"), Color("83929a")]

var words: String

var _plain: ImageTexture
var _lit: ImageTexture
var _cant: ImageTexture


func _init(says: String, on_press: Callable) -> void:
	words = says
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
	var image := Image.create_empty(CELLS.x, CELLS.y, false, Image.FORMAT_RGBA8)
	TitleSign.plate(image, Rect2i(Vector2i.ZERO, CELLS), fill, ink, 1)
	var letters := words.to_upper()
	SignLetters.write(image, letters, (CELLS - Vector2i(SignLetters.width(letters, LETTER, GAP), LETTER.y)) / 2, LETTER, GAP, THICK, ink)
	return ImageTexture.create_from_image(image)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
