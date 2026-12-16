class_name TitlePicture
extends Control

# The name from the title screen, small enough to sit over what there is to fill in.

var _texture: ImageTexture


func _init() -> void:
	_texture = ImageTexture.create_from_image(Wordmark.picture(Brand.NAME.to_upper(), 1))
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
