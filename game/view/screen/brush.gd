class_name Brush
extends RefCounted

# Draws icons, keys, few words and boxes on whatever control made it, all in the same chunky pixels.
# A line is a list of parts side by side: {icon}, {picture} for a texture from somewhere else, {key} or {words}.

const WORDS := 15
const DARK := PlainLook.DUSK
const LIGHT := PlainLook.CREAM
const KEY_HIGH := 24.0
const KEY_PAD := 14.0
const BETWEEN := 5.0
# Before another key, so what each one does stays together.
const BEFORE_KEY := 16.0
const PAD := Vector2(11.0, 7.0)
const SPOKEN := Color("fff3d6")
# The red behind a number that says something's new, and how big the number is.
const NEW := Color("c93a32")
const NUMBER := WORDS - 2
# How far a speech bubble's tail hangs under it, in chunky pixels.
const TAIL := 3.0

# For words as chunky as the icons beside them, whatever the window.
const AS_ICONS := 0
# How much of a font's size its capitals are, so sizes mean what they do in any other font.
const CAPITALS := 0.714
# Fewer screen pixels to a dot than this can't be read.
const SMALLEST_DOT := 2

# How solid a dark box is.
const SEE_THROUGH := 0.86
const DARK_ENOUGH := 0.16
# How many flecks wide a box's texture is before it starts again.
const GRAIN := 32

# Made once. Main lets go of them when the game closes.
static var kept_font: Font
static var kept_grains := {}

# How big a chunky pixel is.
var each := 3.0

var _on: CanvasItem


func _init(on: CanvasItem) -> void:
	_on = on
	each = Pixels.of(on)


static func font() -> Font:
	if kept_font == null:
		kept_font = PixelFont.make()
	return kept_font


# Screen pixels to each unit that panels are laid out in.
static func screen_scale() -> float:
	var window: Window = Engine.get_main_loop().root
	return window.size.y / window.get_visible_rect().size.y


# How many screen pixels each dot of a letter is. Always whole, because that's the only way they all come out even.
static func dot(font_size := WORDS) -> int:
	var scale := screen_scale()
	if font_size == AS_ICONS:
		var window: Window = Engine.get_main_loop().root
		return roundi(Pixels.each(window.get_visible_rect().size.y, window.size.y) * scale)
	return maxi(roundi(font_size * CAPITALS / PixelFont.TALL * scale), SMALLEST_DOT)


# How tall a capital is.
static func capital(font_size := WORDS) -> float:
	return PixelFont.TALL * dot(font_size) / screen_scale()


static func words_size(text: String, most_width := -1.0, font_size := WORDS) -> Vector2:
	var scale := screen_scale()
	return font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, most_width * scale if most_width > 0.0 else -1.0, dot(font_size) * PixelFont.DOTS) / scale


# As much of it as fits, with dots at the end if that isn't all.
static func trimmed(text: String, width: float, font_size := WORDS) -> String:
	var out := text
	while out != "" and words_size(out if out == text else out + "…", -1.0, font_size).x > width:
		out = out.left(-1)
	return out if out == text else out.strip_edges() + "…"


# The nearest spot that's on a whole pixel of the screen.
static func snapped_on(on: CanvasItem, at: Vector2) -> Vector2:
	var scale := screen_scale()
	var from := on.get_global_transform_with_canvas().origin
	return ((from + at) * scale).round() / scale - from


# The first line stands on this spot.
static func write(on: CanvasItem, text: String, at: Vector2, color: Color, font_size := WORDS, width := -1.0, side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var scale := screen_scale()
	on.draw_set_transform(snapped_on(on, at), 0.0, Vector2.ONE / scale)
	on.draw_multiline_string(font(), Vector2.ZERO, text, side, roundf(width * scale) if width > 0.0 else -1.0, dot(font_size) * PixelFont.DOTS, -1, color)
	on.draw_set_transform(Vector2.ZERO)


# With a dark edge, so it can sit right on the world or on orange.
static func write_edged(on: CanvasItem, text: String, at: Vector2, color: Color, font_size := WORDS, width := -1.0, along := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var each_dot := dot(font_size) / screen_scale()
	for side in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
		write(on, text, snapped_on(on, at) + side * each_dot, DARK, font_size, width, along)
	write(on, text, at, color, font_size, width, along)


# What something says when the mouse rests on it.
static func tip(text: String) -> Control:
	return PixelLabel.new(text)


func picture(texture: Texture2D, corner: Vector2, tint := Color.WHITE) -> void:
	_on.draw_texture_rect(texture, Rect2(snapped_on(_on, corner), texture.get_size() * each), false, tint)


# In the middle of at, with a dark edge, so they can sit right on the world. Dark words are for orange, and need none.
func words(text: String, at: Vector2, font_size := WORDS, color := LIGHT) -> void:
	if color == DARK:
		write(_on, text, _baseline(text, at, font_size), color, font_size)
	else:
		write_edged(_on, text, _baseline(text, at, font_size), color, font_size)


# How many of something's new, in red. corner is its top right.
func number(many: int, corner: Vector2) -> void:
	var says := str(mini(many, 99))
	var need := words_size(says, -1.0, NUMBER)
	var high := capital(NUMBER) + each * 4.0
	var rect := Rect2(corner - Vector2(maxf(need.x + each * 4.0, high), 0.0), Vector2(maxf(need.x + each * 4.0, high), high))
	box(rect, NEW, DARK, true)
	write(_on, says, Vector2(rect.get_center().x - need.x / 2.0, rect.get_center().y + capital(NUMBER) / 2.0), LIGHT, NUMBER)


# With its corners nicked, like something made of chunky pixels.
# solid: nothing behind shows through, however dark.
func box(rect: Rect2, fill := DARK, line := LIGHT, solid := false) -> void:
	var corner := snapped_on(_on, rect.position)
	rect = Rect2(corner, snapped_on(_on, rect.end) - corner)
	var inside := rect.grow(-each)
	for edge in [Rect2(inside.position.x, rect.position.y, inside.size.x, each), Rect2(inside.position.x, inside.end.y, inside.size.x, each),
		Rect2(rect.position.x, inside.position.y, each, inside.size.y), Rect2(inside.end.x, inside.position.y, each, inside.size.y)]:
		_on.draw_rect(edge, line)
	_on.draw_rect(inside, inside_of(fill, solid))
	if fill != LIGHT and inside.size.x > 0.0 and inside.size.y > 0.0:
		_weave(inside)


# What a box is filled with. The world shows through the dark ones a little. Words are only ever on something this dark
# or quite solid.
static func inside_of(fill: Color, solid := false) -> Color:
	return Color(fill, SEE_THROUGH) if fill.get_luminance() < DARK_ENOUGH and not solid else fill


# Flecks of lighter and darker over the whole of it, one chunky pixel each.
func _weave(rect: Rect2) -> void:
	var scale := screen_scale()
	var grain := _grain(maxi(roundi(each * scale), 1))
	_on.draw_set_transform(rect.position, 0.0, Vector2.ONE / scale)
	_on.draw_texture_rect(grain, Rect2(Vector2.ZERO, rect.size * scale), true)
	_on.draw_set_transform(Vector2.ZERO)


# The flecks, at this many screen pixels each.
static func _grain(big: int) -> Texture2D:
	if not kept_grains.has(big):
		var luck := RandomNumberGenerator.new()
		luck.seed = 4
		var image := Image.create_empty(GRAIN, GRAIN, false, Image.FORMAT_RGBA8)
		for y in GRAIN:
			for x in GRAIN:
				var roll := luck.randf()
				# Every other one, like the ground's, so it looks woven and not dusty.
				if (x + y) % 2 == 0 and roll < 0.34:
					image.set_pixel(x, y, Color(LIGHT, 0.055))
				elif (x + y) % 2 == 1 and roll < 0.2:
					image.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.16))
		image.resize(GRAIN * big, GRAIN * big, Image.INTERPOLATE_NEAREST)
		kept_grains[big] = ImageTexture.create_from_image(image)
	return kept_grains[big]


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
	write(_on, text, rect.position + PAD + Vector2(0.0, line_up()), ink, WORDS, rect.size.x - PAD.x * 2.0, side)


# From the top of a line of words to what it stands on.
static func line_up(font_size := WORDS) -> float:
	return PixelFont.UP * dot(font_size) / screen_scale()


static func note_size(text: String, most_width: float) -> Vector2:
	var one_line := words_size(text)
	return (words_size(text, most_width) if one_line.x > most_width else one_line).ceil() + PAD * 2.0


func line_size(parts: Array) -> Vector2:
	var out := Vector2.ZERO
	for part in parts:
		var size := _part_size(part)
		out = Vector2(out.x + _gap(part, parts) + size.x, maxf(out.y, size.y))
	return out


# Words parts in ink, unless a part has its own (written with no edge, for a light box).
func line(parts: Array, corner: Vector2, ink := LIGHT) -> void:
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
			write(_on, part.key, _baseline(part.key, rect.get_center(), WORDS), DARK)
		elif part.has("ink"):
			# Its own ink as it is, with no dark edge: for words on a light box.
			var font_size: int = part.get("size", WORDS)
			write(_on, part.words, _baseline(part.words, rect.get_center(), font_size), part.ink, font_size)
		else:
			# tint: words in a colour of their own, edged like the rest.
			words(part.words, rect.get_center(), part.get("size", WORDS), part.get("tint", ink))
		x += size.x


static func _gap(part: Dictionary, parts: Array) -> float:
	if is_same(part, parts[0]):
		return 0.0
	return BEFORE_KEY if part.has("key") else BETWEEN


func _part_size(part: Dictionary) -> Vector2:
	if part.has("icon"):
		return Icons.texture(part.icon).get_size() * each
	if part.has("picture"):
		return part.picture.get_size() * each
	if part.has("key"):
		# Letters are bigger next to everything else in a small window.
		var letters := words_size(part.key)
		var high := maxf(KEY_HIGH, letters.y + 2.0)
		return Vector2(maxf(high, letters.x + KEY_PAD), high)
	return words_size(part.words, -1.0, part.get("size", WORDS))


# Where words have to start for their capitals to be right in the middle.
static func _baseline(text: String, middle: Vector2, font_size: int) -> Vector2:
	return middle + Vector2(-words_size(text, -1.0, font_size).x, capital(font_size)) / 2.0
