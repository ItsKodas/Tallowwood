class_name CarParkLook
extends Node3D

# Car parks as they're painted in the world: packed dark gravel where the driveway is, white lines round each car space,
# a dashed line down the middle of every lane cars use, and arrows on the side traffic keeps to. Lanes cars can't use are
# greyed, and so are the lines of spaces nobody will park in, dashed. Drawn from a LaneMap, so it's the same on every PC and
# while placing it's the preview's map.

const SURFACE := Color("8d8172")
const GREYED := Color("6e6a66")
const UNUSED := Color("9b9690")
# How high things lie: the surface just over the roadside gravel, its lines just over that.
const SURFACE_HIGH := 0.02
const LINE_HIGH := 0.034
const LINE_WIDE := 0.1
const DASH := 0.3
const GAP := 0.2
# Lane arrows are bigger than the ones on builds.
const ARROW_SIZE := 1.5

var surface := MeshInstance3D.new()
var lines := MeshInstance3D.new()
var _shown: LaneMap = null


func _init() -> void:
	add_child(surface)
	add_child(lines)


func show_map(map: LaneMap) -> void:
	if map == _shown:
		return
	_shown = map
	surface.mesh = _surface_of(map) if not map.drive.is_empty() else null
	lines.mesh = _lines_of(map) if not map.drive.is_empty() else null


# Each row's runs of the same shade, as one slab each. The roadside row reaches out to the tarmac.
static func _surface_of(map: LaneMap) -> Mesh:
	var blocks := Blocks.new()
	var cells := map.drive.keys()
	var rows := {}
	for cell: Vector2i in cells:
		if not rows.has(cell.y):
			rows[cell.y] = []
		rows[cell.y].append(cell.x)
	for y: int in rows:
		var xs: Array = rows[y]
		xs.sort()
		var from: int = xs[0]
		var last: int = xs[0]
		var shade := _shade(map, Vector2i(from, y))
		for i in range(1, xs.size() + 1):
			var x: int = xs[i] if i < xs.size() else -10
			var next := _shade(map, Vector2i(x, y)) if i < xs.size() else Color.BLACK
			if x == last + 1 and next == shade:
				last = x
				continue
			var top := Plot.ROAD_EDGE if y == LaneMap.GRID.position.y else float(y)
			var long := last + 1 - from
			blocks.box(Vector3(from + long / 2.0, SURFACE_HIGH / 2.0, (top + y + 1) / 2.0), Vector3(long, SURFACE_HIGH, y + 1 - top), shade)
			from = x
			last = x
			shade = next
	return blocks.mesh(Blocks.matte())


static func _shade(map: LaneMap, cell: Vector2i) -> Color:
	return GREYED if map.lanes.has(cell) and not map.usable.has(cell) else SURFACE


static func _lines_of(map: LaneMap) -> Mesh:
	var blocks := Blocks.new()
	for dash in map.centre:
		_flat(blocks, dash, BuildLook.BAY_LINE)
	for arrow: Dictionary in map.arrows:
		var corners := []
		for point in SideMarks.arrow_shape(Vector2(arrow.way)):
			var at: Vector2 = arrow.at + point * ARROW_SIZE
			corners.append(Vector3(at.x, LINE_HIGH, at.y))
		# The outline's hollow where the head meets the stem, so the head and the stem go down apart.
		blocks.face([corners[0], corners[1], corners[6]], Vector3.UP, BuildLook.BAY_LINE)
		blocks.face([corners[2], corners[3], corners[4], corners[5]], Vector3.UP, BuildLook.BAY_LINE)
	for cell: Vector2i in map.spaces:
		var space: Dictionary = map.spaces[cell]
		var is_used := CarParkRoute.why_not(map, cell) == ""
		var turn := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].find(space.faces)
		for line in space_lines({"what": Parking.SPACE, "cell": cell, "turn": turn}, is_used):
			_flat(blocks, line, BuildLook.BAY_LINE if is_used else UNUSED)
	return blocks.mesh(Blocks.vivid())


static func _flat(blocks: Blocks, rect: Rect2, color: Color) -> void:
	var middle := rect.get_center()
	blocks.box(Vector3(middle.x, LINE_HIGH, middle.y), Vector3(rect.size.x, 0.01, rect.size.y), color)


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
