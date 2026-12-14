class_name TitleSign
extends RefCounted

# The game's name, as a green highway sign. It's a picture in small pixels, one dot each.

const WORDS := Brand.SIGN
const LETTER := Vector2i(24, 30)
const THICK := 6.0
const GAP := 5
const PAD := Vector2i(15, 13)
const LINE_GAP := 10
const GREEN := Color("2c6b4d")
const WHITE := Color("fbf3e2")
const EDGE := Color("17131f")
# The old highway's route marker.
const ROUTE := "1"
const MARKER := Vector2i(19, 24)


static func size() -> Vector2i:
	var widest: int = WORDS.map(func(line): return SignLetters.width(line, LETTER, GAP)).max()
	return Vector2i(widest, LETTER.y * 2 + LINE_GAP) + PAD * 2


static func picture() -> Image:
	var board := size()
	var out := Image.create_empty(board.x, board.y, false, Image.FORMAT_RGBA8)
	plate(out, Rect2i(Vector2i.ZERO, board), GREEN, WHITE, 2)
	for line in WORDS.size():
		SignLetters.write(out, WORDS[line], PAD + Vector2i(0, line * (LETTER.y + LINE_GAP)), LETTER, GAP, THICK, WHITE)
	# In the bottom corner, after the short line.
	_route_marker(out, Rect2i(board - PAD - Vector2i(MARKER.x, (LETTER.y + MARKER.y) / 2), MARKER))
	return out


# A board with rounded corners, a light line just inside its edge, and a dark line around it.
static func plate(image: Image, box: Rect2i, fill: Color, line: Color, thick: int) -> void:
	var corner := 2 + thick * 2
	for step in [[0, EDGE], [1, fill], [1 + thick, line], [1 + thick * 2, fill]]:
		_round_box(image, box.grow(-step[0]), maxi(corner - step[0], 1), step[1])


static func _round_box(image: Image, box: Rect2i, corner: int, color: Color) -> void:
	for y in box.size.y:
		var from_end := mini(y, box.size.y - 1 - y)
		var out := corner - from_end - 0.5
		var cut := 0 if from_end >= corner else roundi(corner - sqrt(maxf(corner * corner - out * out, 0.0)))
		image.fill_rect(Rect2i(box.position + Vector2i(cut, y), Vector2i(box.size.x - cut * 2, 1)), color)


# A white shield with a black number.
static func _route_marker(image: Image, box: Rect2i) -> void:
	for step in [[0, EDGE], [1, WHITE]]:
		var inside := box.grow(-step[0])
		for y in inside.size.y:
			var down := float(y) / inside.size.y
			var cut := 1 if y == 0 else 0 if down < 0.5 else roundi(inside.size.x * 0.5 * pow((down - 0.5) / 0.5, 2.2))
			image.fill_rect(Rect2i(inside.position + Vector2i(cut, y), Vector2i(inside.size.x - cut * 2, 1)), step[1])
	SignLetters.paint(image, ROUTE, Rect2i(box.position + Vector2i(6, 5), Vector2i(7, 11)), 3.0, EDGE)
