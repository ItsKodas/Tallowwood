class_name TitleSign
extends RefCounted

# The game's name in big sunset letters, and the green highway-sign boards the menu's buttons are made of.

# Small pixels to each cell of a letter.
const CELL := 3
const GREEN := Color("2c6b4d")
const WHITE := Color("fbf3e2")
const EDGE := Color("17131f")


static func size() -> Vector2i:
	return Wordmark.size(Brand.NAME.to_upper(), CELL)


static func picture() -> Image:
	return Wordmark.picture(Brand.NAME.to_upper(), CELL)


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
