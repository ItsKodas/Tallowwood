class_name BuildRow
extends BaseButton

# One thing to build: its picture, its name, what it's for, and what it costs. What I'm short of is in red.

const SHORT := Color("ff8a75")
const PAD := 6.0
const ABOUT := Brush.WORDS - 2
const GROUND := Color("6d7c50")
const CANT := Color(1.0, 1.0, 1.0, 0.5)

# With a smaller picture, for when the window's too short for the longest list.
static var is_small := false

var _what: String
var _shot: Texture2D
var _has: Callable
var _can := true


func _init(what: String, shot: Texture2D, has: Callable, on_press: Callable) -> void:
	_what = what
	_shot = shot
	_has = has
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for changed in [mouse_entered, mouse_exited]:
		changed.connect(queue_redraw)
	resized.connect(_fit)
	pressed.connect(on_press)
	refresh()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size.y = maxf(BuildShot.CELLS.y * _shot_scale() + PAD * 2.0, ceilf(_words_end() + PAD))
	queue_redraw()


# Where the words about it start, and where they end. They're never cut off: the row grows instead.
func _about_at() -> Vector2:
	return Vector2(BuildShot.CELLS.x * _shot_scale() + PAD * 3.0, PAD + 4.0 + Brush.words_size(_kind().name, -1.0, Brush.WORDS + 2).y)


func _words_end() -> float:
	var at := _about_at()
	return at.y if size.x < at.x * 1.5 else at.y + Brush.words_size(_kind().about, size.x - at.x - PAD, ABOUT).y


# Anyone can draw a piece of a building, whatever it takes to put up.
func refresh() -> void:
	var cost: Dictionary = _kind().cost
	_can = Things.PIECES.has(_what) or cost.keys().all(func(item): return _has.call(item) >= cost[item])
	queue_redraw()


func _kind() -> Dictionary:
	return Things.PIECES[_what] if Things.PIECES.has(_what) else Things.BUILDS[_what]


# Two thirds of a chunky pixel would blur, so whole screen pixels it is.
func _shot_scale() -> float:
	return maxf(roundf(Pixels.of(self) * Brush.screen_scale() * 0.67) - (1.0 if is_small else 0.0), 1.0) / Brush.screen_scale()


func _draw() -> void:
	var brush := Brush.new(self)
	var each := _shot_scale()
	brush.box(Rect2(Vector2.ZERO, size), ChunkyButton.LIT if is_hovered() else PlainLook.FIELD, Brush.LIGHT if is_hovered() else PlainLook.FAINT.darkened(0.4))
	var tile := Rect2(Vector2.ONE * PAD, Vector2(BuildShot.CELLS) * each)
	brush.box(tile, GROUND if _can else GROUND.darkened(0.4), GROUND.darkened(0.25))
	draw_texture_rect(_shot, Rect2(Brush.snapped_on(self, tile.position), tile.size), false, Color.WHITE if _can else CANT)
	var x := tile.end.x + PAD * 2.0
	var kind := _kind()
	Brush.write(self, kind.name, Vector2(x, PAD + 2.0 + Brush.line_up(Brush.WORDS + 2)), Brush.LIGHT if _can else Chunky.FAINT, Brush.WORDS + 2)
	var below := _about_at().y
	Brush.write(self, kind.about, Vector2(x, below + Brush.line_up(ABOUT)), Chunky.FAINT, ABOUT, size.x - x - PAD)
	_draw_cost(kind.cost, each)


# In the corner, what I have out of what it takes.
func _draw_cost(cost: Dictionary, each: float) -> void:
	var right := size.x - PAD * 2.0
	var items := cost.keys()
	items.reverse()
	for item in items:
		var text := "%d/%d" % [mini(_has.call(item), cost[item]), cost[item]]
		right -= Brush.words_size(text).x
		Brush.write(self, text, Vector2(right, PAD + 4.0 + Brush.line_up()), Brush.LIGHT if _has.call(item) >= cost[item] else SHORT)
		var texture := Icons.texture(item)
		right -= texture.get_width() * each + 4.0
		draw_texture_rect(texture, Rect2(Brush.snapped_on(self, Vector2(right, PAD - 1.0)), texture.get_size() * each), false)
		right -= 12.0
