class_name Brush
extends RefCounted

# Draws icons, keys, few words and boxes on whatever control made it, all in the same chunky pixels.
# A line is a list of parts side by side: {icon}, {picture} for a texture from somewhere else, {key} or {words}.

const WORDS := 15
const DARK := PlainLook.DUSK
const LIGHT := PlainLook.CREAM
const EDGE := 5
const KEY_HIGH := 24.0
const KEY_PAD := 14.0
const BETWEEN := 5.0
# Before another key, so what each one does stays together.
const BEFORE_KEY := 16.0
const PAD := Vector2(11.0, 7.0)
const SPOKEN := Color("fff3d6")
# How far a speech bubble's tail hangs under it, in chunky pixels.
const TAIL := 3.0

# Made once. Main lets go of it when the game closes.
static var kept_font: FontVariation
# TRIAL: pixel letters, on the character screen only for now. Every size is the same then: one dot, one chunky pixel.
static var pixel_font: Font
static var _dot := 3.0
# Screen pixels to each unit that panels are laid out in.
static var _screen := 1.0

# How big a chunky pixel is.
var each := 3.0

var _on: CanvasItem


func _init(on: CanvasItem) -> void:
	_on = on
	each = Pixels.of(on)
	_dot = each
	_screen = on.get_window().size.y / on.get_viewport_rect().size.y


static func font() -> Font:
	if pixel_font != null:
		return pixel_font
	if kept_font == null:
		kept_font = FontVariation.new()
		kept_font.base_font = ThemeDB.fallback_font
		kept_font.variation_embolden = 0.5
	return kept_font


# What to ask the pixel font for. It's in screen pixels, because letters only come out even when each dot is a whole
# number of them.
static func pixel_size() -> int:
	return roundi(PixelFont.DOTS * _dot * _screen)


# How tall a capital is.
static func capital() -> float:
	return PixelFont.TALL * _dot


# The nearest spot that's on a whole pixel of the screen.
static func snapped_on(on: CanvasItem, at: Vector2) -> Vector2:
	var from := on.get_global_transform_with_canvas().origin
	return ((from + at) * _screen).round() / _screen - from


# Pixel letters standing on this spot.
static func write(on: CanvasItem, text: String, at: Vector2, color: Color) -> void:
	on.draw_set_transform(snapped_on(on, at), 0.0, Vector2.ONE / _screen)
	on.draw_string(pixel_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixel_size(), color)
	on.draw_set_transform(Vector2.ZERO)


# What a button says when the mouse rests on it, or null for the plain one.
static func tip(text: String) -> Control:
	if pixel_font == null:
		return null
	return PixelLabel.new(text)


static func words_size(text: String, most_width := -1.0, font_size := WORDS) -> Vector2:
	if pixel_font != null:
		return pixel_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, most_width * _screen if most_width > 0.0 else -1.0, pixel_size()) / _screen
	return font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, most_width, font_size)


func picture(texture: Texture2D, corner: Vector2, tint := Color.WHITE) -> void:
	if pixel_font != null:
		corner = snapped_on(_on, corner)
	_on.draw_texture_rect(texture, Rect2(corner, texture.get_size() * each), false, tint)


# In the middle of at, with a dark edge, so they can sit right on the world.
func words(text: String, at: Vector2, font_size := WORDS, color := LIGHT) -> void:
	var start := _baseline(text, at, font_size)
	if pixel_font != null:
		for side in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
			write(_on, text, start + side * each, DARK)
		write(_on, text, start, color)
		return
	_on.draw_string_outline(font(), start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, EDGE, DARK)
	_on.draw_string(font(), start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# With its corners nicked, like something made of chunky pixels.
func box(rect: Rect2, fill := DARK, line := LIGHT) -> void:
	if pixel_font != null:
		var corner := snapped_on(_on, rect.position)
		rect = Rect2(corner, snapped_on(_on, rect.end) - corner)
	_on.draw_rect(rect.grow_individual(-each, 0.0, -each, 0.0), line)
	_on.draw_rect(rect.grow_individual(0.0, -each, 0.0, -each), line)
	_on.draw_rect(rect.grow(-each), fill)


# Several lines of words in a box.
func note(text: String, rect: Rect2, fill := DARK, ink := LIGHT, line := LIGHT) -> void:
	box(rect, fill, line)
	note_words(text, rect, ink)


# Someone's words. The tail hangs down from the bottom edge, as near to x as it can.
func speech(text: String, rect: Rect2, x: float) -> void:
	note(text, rect, SPOKEN, DARK, DARK)
	var at := roundf(clampf(x, rect.position.x + each * 5.0, rect.end.x - each * 5.0))
	for i in 3:
		var half := each * (2.5 - i)
		_on.draw_rect(Rect2(at - half - each, rect.end.y - each + i * each, (half + each) * 2.0, each), DARK)
		_on.draw_rect(Rect2(at - half, rect.end.y - each + i * each, half * 2.0, each), SPOKEN)
	_on.draw_rect(Rect2(at - each / 2.0, rect.end.y + each * 2.0, each, each), DARK)


# The same without the box.
func note_words(text: String, rect: Rect2, ink := LIGHT, side := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var start := rect.position + PAD + Vector2(0.0, font().get_ascent(WORDS))
	_on.draw_multiline_string(font(), start, text, side, rect.size.x - PAD.x * 2.0, WORDS, -1, ink)


static func note_size(text: String, most_width: float) -> Vector2:
	var one_line := words_size(text)
	return (words_size(text, most_width) if one_line.x > most_width else one_line).ceil() + PAD * 2.0


func line_size(parts: Array) -> Vector2:
	var out := Vector2.ZERO
	for part in parts:
		var size := _part_size(part)
		out = Vector2(out.x + _gap(part, parts) + size.x, maxf(out.y, size.y))
	return out


func line(parts: Array, corner: Vector2) -> void:
	var middle := corner.y + line_size(parts).y / 2.0
	var x := corner.x
	for part in parts:
		var size := _part_size(part)
		x += _gap(part, parts)
		var rect := Rect2(Vector2(x, middle - size.y / 2.0).round(), size)
		if part.has("icon"):
			picture(Icons.texture(part.icon), rect.position)
		elif part.has("picture"):
			picture(part.picture, rect.position)
		elif part.has("key"):
			box(rect, LIGHT, DARK)
			_on.draw_string(font(), _baseline(part.key, rect.get_center(), WORDS), part.key, HORIZONTAL_ALIGNMENT_LEFT, -1, WORDS, DARK)
		else:
			words(part.words, rect.get_center())
		x += size.x


static func _gap(part: Dictionary, parts: Array) -> float:
	if is_same(part, parts[0]):
		return 0.0
	return BEFORE_KEY if part.has("key") else BETWEEN if pixel_font == null else _dot * 3.0


func _part_size(part: Dictionary) -> Vector2:
	if part.has("icon"):
		return Icons.texture(part.icon).get_size() * each
	if part.has("picture"):
		return part.picture.get_size() * each
	if part.has("key"):
		return Vector2(maxf(KEY_HIGH, words_size(part.key).x + KEY_PAD), KEY_HIGH)
	return words_size(part.words)


static func _baseline(text: String, middle: Vector2, font_size: int) -> Vector2:
	if pixel_font != null:
		return Vector2(middle.x - words_size(text).x / 2.0, middle.y + capital() / 2.0)
	var high := font().get_ascent(font_size) - font().get_descent(font_size)
	return Vector2(middle.x - words_size(text, -1.0, font_size).x / 2.0, middle.y + high / 2.0).round()
