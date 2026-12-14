class_name Icons
extends RefCounted

# Turns the pictures in IconPictures into something to draw, with a dark edge.

const EDGE := Color("2a2438")

# Made once each. Main lets go of them when the game closes.
static var kept := {}


# With its dark edge, one pixel bigger all round.
static func texture(name: String) -> ImageTexture:
	return _kept(name, IconPictures.PICTURES[name])


# Also for anything else drawn as text, such as the arrow. paint is {letter: color} for any that aren't their usual color.
static func make(rows: PackedStringArray, paint := {}) -> ImageTexture:
	var size := Vector2i(rows[0].length(), rows.size())
	var image := Image.create_empty(size.x + 2, size.y + 2, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			if rows[y][x] != ".":
				for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					image.set_pixelv(Vector2i(x + 1, y + 1) + side, EDGE)
	for y in size.y:
		for x in size.x:
			if rows[y][x] != ".":
				image.set_pixel(x + 1, y + 1, paint.get(rows[y][x], IconPictures.COLORS[rows[y][x]]))
	return ImageTexture.create_from_image(image)


static func _kept(key: String, text: String, paint := {}) -> ImageTexture:
	if not kept.has(key):
		kept[key] = make(text.strip_edges().split("\n"), paint)
	return kept[key]
