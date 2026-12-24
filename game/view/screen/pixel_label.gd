class_name PixelLabel
extends Control

# Words in the game's pixel letters, for anywhere that isn't drawing its own with Brush. They go onto new lines past
# wraps_at, if it has one.

var text := "":
	set(value):
		text = value
		fit()
var font_size := Brush.WORDS
var color := Brush.LIGHT:
	set(value):
		color = value
		queue_redraw()
var wraps_at := -1.0
var side := HORIZONTAL_ALIGNMENT_LEFT
# With a dark edge, for words right on the world.
var is_edged := false
# Never narrower than this, so what's beside a few of them lines up.
var at_least := 0.0:
	set(value):
		at_least = value
		fit()
# Ends in dots if there isn't room, and never asks for any.
var can_trim := false:
	set(value):
		can_trim = value
		fit()


func _init(words := "", ink := Brush.LIGHT, size_of_words := Brush.WORDS, width := -1.0) -> void:
	color = ink
	font_size = size_of_words
	wraps_at = width
	text = words
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)


func _ready() -> void:
	Engine.get_main_loop().root.size_changed.connect(fit)
	resized.connect(fit)
	fit()


func fit() -> void:
	var wanted := Brush.words_size(text, maxf(wraps_at, size.x) if wraps_at > 0.0 else wraps_at, font_size).ceil()
	# Words given more room than they asked for never ask to keep it, or what they're in couldn't get narrower again.
	if wraps_at > 0.0 and size.x > wraps_at:
		wanted.x = minf(wanted.x, ceilf(Brush.words_size(text, wraps_at, font_size).x))
	custom_minimum_size = Vector2(at_least if can_trim else maxf(maxf(wanted.x, wraps_at), at_least), wanted.y)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func _draw() -> void:
	var writes := Brush.write_edged if is_edged else Brush.write
	if wraps_at > 0.0:
		writes.call(self, text, Vector2(0.0, Brush.line_up(font_size)), color, font_size, size.x, side)
	else:
		# In the middle, however many lines there are.
		var lines := Brush.trimmed(text, size.x, font_size) if can_trim else text
		writes.call(self, lines, Vector2(0.0, (size.y - Brush.words_size(lines, -1.0, font_size).y) / 2.0 + Brush.line_up(font_size)), color, font_size)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
