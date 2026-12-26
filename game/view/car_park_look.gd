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
# A lane arrow, LaneMap.ARROW_LONG long: how long and wide its head is, and how wide its stem is.
const ARROW_HEAD := 0.75
const ARROW_WIDE := 0.8
const ARROW_STEM := 0.2
# The line cars wait behind where asphalt meets the highway.
const GIVES_WAY := 1
const STOPS := 2

# How far left of the way in its sign stands, where that is across the roadside, and how high its middle is.
const SIGN_ASIDE := 0.45
const SIGN_AT := -0.55
const SIGN_HIGH := 1.25
const SIGN_RED := Color("c8372f")
const SIGN_WHITE := Color("fbf3e2")

var ground := ImageTexture.new()
var lines := ImageTexture.new()
var highway := ImageTexture.new()
var _material: ShaderMaterial
var _shown: LaneMap = null
var _stop_lines := {}
# The give way and stop signs, one for each of those lines.
var signs := MeshInstance3D.new()
static var _arrows := {}


func _init(material: ShaderMaterial) -> void:
	_material = material


# stop_lines is {x: true}, as in the land's state.
func show_map(map: LaneMap, stop_lines := {}) -> void:
	if map == _shown and stop_lines == _stop_lines:
		return
	var is_new := map != _shown
	# With only what the road's made of changed (LaneMap._resurfaced), the lines on it stay as they are.
	var has_new_lines := _shown == null or not is_same(map.spaces, _shown.spaces)
	_shown = map
	_stop_lines = stop_lines.duplicate()
	signs.mesh = _signs_of(map, stop_lines)
	var is_any := not map.drive.is_empty()
	_material.set_shader_parameter("has_roads", is_any)
	if not is_any:
		return
	_put(highway, "openings", _highway_of(map, stop_lines))
	if not is_new:
		return
	_put(ground, "roads", _ground_of(map))
	if not has_new_lines:
		return
	var around := around_of(map)
	_put(lines, "road_marks", _lines_of(map, around))
	_material.set_shader_parameter("marks_from", around.position)


func has_any() -> bool:
	return _shown != null and not _shown.drive.is_empty()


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
	var half := roundi(LaneMap.ARROW_LONG * LINE_DOTS / 2.0)
	var out := Image.create_empty(half * 2, half * 2, false, Image.FORMAT_L8)
	for y in half * 2:
		for x in half * 2:
			var at := Vector2(x - half + 0.5, y - half + 0.5) / LINE_DOTS
			var from_tip := LaneMap.ARROW_LONG / 2.0 - at.dot(Vector2(way))
			var aside := absf(at.dot(Vector2(way).orthogonal()))
			if aside < (from_tip / ARROW_HEAD * ARROW_WIDE / 2.0 if from_tip < ARROW_HEAD else ARROW_STEM / 2.0):
				out.set_pixel(x, y, USED)
	_arrows[way] = out
	return out


# A dot for each column: red is GIVES_WAY or STOPS where asphalt meets the highway, green how far the column is from where that opening starts,
# blue how wide the opening is.
static func _highway_of(map: LaneMap, stop_lines: Dictionary) -> Image:
	var wide := LaneMap.GRID.size.x
	var bytes := PackedByteArray()
	bytes.resize(wide * 4)
	for opening: Dictionary in map.openings:
		if not map.joins(opening):
			continue
		for x in range(opening.from, opening.to):
			bytes[x * 4] = STOPS if map.is_stop(opening, stop_lines) else GIVES_WAY
			bytes[x * 4 + 1] = x - opening.from
			bytes[x * 4 + 2] = opening.wide
	return Image.create_from_data(wide, 1, false, Image.FORMAT_RGBA8, bytes)


# A small sign for each line cars wait behind, on their left as they drive out. It's at the land's side of the
# roadside, as cars stop on the rest of it. Null with none.
static func _signs_of(map: LaneMap, stop_lines: Dictionary) -> ArrayMesh:
	var blocks := Blocks.new()
	var is_any := false
	for opening: Dictionary in map.openings:
		if map.joins(opening):
			sign_at(blocks, Vector3(opening.from - SIGN_ASIDE, 0.0, SIGN_AT), map.is_stop(opening, stop_lines))
			is_any = true
	return blocks.mesh(Blocks.matte()) if is_any else null


static func sign_at(blocks: Blocks, foot: Vector3, is_stop: bool) -> void:
	var middle := foot + Vector3.UP * SIGN_HIGH
	var sides := 8 if is_stop else 3
	var wide := 0.4 if is_stop else 0.52
	var inner := wide * (0.84 if is_stop else 0.56)
	blocks.box(foot + Vector3.UP * SIGN_HIGH / 2.0, Vector3(0.09, SIGN_HIGH, 0.09), Paint.POST)
	# Both faces are painted, as we mostly look at it from over the highway. A tube's turned so its top faces that way, and with
	# three sides its point is down.
	for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		var turn := Basis(Vector3.RIGHT, PI / 2.0) if out == Vector3.BACK else Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0)
		blocks.tube(middle + out * 0.05, 0.03, wide, wide, SIGN_WHITE if is_stop else SIGN_RED, sides, turn)
		blocks.tube(middle + out * 0.08, 0.02, inner, inner, SIGN_RED if is_stop else SIGN_WHITE, sides, turn)
		if is_stop:
			# Its word's four letters, too small to read from here. One bar would make it a No Entry sign.
			for i in 4:
				blocks.box(middle + out * 0.11 + Vector3.RIGHT * (i - 1.5) * 0.15, Vector3(0.075, 0.2, 0.02), SIGN_WHITE)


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
