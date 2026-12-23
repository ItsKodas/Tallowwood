class_name FoodTip
extends Control

# What hovering over food says: its name, how long it has left in a word or two, and a bar of it that goes from green to red.
# What to do about it goes underneath, if there's anything to say. It keeps up with the clock, and with the mouse moving on to
# another stack of the same food, whose words can be the same though its bar isn't.

# By stage, as SlotRow.tint_of: plenty of time, use it today, on the turn.
const COLOURS := [Color("8fd46a"), Color("f7c548"), Color("e8553d")]
# In chunky pixels.
const LEAST := 56.0
const HIGH := 4.0
const UNDER_WORDS := 1.0
const BEFORE_WORDS := 6.0
const BEFORE_ADVICE := 2.0

# Gives {name, share, stage, words, advice}, as SlotRow.left_under does.
var _look: Callable
var _left := {}


func _init(look: Callable) -> void:
	_look = look
	_left = look.call()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	get_tree().root.size_changed.connect(_fit)
	_fit()


func _process(_delta: float) -> void:
	var left: Dictionary = _look.call() if _look.is_valid() else {}
	# Gone, or gone off: there's no bar for it any more, and the next move of the mouse says what there is.
	if left.is_empty():
		if get_window() != get_tree().root:
			get_window().hide()
		return
	if left == _left:
		return
	var is_same_words: bool = left.name == _left.name and left.words == _left.words and left.advice == _left.advice
	_left = left
	if is_same_words:
		queue_redraw()
	else:
		_fit()


func _fit() -> void:
	var each := _each()
	var row := Brush.words_size(_left.name).x + BEFORE_WORDS * each + Brush.words_size(_left.words).x
	var advice := Brush.words_size(_left.advice)
	var high := _bar_at(each) + HIGH * each
	if _left.advice != "":
		high += BEFORE_ADVICE * each + advice.y
	custom_minimum_size = Vector2(maxf(maxf(row, advice.x if _left.advice != "" else 0.0), LEAST * each), high).ceil()
	queue_redraw()


# A chunky pixel of the game's window. A tip has a small window of its own, so Pixels.of would go by that.
static func _each() -> float:
	var root: Window = Engine.get_main_loop().root
	return Pixels.each(root.get_visible_rect().size.y, root.size.y)


# How far down the bar is.
static func _bar_at(each: float) -> float:
	return Brush.words_size("A").y + UNDER_WORDS * each


func _draw() -> void:
	var each := _each()
	var colour: Color = COLOURS[_left.stage]
	Brush.write(self, _left.name, Vector2(0.0, Brush.line_up()), Brush.LIGHT)
	Brush.write(self, _left.words, Vector2(size.x - Brush.words_size(_left.words).x, Brush.line_up()), colour)
	var corner := Brush.snapped_on(self, Vector2(0.0, _bar_at(each)))
	var long := floorf(size.x / each)
	draw_rect(Rect2(corner, Vector2(long, HIGH) * each), PlainLook.FAINT.darkened(0.35))
	draw_rect(Rect2(corner + Vector2.ONE * each, Vector2(long - 2.0, HIGH - 2.0) * each), Brush.DARK.darkened(0.5))
	# Anything left at all shows.
	var full := ceilf((long - 2.0) * _left.share)
	if full > 0.0:
		draw_rect(Rect2(corner + Vector2.ONE * each, Vector2(full, HIGH - 2.0) * each), colour)
	if _left.advice != "":
		Brush.write(self, _left.advice, Vector2(0.0, _bar_at(each) + (HIGH + BEFORE_ADVICE) * each + Brush.line_up()), Brush.LIGHT)
