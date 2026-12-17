extends CanvasLayer

# The trailer's words, over everything: one line at a time, low on the screen in the game's own pixel letters on a soft dark
# band, and the end card, the TALLOWWOOD wordmark and "Early Access". Nothing moves on its own: the runner steps it, so it
# keeps to the frames' time.

const Cut := preload("res://tools/trailer/cut.gd")

const CREAM := Color("f3e6c8")
const FADE := 0.5
# The letters' size, in the units the screen is laid out in. Capitals come out 42 pixels high at 1080p, in whole dots.
const SIZE := 40
# The band's middle, and how high it is, as shares of the screen's height.
const BAND_AT := 0.82
const BAND_HIGH := 0.17
const BAND_DARK := Color(Main.DARK, 0.62)
# The end card: the wordmark is about this share of the screen's width, in whole screen pixels for each of its own.
const MARK_WIDTH := 0.55
# The middle of the end card, the wordmark and the line under it, as a share of the screen's height: in the upper part, so
# the scene held under it still shows.
const CARD_AT := 0.33
const CARD_FADE := 1.0
const LAST_LINE := "Early Access"
const NAME := "TALLOWWOOD"

var line := PixelLabel.new("", CREAM, SIZE)
var _band := Control.new()
var _length := 0.0
var _time := 0.0
var _mark := TextureRect.new()
var _last := PixelLabel.new(LAST_LINE, CREAM, SIZE)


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
	shade.texture = _soft_band()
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
	_mark.texture = ImageTexture.create_from_image(Wordmark.picture(NAME, TitleSign.CELL))
	_mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_SCALE
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(_mark)
	_last.is_edged = true
	all.add_child(_last)
	_apply()
	_card(-1.0)


# The line fades in over FADE, holds, and has faded out by `length` seconds. An empty one shows nothing.
func show_line(text: String, length: float) -> void:
	line.text = text
	_length = length
	_time = 0.0
	_apply()


func step(seconds: float) -> void:
	_time += seconds
	_apply()


# How much the line shows, 0 to 1.
func alpha() -> float:
	if line.text == "":
		return 0.0
	return clampf(_time / FADE, 0.0, 1.0) * clampf((_length - _time) / FADE, 0.0, 1.0)


# The letters the line is drawn in. PixelLabel writes with Brush.font().
func font() -> Font:
	return Brush.font()


# The end card, `into` seconds into it: the wordmark fades in, then the last line a bar later. Before 0, neither shows.
func end_card(into: float) -> void:
	_card(into)


func _apply() -> void:
	_band.modulate.a = alpha()
	_band.visible = _band.modulate.a > 0.0


func _card(into: float) -> void:
	_mark.modulate.a = clampf(into / CARD_FADE, 0.0, 1.0)
	_last.modulate.a = clampf((into - Cut.BAR) / CARD_FADE, 0.0, 1.0)
	_mark.visible = _mark.modulate.a > 0.0
	_last.visible = _last.modulate.a > 0.0
	if not _mark.visible or not is_inside_tree():
		return
	# Whole screen pixels for each of the wordmark's, and its corner on a whole screen pixel, so it stays crisp.
	var scale := Brush.screen_scale()
	var window := get_viewport().get_visible_rect().size
	var picture := Vector2(_mark.texture.get_size())
	var each := maxf(floorf(window.x * scale * MARK_WIDTH / picture.x), 1.0)
	var size := picture * each / scale
	var room := _last.get_combined_minimum_size()
	var gap := room.y
	var top := window.y * CARD_AT - (size.y + gap + room.y) / 2.0
	_mark.size = size
	_mark.position = (Vector2((window.x - size.x) / 2.0, top) * scale).round() / scale
	_last.size = room
	_last.position = (Vector2((window.x - room.x) / 2.0, top + size.y + gap) * scale).round() / scale


# Dark through the middle, fading to nothing at the top and bottom.
static func _soft_band() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	gradient.colors = PackedColorArray([Color(BAND_DARK, 0.0), BAND_DARK, BAND_DARK, Color(BAND_DARK, 0.0)])
	var out := GradientTexture2D.new()
	out.gradient = gradient
	out.fill_from = Vector2(0.0, 0.0)
	out.fill_to = Vector2(0.0, 1.0)
	out.width = 4
	out.height = 64
	return out
