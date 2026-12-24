class_name CarParkLook
extends RefCounted

# Roads and car spaces, as pictures for ground.gdshader to paint into the ground: what each tile's road is made of and which
# way its lane runs, the white lines on it, and where asphalt meets the highway. Made from a LaneMap, so it's the same on
# every PC, and while placing it's the preview's map.

# What a tile's road is made of (red). The same as in ground.gdshader, and so are the rest.
const GRAVEL := 1
const ASPHALT := 2
# How its lane runs (green): along the highway, away from it, or both where lanes meet. Lanes cars can't use are greyed.
const ALONG := 1
const AWAY := 2
const BOTH := 3
const GREYED := 4
# Blue is how many half tiles the lane's middle is from the tile's corner nearest 0, 0, added to this. Alpha is how wide it is.
const MIDDLE := 128
# The lines' picture has this many dots to a tile, and is only as big as the roads are.
const LINE_DOTS := 20
# How bright a line is in it: used, and the lines of a space nobody will park in.
const USED := Color(1.0, 1.0, 1.0)
const UNUSED := Color(0.5, 0.5, 0.5)
const LINE_WIDE := 0.15
const DASH := 0.35
const GAP := 0.25
# Lane arrows are long and thin, as they are on real roads: how long, how long and wide the head is, and how wide the stem is.
const ARROW_LONG := 1.8
const ARROW_HEAD := 0.75
const ARROW_WIDE := 0.8
const ARROW_STEM := 0.2

var ground := ImageTexture.new()
var lines := ImageTexture.new()
var highway := ImageTexture.new()
var _material: ShaderMaterial
var _shown: LaneMap = null
static var _arrows := {}


func _init(material: ShaderMaterial) -> void:
	_material = material


func show_map(map: LaneMap) -> void:
	if map == _shown:
		return
	_shown = map
	var is_any := not map.drive.is_empty()
	_material.set_shader_parameter("has_roads", is_any)
	if not is_any:
		return
	var around := around_of(map)
	_put(ground, "roads", _ground_of(map))
	_put(lines, "road_marks", _lines_of(map, around))
	_put(highway, "openings", _highway_of(map))
	_material.set_shader_parameter("marks_from", around.position)


func _put(texture: ImageTexture, called: String, image: Image) -> void:
	if Vector2i(texture.get_size()) == image.get_size() and texture.get_format() == image.get_format():
		texture.update(image)
	else:
		texture.set_image(image)
		_material.set_shader_parameter(called, texture)


# The tiles with road on them, all in one rectangle.
static func around_of(map: LaneMap) -> Rect2i:
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	for cell: Vector2i in map.drive:
		low = low.min(cell)
		high = high.max(cell)
	return Rect2i(low, high - low + Vector2i.ONE)


# A dot for each tile of LaneMap.GRID.
static func _ground_of(map: LaneMap) -> Image:
	var size := LaneMap.GRID.size
	var bytes := PackedByteArray()
	bytes.resize(size.x * size.y * 4)
	for cell: Vector2i in map.drive:
		var i := LaneMap._index(cell)
		bytes[i * 4] = ASPHALT if map.asphalt.has(cell) else GRAVEL
		if not map.lanes.has(cell):
			continue
		if not map.usable.has(cell):
			bytes[i * 4 + 1] = GREYED
			continue
		var run := map.runs[i]
		bytes[i * 4 + 1] = run & 3 if run != 0 else BOTH
		bytes[i * 4 + 2] = (run >> 8) & 255
		bytes[i * 4 + 3] = (run >> 16) & 255
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, bytes)


static func _lines_of(map: LaneMap, around: Rect2i) -> Image:
	var out := Image.create_empty(around.size.x * LINE_DOTS, around.size.y * LINE_DOTS, false, Image.FORMAT_L8)
	var from := Vector2(around.position)
	for dash in map.centre:
		out.fill_rect(_dots(dash, from), USED)
	for arrow: Dictionary in map.arrows:
		var picture := _arrow(Vector2i(arrow.way))
		var size := picture.get_size()
		out.blit_rect(picture, Rect2i(Vector2i.ZERO, size), Vector2i(((arrow.at - from) * LINE_DOTS).round()) - size / 2)
	for cell: Vector2i in map.spaces:
		var space: Dictionary = map.spaces[cell]
		var is_used := CarParkRoute.why_not(map, cell) == ""
		var turn := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].find(space.faces)
		for line in space_lines({"what": Parking.SPACE, "cell": cell, "turn": turn}, is_used):
			out.fill_rect(_dots(line, from), USED if is_used else UNUSED)
	return out


static func _dots(rect: Rect2, from: Vector2) -> Rect2i:
	var low := Vector2i(((rect.position - from) * LINE_DOTS).round())
	return Rect2i(low, Vector2i(((rect.end - from) * LINE_DOTS).round()) - low)


# An arrow pointing this way, in the lines' dots.
static func _arrow(way: Vector2i) -> Image:
	if _arrows.has(way):
		return _arrows[way]
	var half := roundi(ARROW_LONG * LINE_DOTS / 2.0)
	var out := Image.create_empty(half * 2, half * 2, false, Image.FORMAT_L8)
	for y in half * 2:
		for x in half * 2:
			var at := Vector2(x - half + 0.5, y - half + 0.5) / LINE_DOTS
			var from_tip := ARROW_LONG / 2.0 - at.dot(Vector2(way))
			var aside := absf(at.dot(Vector2(way).orthogonal()))
			if aside < (from_tip / ARROW_HEAD * ARROW_WIDE / 2.0 if from_tip < ARROW_HEAD else ARROW_STEM / 2.0):
				out.set_pixel(x, y, USED)
	_arrows[way] = out
	return out


# A dot for each column: red where asphalt meets the highway, green how far the column is from where that opening starts,
# blue how wide the opening is.
static func _highway_of(map: LaneMap) -> Image:
	var wide := LaneMap.GRID.size.x
	var bytes := PackedByteArray()
	bytes.resize(wide * 4)
	for opening: Dictionary in map.openings:
		if not map.is_asphalt(opening) or opening.why != "":
			continue
		for x in range(opening.from, opening.to):
			bytes[x * 4] = 1
			bytes[x * 4 + 1] = x - opening.from
			bytes[x * 4 + 2] = opening.wide
	return Image.create_from_data(wide, 1, false, Image.FORMAT_RGBA8, bytes)


# A space's painted lines, flat, in tiles: just inside its two long sides and its back, open at the front. Cut into dashes
# when nobody will park there.
static func space_lines(space: Dictionary, is_used: bool) -> Array[Rect2]:
	var area := Rect2(Plot.area(space))
	var front := Plot.side_way("front", space.turn)
	var out: Array[Rect2] = []
	if front.y != 0:
		out.append(Rect2(area.position.x, area.position.y, LINE_WIDE, area.size.y))
		out.append(Rect2(area.end.x - LINE_WIDE, area.position.y, LINE_WIDE, area.size.y))
		var back_y := area.end.y - LINE_WIDE if front == Vector2i.UP else area.position.y
		out.append(Rect2(area.position.x, back_y, area.size.x, LINE_WIDE))
	else:
		out.append(Rect2(area.position.x, area.position.y, area.size.x, LINE_WIDE))
		out.append(Rect2(area.position.x, area.end.y - LINE_WIDE, area.size.x, LINE_WIDE))
		var back_x := area.position.x if front == Vector2i.RIGHT else area.end.x - LINE_WIDE
		out.append(Rect2(back_x, area.position.y, LINE_WIDE, area.size.y))
	if is_used:
		return out
	var dashed: Array[Rect2] = []
	for line in out:
		var is_across := line.size.x > line.size.y
		var long := line.size.x if is_across else line.size.y
		var along := 0.0
		while along < long:
			var piece := minf(DASH, long - along)
			if is_across:
				dashed.append(Rect2(line.position.x + along, line.position.y, piece, line.size.y))
			else:
				dashed.append(Rect2(line.position.x, line.position.y + along, line.size.x, piece))
			along += DASH + GAP
	return dashed
