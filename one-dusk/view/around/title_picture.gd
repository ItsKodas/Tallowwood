class_name TitlePicture
extends Control

# The game's name in big chunky letters.

const NAME := "PLAN AHEAD"
const UNDER := "One Dusk"
# In chunky pixels.
const EACH := 2.0
const LETTERS := {
	"P": ["wwww.", "ww.ww", "ww.ww", "wwww.", "yy...", "yy...", "yy..."],
	"L": ["ww...", "ww...", "ww...", "ww...", "yy...", "yy...", "yyyyy"],
	"A": [".www.", "ww.ww", "ww.ww", "wwwww", "yy.yy", "yy.yy", "yy.yy"],
	"N": ["ww.ww", "wwwww", "wwwww", "wwwww", "yyyyy", "yy.yy", "yy.yy"],
	"H": ["ww.ww", "ww.ww", "ww.ww", "wwwww", "yy.yy", "yy.yy", "yy.yy"],
	"E": ["wwwww", "ww...", "ww...", "wwww.", "yy...", "yy...", "yyyyy"],
	"D": ["wwww.", "ww.ww", "ww.ww", "ww.ww", "yy.yy", "yy.yy", "yyyy."],
	" ": ["..", "..", "..", "..", "..", "..", ".."],
}

var _texture: ImageTexture


func _init() -> void:
	var rows := PackedStringArray()
	for y in LETTERS.P.size():
		rows.append(".".join(Array(NAME.split("")).map(func(letter): return LETTERS[letter][y])))
	_texture = Icons.make(rows)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size = _texture.get_size() * EACH * Pixels.of(self) + Vector2(0.0, Chunky.TITLE + 8.0)
	queue_redraw()


func _draw() -> void:
	var big := _texture.get_size() * EACH * Pixels.of(self)
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, big), false)
	var width := Brush.words_size(UNDER, -1.0, Chunky.TITLE).x
	Brush.new(self).words(UNDER, Vector2(width / 2.0 + EACH * Pixels.of(self), big.y + Chunky.TITLE / 2.0 + 4.0), Chunky.TITLE, Strip.HIGHLIGHT)
