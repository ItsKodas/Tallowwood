class_name TitleSign
extends RefCounted

# The game's name, as a green highway sign on two posts. It's a picture in small pixels, one dot each.

const WORDS := ["PLAN", "AHEAD"]
const LETTER := Vector2i(20, 28)
const THICK := 5.0
const GAP := 5
const PAD := Vector2i(15, 13)
const LINE_GAP := 10
const POST := 5
# How far in from each side of the sign its posts are.
const POSTS_IN := 26
const GREEN := Color("2c6b4d")
const WHITE := Color("fbf3e2")
const EDGE := Color("17131f")
const STEEL := [Color("b1bab6"), Color("83929a"), Color("83929a"), Color("5b6a78"), Color("3c4756")]
# The old highway's route marker.
const ROUTE := "1"


# The board by itself, without the posts.
static func size() -> Vector2i:
	return Vector2i(SignLetters.width(WORDS[1], LETTER, GAP), LETTER.y * 2 + LINE_GAP) + PAD * 2


# high is from the top of the board to the bottom of the posts.
static func picture(high: int) -> Image:
	var board := size()
	var out := Image.create_empty(board.x, maxi(high, board.y), false, Image.FORMAT_RGBA8)
	for left in [POSTS_IN, board.x - POSTS_IN - POST]:
		out.fill_rect(Rect2i(left - 1, 0, POST + 2, out.get_height()), EDGE)
		for i in POST:
			out.fill_rect(Rect2i(left + i, 0, 1, out.get_height()), STEEL[i])
	plate(out, Rect2i(Vector2i.ZERO, board), GREEN, WHITE, 2)
	for line in WORDS.size():
		SignLetters.write(out, WORDS[line], PAD + Vector2i(0, line * (LETTER.y + LINE_GAP)), LETTER, GAP, THICK, WHITE)
	_route_marker(out, Rect2i(PAD.x + SignLetters.width(WORDS[0], LETTER, GAP) + 7, PAD.y, 19, 24))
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
