extends CanvasLayer

# The trailer's words, over everything: one line at a time, low on the screen in the game's own pixel letters on a soft dark
# band, the black it opens from, and the end card, the TALLOWWOOD wordmark and two lines under it. Nothing moves on its own: the runner steps it, so it
# keeps to the frames' time.

const Cut := preload("res://tools/trailer/cut.gd")

const CREAM := Color("f3e6c8")
const FADE := 0.5
# The letters' size, in the units the screen is laid out in, which at 1080p are pixels: the game sets the window's scale itself (see
# UiSize). Capitals come out 63 high, in whole dots of 9, so they still read in Steam's small player.
const SIZE := 90
# The band's middle, and how high it is, as shares of the screen's height.
const BAND_AT := 0.82
const BAND_HIGH := 0.17
const BAND_DARK := Color(Main.DARK, 0.62)
# Darker behind the end card, as people sit right under it.
const CARD_DARK := Color(Main.DARK, 0.8)
# The end card: the wordmark is about this share of the screen's width, in whole screen pixels for each of its own.
const MARK_WIDTH := 0.55
# The middle of the end card, the wordmark and the lines under it, as a share of the screen's height: the middle of the screen.
const CARD_AT := 0.5
# How big the end card's lines are, in whole dots of 7: about as wide as the wordmark.
const LAST_SIZE := 70
# The card's soft dark band is this many times as high as the card, so its darkest middle covers the card's words.
const CARD_BAND := 2.0
# The room between the lines under the wordmark, as a share of a line.
const LINE_GAP := 0.5
const CARD_FADE := 1.0
const LAST_LINES: Array[String] = ["Co-op for up to ten, or just you", "Early Access"]
const NAME := "TALLOWWOOD"

var line := PixelLabel.new("", CREAM, SIZE)
var _band := Control.new()
var _length := 0.0
var _time := 0.0
var _mark := TextureRect.new()
var _last: Array[PixelLabel] = []
# Behind the end card, as the shot lines have theirs, so it reads over the fire and the string lights.
var _card_band := TextureRect.new()
var _black := ColorRect.new()


func _init() -> void:
	layer = 128
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(all)
	_band.anchor_left = 0.0
	_band.anchor_right = 1.0
	_band.anchor_top = BAND_AT - BAND_HIGH / 2.0
	_band.anchor_bottom = BAND_AT + BAND_HIGH / 2.0
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(_band)
	var shade := TextureRect.new()
	shade.texture = _soft_band(BAND_DARK)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(line)
	_band.add_child(middle)
	_card_band.texture = _soft_band(CARD_DARK)
	_card_band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_band.stretch_mode = TextureRect.STRETCH_SCALE
	_card_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(_card_band)
	_mark.texture = ImageTexture.create_from_image(Wordmark.picture(NAME, TitleSign.CELL))
	_mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_SCALE
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(_mark)
	for text in LAST_LINES:
		var one := PixelLabel.new(text, CREAM, LAST_SIZE)
		one.is_edged = true
		all.add_child(one)
		_last.append(one)
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.visible = false
	all.add_child(_black)
	_apply()
	_card(-1.0)


# Black over everything, from 0, none, to 1.
func black(much: float) -> void:
	_black.color.a = much
	_black.visible = much > 0.0


# The line fades in over FADE, holds, and has faded out by `length` seconds. An empty one shows nothing.
func show_line(text: String, length: float) -> void:
	line.text = text
	_length = length
	_time = 0.0
	_apply()


func step(seconds: float) -> void:
	_time += seconds
	# A new game opening at a cut makes the letters' picture afresh, and words drawn before that come out as blocks.
	line.queue_redraw()
	for one in _last:
		one.queue_redraw()
	_apply()


# How much the line shows, 0 to 1.
func alpha() -> float:
	if line.text == "":
		return 0.0
	return clampf(_time / FADE, 0.0, 1.0) * clampf((_length - _time) / FADE, 0.0, 1.0)


# The letters the line is drawn in. PixelLabel writes with Brush.font().
func font() -> Font:
	return Brush.font()


# The end card, `into` seconds into it: the wordmark fades in, then its lines a bar later. Before 0, none of it shows.
func end_card(into: float) -> void:
	_card(into)


func _apply() -> void:
	_band.modulate.a = alpha()
	_band.visible = _band.modulate.a > 0.0


func _card(into: float) -> void:
	_mark.modulate.a = clampf(into / CARD_FADE, 0.0, 1.0)
	for one in _last:
		one.modulate.a = clampf((into - Cut.BAR) / CARD_FADE, 0.0, 1.0)
		one.visible = one.modulate.a > 0.0
	_mark.visible = _mark.modulate.a > 0.0
	_card_band.modulate.a = _mark.modulate.a
	_card_band.visible = _mark.visible
	if not _mark.visible or not is_inside_tree():
		return
	# Whole screen pixels for each of the wordmark's, and its corner on a whole screen pixel, so it stays crisp.
	var scale := Brush.screen_scale()
	var window := get_viewport().get_visible_rect().size
	var picture := Vector2(_mark.texture.get_size())
	var each := maxf(floorf(window.x * scale * MARK_WIDTH / picture.x), 1.0)
	var size := picture * each / scale
	var each_line := _last[0].get_combined_minimum_size().y
	var gap := each_line
	var high := size.y + gap + each_line * (_last.size() * (1.0 + LINE_GAP) - LINE_GAP)
	var top := window.y * CARD_AT - high / 2.0
	_card_band.position = Vector2(0.0, window.y * CARD_AT - high * CARD_BAND / 2.0)
	_card_band.size = Vector2(window.x, high * CARD_BAND)
	_mark.size = size
	_mark.position = (Vector2((window.x - size.x) / 2.0, top) * scale).round() / scale
	for i in _last.size():
		var room := _last[i].get_combined_minimum_size()
		_last[i].size = room
		_last[i].position = (Vector2((window.x - room.x) / 2.0, top + size.y + gap + i * each_line * (1.0 + LINE_GAP)) * scale).round() / scale


# Dark through the middle, fading to nothing at the top and bottom.
static func _soft_band(dark: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	gradient.colors = PackedColorArray([Color(dark, 0.0), dark, dark, Color(dark, 0.0)])
	var out := GradientTexture2D.new()
	out.gradient = gradient
	out.fill_from = Vector2(0.0, 0.0)
	out.fill_to = Vector2(0.0, 1.0)
	out.width = 4
	out.height = 64
	return out
