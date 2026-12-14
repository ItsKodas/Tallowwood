class_name TitlePicture
extends Control

# The sign from the title screen, small enough to sit over what there is to fill in.

const WORDS := Brand.SIGN[0] + " " + Brand.SIGN[1]
const LETTER := Vector2i(9, 13)
const THICK := 3.0
const GAP := 2
const PAD := Vector2i(7, 6)

var _texture: ImageTexture


func _init() -> void:
	var board := Vector2i(SignLetters.width(WORDS, LETTER, GAP), LETTER.y) + PAD * 2
	var image := Image.create_empty(board.x, board.y, false, Image.FORMAT_RGBA8)
	TitleSign.plate(image, Rect2i(Vector2i.ZERO, board), TitleSign.GREEN, TitleSign.WHITE, 1)
	SignLetters.write(image, WORDS, PAD, LETTER, GAP, THICK, TitleSign.WHITE)
	_texture = ImageTexture.create_from_image(image)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size = _texture.get_size() * Pixels.of(self)
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, custom_minimum_size), false)
