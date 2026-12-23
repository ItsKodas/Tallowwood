class_name Icons
extends RefCounted

# Turns the pictures in IconPictures into something to draw, with a dark edge.

const EDGE := Color("2a2438")

# Made once each. Main lets go of them when the game closes.
static var kept := {}
# Names already warned about, so a missing picture warns once.
static var warned := {}


# What a thing with no picture of its own yet is drawn as: nothing, so the screen still draws. Tests check each thing has one.
const MISSING := "...........\n...........\n...........\n...........\n...........\n...........\n...........\n...........\n...........\n...........\n..........."


# With its dark edge, one pixel bigger all round.
static func texture(name: String) -> ImageTexture:
	if Pastries.is_pastry(name):
		return _pastry(name)
	if not ThunderEggs.about(name).is_empty():
		var bands: Array = EggLook.BANDS[ThunderEggs.COLORINGS[ThunderEggs.about(name).coloring]]
		return _kept(name, IconPictures.PICTURES["egg_pair" if ThunderEggs.about(name).is_pair else "egg_half"], {"1": bands[1], "2": bands[4], "3": bands[2], "w": bands[3]})
	if not IconPictures.PICTURES.has(name) and not warned.has(name):
		warned[name] = true
		push_warning("Icons: no picture for \"%s\"" % name)
	return _kept(name, IconPictures.PICTURES.get(name, MISSING))


# The same, faded and with a red line through it, for what's sold out.
static func struck(name: String) -> ImageTexture:
	return kept.get_or_add("struck " + name, _strike(texture(name).get_image()))


# Only faded, for what's dim on the road sign and the menu boards.
static func faded(name: String) -> ImageTexture:
	var key := "faded " + name
	if not kept.has(key):
		kept[key] = ImageTexture.create_from_image(_fade(texture(name).get_image()))
	return kept[key]


static func _fade(image: Image) -> Image:
	var size := image.get_size()
	for y in size.y:
		for x in size.x:
			var color := image.get_pixel(x, y)
			if color.a > 0.0:
				image.set_pixel(x, y, color.lerp(Color(Color("8d8494"), color.a), 0.6))
	return image


static func _strike(image: Image) -> ImageTexture:
	var size := image.get_size()
	_fade(image)
	for pass_color: Array in [[EDGE, 2], [Color("d94a3d"), 1]]:
		for x in range(1, size.x - 1):
			var middle := roundi(lerpf(size.y - 3.0, 2.0, (x - 1.0) / (size.x - 3.0)))
			for y in range(middle - pass_color[1], middle + pass_color[1] + 1):
				if y >= 0 and y < size.y:
					image.set_pixel(x, y, pass_color[0])
	return ImageTexture.create_from_image(image)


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


# A pastry: its shape's picture, with dots of its first two fillings' colours, and paler while it's raw.
static func _pastry(name: String) -> ImageTexture:
	if kept.has(name):
		return kept[name]
	var parts := Pastries.parts_of(name)
	var fillings: Array = parts.fillings
	# A bare shape, like pastry_pie, has no fillings: its dots are crust coloured.
	var first: Color = Pastries.FILLINGS[fillings[0]].color if not fillings.is_empty() and Pastries.FILLINGS.has(fillings[0]) else Color("d9a45b")
	var second: Color = Pastries.FILLINGS[fillings[1]].color if fillings.size() > 1 and Pastries.FILLINGS.has(fillings[1]) else first
	var paint := {"1": first, "2": second}
	if Pastries.is_raw(name):
		paint.merge({"t": IconPictures.COLORS["w"], "c": IconPictures.COLORS["w"], "b": IconPictures.COLORS["c"], "Y": IconPictures.COLORS["c"]})
	return _kept(name, IconPictures.PICTURES.get("pastry_" + parts.shape, MISSING), paint)
