class_name LaneMap
extends RefCounted

# Car parks: the lanes cars drive, worked out from the driveway and car spaces alone. Nothing here is saved or sent: every PC
# works out the same map from tile numbers, in tile order (y, then x), whatever order things were built in.
#
# A lane is driveway with no space on it. How wide it is at a tile is the side of the biggest square of lane holding that
# tile. Cars drive where a lane is two-way wide but not so wide it's an open area, and only between neighbours that one
# two-way square holds both of, so lanes that only touch at a corner or a tile aren't joined. A way in is driveway across
# the roadside strip to the tarmac. For now every lane is two-way, and every way in is a way out too.
#
# Later steps add to this: step 2 the routes from each way in and back to it (CarParkRoute), step 5 one-way lanes.

const ONE_WAY := 3
const TWO_WAY := 6
# A square of lane this big is an open area, not a lane: nobody would know where to drive.
const TOO_WIDE := 9
const ARROW_EVERY := 4
# No narrower, or it falls between the dots zoomed right out.
const DASH_WIDE := 0.2
# Lane arrows are long and thin, as they are on real roads. One near the end of a lane is moved in, so all of it is on the road.
const ARROW_LONG := 1.8
# About how long the dashes of the highway's edge line are across a way in. The same as in ground.gdshader.
const EDGE_DASH := 0.85
# The strip and the land.
const GRID := Rect2i(0, -2, Plot.SIZE.x, Plot.SIZE.y + 2)
const MOST_LINES := 3

const NO_WAY_IN := "No way in"
const NOT_FACING := "Doesn't face a lane"
const TWO_WAY_NEEDS := "Two-way needs %d wide (this is %d)"
const OPEN_AREA := "Too wide: add spaces or narrow it"
const TOO_NARROW := "Too narrow to drive through"
const UNUSED := "%d spaces unused: %s"
const UNUSED_ONE := "1 space unused: %s"
const MORE_UNUSED := "%d more spaces unused"

# {cell: true}, every finished driveway tile.
var drive := {}
# {cell: true}, the road tiles that are asphalt. The rest are gravel.
var asphalt := {}
# {cell: width}, driveway with no space on it.
var lanes := {}
# {cell: Array[Vector2i]}, the side neighbours a car may move to from a tile it can drive on, in Plot.SIDES order. Only
# worked out when it's asked for, since only drivers need it.
var ways: Dictionary:
	get:
		if _ways == null:
			_ways = _make_ways()
		return _ways
var _ways: Variant = null
var _joined := PackedByteArray()
var _width := PackedInt32Array()
# {cell: true}, tiles a car can reach from a way in.
var usable := {}
# The ways in, left to right: {"from", "to" (not included), "wide", "why"}.
var openings: Array[Dictionary] = []
# {space's cell: {"mouth": the two tiles in front of its open end, "faces": which way that is, "why": "" if it's used}}
var spaces := {}
# {cell: why} for every lane tile cars can't use.
var why_at := {}
# The painted marks, flat, in tiles: centre dashes, and arrows {"at", "way"} on the side traffic going that way keeps to.
var centre: Array[Rect2] = []
var arrows: Array[Dictionary] = []
# For each tile of GRID a car can reach, how its lane runs: 1 along the highway or 2 away from it, how many half tiles its middle
# is from the tile's corner nearest 0, 0, plus 128, from bit 8, and how wide it is from bit 16. 0 where lanes meet.
var runs := PackedInt32Array()
# For a map with ghosts in it, or a build being moved: the map of what's built, so placing can show its routes' answers.
var base: LaneMap

# Bumped whenever driveway or a car space changes anywhere, so kept maps are only used while they're right.
static var _layout := 0
static var _kept: Array[Dictionary] = []
const KEEPS := 4
# The map of what's built is kept apart from the previews, so placing never pushes it out (nor the routes kept on it).
static var _built := {}


static func changed() -> void:
	_layout += 1


static func layout() -> int:
	return _layout


static func of(state: Dictionary) -> LaneMap:
	return preview(state, [])


# The map of the state with ghosts (builds being placed, counted as finished) in it, and build moving taken out. The last
# few are kept, so asking every frame costs nothing until something changes.
static func preview(state: Dictionary, ghosts: Array, moving := 0) -> LaneMap:
	var is_built := ghosts.is_empty() and moving == 0
	if is_built and not _built.is_empty() and is_same(_built.builds, state.builds) and _built.layout == _layout:
		return _built.map
	var places := ghosts.map(Plot.place_of)
	for kept: Dictionary in _kept:
		if is_same(kept.builds, state.builds) and kept.layout == _layout and kept.moving == moving and kept.places == places:
			return kept.map
	var drive_cells: Array[Vector2i] = []
	var spaces_at: Array[Dictionary] = []
	var asphalt_cells: Array[Vector2i] = []
	for id: int in state.builds:
		if id != moving:
			_gather(state.builds[id], drive_cells, spaces_at, asphalt_cells)
	for ghost: Dictionary in ghosts:
		_gather(ghost.merged({"left": 0}, true), drive_cells, spaces_at, asphalt_cells)
	if is_built:
		var is_same_lanes: bool = not _built.is_empty() and _built.drive == drive_cells and _built.spaces == spaces_at
		var map: LaneMap = _built.map._resurfaced(asphalt_cells) if is_same_lanes else make(drive_cells, spaces_at, asphalt_cells)
		_built = {"builds": state.builds, "layout": _layout, "map": map, "drive": drive_cells, "spaces": spaces_at}
		return map
	var out := make(drive_cells, spaces_at, asphalt_cells)
	out.base = of(state)
	_kept.push_front({"builds": state.builds, "layout": _layout, "moving": moving, "places": places, "map": out})
	if _kept.size() > KEEPS:
		_kept.pop_back()
	return out


static func _gather(build: Dictionary, drive_cells: Array[Vector2i], spaces_at: Array[Dictionary], asphalt_cells: Array[Vector2i]) -> void:
	if not build.has("cell") or build.get("left", 0) > 0:
		return
	if Parking.is_road(build.what):
		drive_cells.append(Vector2i(build.cell))
		if build.what == Parking.ASPHALT:
			asphalt_cells.append(Vector2i(build.cell))
	elif build.what == Parking.SPACE:
		spaces_at.append({"cell": Vector2i(build.cell), "turn": int(build.turn)})


# The side traffic going this way drives on: going towards x 0 it's +y, as on the highway's near lane.
static func keep_left(way: Vector2i) -> Vector2i:
	return Vector2i(way.y, -way.x)


# The two tiles just in front of a space's open end.
static func mouth_of(space: Dictionary) -> Array[Vector2i]:
	var area := Plot.area({"what": Parking.SPACE, "cell": space.cell, "turn": space.turn})
	var way := Plot.side_way("front", space.turn)
	var out: Array[Vector2i] = []
	match way:
		Vector2i.UP:
			for x in range(area.position.x, area.end.x):
				out.append(Vector2i(x, area.position.y - 1))
		Vector2i.DOWN:
			for x in range(area.position.x, area.end.x):
				out.append(Vector2i(x, area.end.y))
		Vector2i.LEFT:
			for y in range(area.position.y, area.end.y):
				out.append(Vector2i(area.position.x - 1, y))
		_:
			for y in range(area.position.y, area.end.y):
				out.append(Vector2i(area.end.x, y))
	return out


static func two_way_words(wide: int) -> String:
	return TWO_WAY_NEEDS % [TWO_WAY, wide]


# Why cars won't use this space, or "" if they will (or it isn't known).
func why_unused(space: Dictionary) -> String:
	return spaces.get(Vector2i(space.cell), {}).get("why", "")


# Why cars won't use this driveway or car space, or "": for a space why it's unused, for driveway on the land why its lane
# can't be driven, and across the roadside why its way in is no good.
func why_of(build: Dictionary) -> String:
	if build.what == Parking.SPACE:
		return why_unused(build)
	var cell := Vector2i(build.cell)
	if cell.y >= 0:
		return why_at.get(cell, "")
	for opening: Dictionary in openings:
		if cell.x >= opening.from and cell.x < opening.to:
			return opening.why
	return ""


# Whether a way in is asphalt all the way across where it meets the highway.
func is_asphalt(opening: Dictionary) -> bool:
	for x in range(opening.from, opening.to):
		if not asphalt.has(Vector2i(x, GRID.position.y)):
			return false
	return true


# Whether the highway's tar runs into a way in: it's asphalt, and cars use it.
func joins(opening: Dictionary) -> bool:
	return opening.why == "" and is_asphalt(opening)


# The way in at this column of the highway, or {}.
func opening_at(x: int) -> Dictionary:
	for opening: Dictionary in openings:
		if x >= opening.from and x < opening.to:
			return opening
	return {}


# The roadside a way in goes over.
static func mouth_at(opening: Dictionary) -> Rect2i:
	return Rect2i(opening.from, GRID.position.y, opening.wide, -GRID.position.y)


# Whether the line cars wait behind on their way out here is a Stop, and not a Give way. One marked column is enough, so making
# it wider doesn't change it. stop_lines is {x: true}. A road with no line on it, as gravel has, is never one.
func is_stop(opening: Dictionary, stop_lines: Dictionary) -> bool:
	return joins(opening) and _is_marked(opening, stop_lines)


# The columns to mark as Stop once this way in is one, or isn't any more. The rest stay as they are, and marks where there's no way
# in now are dropped.
func with_stop(opening: Dictionary, is_on: bool, stop_lines: Dictionary) -> Dictionary:
	var out := {}
	for one: Dictionary in openings:
		if is_on if one.from == opening.from else _is_marked(one, stop_lines):
			for x in range(one.from, one.to):
				out[x] = true
	return out


static func _is_marked(opening: Dictionary, stop_lines: Dictionary) -> bool:
	return range(opening.from, opening.to).any(func(x: int) -> bool: return stop_lines.has(x))


# The highway's near edge line from one column to another, in stretches: broken into dashes across every way in it runs into, as
# ground.gdshader paints it.
func edge_line(from: float, to: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var at := from
	for opening in openings:
		if not joins(opening) or opening.from >= to or opening.to <= from:
			continue
		out.append(Vector2(at, opening.from))
		var pieces := floori(opening.wide / EDGE_DASH * 0.5) * 2 + 1
		var each := float(opening.wide) / pieces
		for i in range(1, pieces, 2):
			out.append(Vector2(opening.from + i * each, opening.from + (i + 1) * each))
		at = opening.to
	out.append(Vector2(at, to))
	return out


func usable_spaces() -> int:
	return spaces.values().filter(func(one: Dictionary) -> bool: return one.why == "").size()


# "8 spaces unused: no way in", one line for each reason, most first.
func unused_words() -> Array[String]:
	return words_for(spaces.values().map(func(one: Dictionary) -> String: return one.why))


# The same, for each space's reason ("" if it's used).
static func words_for(reasons: Array) -> Array[String]:
	var counts := {}
	for why: String in reasons:
		if why != "":
			counts[why] = counts.get(why, 0) + 1
	var whys := counts.keys()
	whys.sort_custom(func(a: String, b: String) -> bool: return [-int(counts[a]), a] < [-int(counts[b]), b])
	var out: Array[String] = []
	var rest := 0
	for i in whys.size():
		var why: String = whys[i]
		var many: int = counts[why]
		if whys.size() > MOST_LINES and i >= MOST_LINES - 1:
			rest += many
			continue
		var lowered := why.substr(0, 1).to_lower() + why.substr(1)
		out.append(UNUSED_ONE % lowered if many == 1 else UNUSED % [many, lowered])
	if rest > 0:
		out.append(MORE_UNUSED % rest)
	return out


static func _index(cell: Vector2i) -> int:
	return (cell.y - GRID.position.y) * GRID.size.x + cell.x - GRID.position.x



static func make(drive_cells: Array[Vector2i], spaces_at: Array[Dictionary], asphalt_cells: Array[Vector2i] = []) -> LaneMap:
	var out := LaneMap.new()
	for cell in asphalt_cells:
		out.asphalt[cell] = true
	var w := GRID.size.x
	var n := w * GRID.size.y
	var paved := PackedByteArray()
	paved.resize(n)
	var top := GRID.position.y
	# Only the rows and columns with driveway in them are gone over.
	var x0 := w
	var x1 := -1
	var y0 := GRID.size.y
	var y1 := -1
	for cell in drive_cells:
		if cell.x >= 0 and cell.x < w and cell.y >= top and cell.y < GRID.end.y:
			var gy := cell.y - top
			paved[gy * w + cell.x] = 1
			x0 = mini(x0, cell.x)
			x1 = maxi(x1, cell.x)
			y0 = mini(y0, gy)
			y1 = maxi(y1, gy)
	var sorted := spaces_at.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a.cell.y, a.cell.x, a.turn] < [b.cell.y, b.cell.x, b.turn])
	var lane := paved.duplicate()
	for space: Dictionary in sorted:
		var area := Plot.area({"what": Parking.SPACE, "cell": space.cell, "turn": space.turn}).intersection(GRID)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				lane[(y - top) * w + x] = 0
	var width := PackedInt32Array()
	width.resize(n)
	var joins := PackedByteArray()
	joins.resize(n)
	var reached := PackedByteArray()
	reached.resize(n)
	if x1 >= 0:
		_widths(lane, width, x0, x1, y0, y1)
		_join_up(lane, width, joins, x0, x1, y0, y1)
	# The ways in: runs of lane where the strip meets the tarmac.
	var queue := PackedInt32Array()
	var x := 0
	while x < w:
		if lane[x] == 0:
			x += 1
			continue
		var from := x
		var widest := 0
		var is_drivable := false
		while x < w and lane[x] != 0:
			widest = maxi(widest, width[x])
			if width[x] >= TWO_WAY and width[x] < TOO_WIDE:
				is_drivable = true
				queue.append(x)
				reached[x] = 1
			x += 1
		var wide := x - from
		var why := ""
		if wide < ONE_WAY:
			why = TOO_NARROW
		elif wide < TWO_WAY:
			why = two_way_words(wide)
		elif not is_drivable:
			why = OPEN_AREA if widest >= TOO_WIDE else two_way_words(widest)
		out.openings.append({"from": from, "to": x, "wide": wide, "why": why})
		if why != "":
			for i in range(from, x):
				if reached[i] != 0:
					reached[i] = 0
			var kept := PackedInt32Array()
			for i in queue:
				if i < from or i >= x:
					kept.append(i)
			queue = kept
	# One search from all the ways in at once.
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var bits := joins[i]
		var nexts := [i + 1 if bits & 1 else -1, i + w if bits & 2 else -1, i - 1 if i % w > 0 and joins[i - 1] & 1 else -1, i - w if i >= w and joins[i - w] & 2 else -1]
		for next: int in nexts:
			if next >= 0 and reached[next] == 0:
				reached[next] = 1
				queue.append(next)
	# The public tables, in tile order.
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var i := gy * w + gx
			if paved[i] == 0:
				continue
			var cell := Vector2i(gx, gy + top)
			out.drive[cell] = true
			if lane[i] == 0:
				continue
			var wide := width[i]
			out.lanes[cell] = wide
			if reached[i] != 0:
				out.usable[cell] = true
			elif wide < TWO_WAY:
				out.why_at[cell] = two_way_words(wide)
			elif wide >= TOO_WIDE:
				out.why_at[cell] = OPEN_AREA
			else:
				out.why_at[cell] = NO_WAY_IN
	for space: Dictionary in sorted:
		var mouth := mouth_of(space)
		out.spaces[Vector2i(space.cell)] = {"mouth": mouth, "faces": Plot.side_way("front", space.turn), "why": _why_space(mouth, lane, width, reached)}
	_marks(out, reached, width, w, n)
	out._joined = joins
	out._width = width
	return out


# The same lanes with asphalt on these tiles. What a road's made of changes no lane and no route, so all of that's shared,
# and so are the routes kept on it.
func _resurfaced(asphalt_cells: Array[Vector2i]) -> LaneMap:
	var out := LaneMap.new()
	for field in ["drive", "lanes", "_ways", "_joined", "_width", "usable", "openings", "spaces", "why_at", "centre", "arrows", "runs"]:
		out.set(field, get(field))
	for kept in get_meta_list():
		out.set_meta(kept, get_meta(kept))
	for cell in asphalt_cells:
		out.asphalt[cell] = true
	return out


func _make_ways() -> Dictionary:
	var out := {}
	var w := GRID.size.x
	for cell: Vector2i in lanes:
		var wide: int = lanes[cell]
		if wide < TWO_WAY or wide >= TOO_WIDE:
			continue
		var i := _index(cell)
		var next_to: Array[Vector2i] = []
		if i >= w and _joined[i - w] & 2:
			next_to.append(cell + Vector2i.UP)
		if _joined[i] & 2:
			next_to.append(cell + Vector2i.DOWN)
		if cell.x > 0 and _joined[i - 1] & 1:
			next_to.append(cell + Vector2i.LEFT)
		if _joined[i] & 1:
			next_to.append(cell + Vector2i.RIGHT)
		out[cell] = next_to
	return out


static func _why_space(mouth: Array[Vector2i], lane: PackedByteArray, width: PackedInt32Array, reached: PackedByteArray) -> String:
	if mouth.any(func(cell: Vector2i) -> bool: return cell.y < 0 or not GRID.has_point(cell) or lane[_index(cell)] == 0):
		return NOT_FACING
	var widest := 0
	for cell in mouth:
		widest = maxi(widest, width[_index(cell)])
	if widest < TWO_WAY:
		return two_way_words(widest)
	if widest >= TOO_WIDE:
		return OPEN_AREA
	if mouth.any(func(cell: Vector2i) -> bool: return reached[_index(cell)] == 0):
		return NO_WAY_IN
	return ""


# How wide the lane is at each tile: the biggest square of lane holding it, up to TOO_WIDE.
static func _widths(lane: PackedByteArray, width: PackedInt32Array, x0: int, x1: int, y0: int, y1: int) -> void:
	var w := GRID.size.x
	# The biggest square with its bottom right corner at each tile.
	var square := PackedInt32Array()
	square.resize(lane.size())
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var i := gy * w + gx
			if lane[i] == 0:
				continue
			var side := 1
			if gx > x0 and gy > y0:
				side = mini(mini(square[i - 1], square[i - w]), square[i - w - 1]) + 1
			square[i] = mini(side, TOO_WIDE)
	# The biggest square with its corner in the same row, close enough to the right to reach this tile...
	var reach := PackedInt32Array()
	reach.resize(lane.size())
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var i := gy * w + gx
			if lane[i] == 0:
				continue
			var best := 0
			for d in mini(TOO_WIDE, x1 - gx + 1):
				var side := square[i + d]
				if side == 0:
					break
				if side > d and side > best:
					best = side
			reach[i] = best
	# ...and of those, the biggest that reaches up far enough too.
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var i := gy * w + gx
			if lane[i] == 0:
				continue
			var best := 0
			for d in mini(TOO_WIDE, y1 - gy + 1):
				var side := reach[i + d * w]
				if side == 0:
					break
				if side > d and side > best:
					best = side
			width[i] = best


# Which neighbours join: bit 1 to the right, bit 2 below. Both must be drivable, and one two-way square must hold both.
static func _join_up(lane: PackedByteArray, width: PackedInt32Array, joins: PackedByteArray, x0: int, x1: int, y0: int, y1: int) -> void:
	var w := GRID.size.x
	var bw := x1 - x0 + 1
	var bh := y1 - y0 + 1
	# How many two-way square corners there are above and left of each point, for counting them in any rectangle at once.
	var corners := PackedInt32Array()
	corners.resize((bw + 1) * (bh + 1))
	var square := PackedInt32Array()
	square.resize(lane.size())
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var i := gy * w + gx
			var side := 0
			if lane[i] != 0:
				side = 1
				if gx > x0 and gy > y0:
					side = mini(mini(square[i - 1], square[i - w]), square[i - w - 1]) + 1
			square[i] = mini(side, TWO_WAY)
			var bx := gx - x0
			var by := gy - y0
			corners[(by + 1) * (bw + 1) + bx + 1] = (1 if side >= TWO_WAY else 0) + corners[by * (bw + 1) + bx + 1] + corners[(by + 1) * (bw + 1) + bx] - corners[by * (bw + 1) + bx]
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var i := gy * w + gx
			if width[i] < TWO_WAY or width[i] >= TOO_WIDE:
				continue
			var bits := 0
			if gx < x1 and width[i + 1] >= TWO_WAY and width[i + 1] < TOO_WIDE and _count(corners, bw, x0, y0, x1, y1, gx + 1, gy, gx + TWO_WAY - 1, gy + TWO_WAY - 1) > 0:
				bits |= 1
			if gy < y1 and width[i + w] >= TWO_WAY and width[i + w] < TOO_WIDE and _count(corners, bw, x0, y0, x1, y1, gx, gy + 1, gx + TWO_WAY - 1, gy + TWO_WAY - 1) > 0:
				bits |= 2
			joins[i] = bits


# How many corners in this rectangle of the grid, both ends included.
static func _count(corners: PackedInt32Array, bw: int, x0: int, y0: int, x1: int, y1: int, ax: int, ay: int, bx: int, by: int) -> int:
	var left := clampi(ax, x0, x1) - x0
	var top := clampi(ay, y0, y1) - y0
	var right := clampi(bx, x0, x1) - x0 + 1
	var bottom := clampi(by, y0, y1) - y0 + 1
	var row := bw + 1
	return corners[bottom * row + right] - corners[top * row + right] - corners[bottom * row + left] + corners[top * row + left]



# Centre dashes and arrows down the middle of every stretch of lane cars use. Where lanes meet, nothing's painted.
static func _marks(out: LaneMap, reached: PackedByteArray, width: PackedInt32Array, w: int, n: int) -> void:
	# The length of the run of used tiles across and down through each tile, and where it starts.
	var across := PackedInt32Array()
	across.resize(n)
	var across_from := PackedInt32Array()
	across_from.resize(n)
	var down := PackedInt32Array()
	down.resize(n)
	var down_from := PackedInt32Array()
	down_from.resize(n)
	out.runs.resize(n)
	var h := n / w
	for gy in h:
		var gx := 0
		while gx < w:
			if reached[gy * w + gx] == 0:
				gx += 1
				continue
			var from := gx
			while gx < w and reached[gy * w + gx] != 0:
				gx += 1
			for x in range(from, gx):
				across[gy * w + x] = gx - from
				across_from[gy * w + x] = from
	for gx in w:
		var gy := 0
		while gy < h:
			if reached[gy * w + gx] == 0:
				gy += 1
				continue
			var from := gy
			while gy < h and reached[gy * w + gx] != 0:
				gy += 1
			for y in range(from, gy):
				down[y * w + gx] = gy - from
				down_from[y * w + gx] = from
	for i in n:
		if reached[i] == 0:
			continue
		var wide := width[i]
		var gy := i / w
		var gx := i % w
		var cell := Vector2i(gx, gy + GRID.position.y)
		if down[i] <= wide and across[i] > wide:
			out.runs[i] = 1 | (down_from[i] * 2 + down[i] - gy * 2 + 128) << 8 | down[i] << 16
			if down_from[i] != gy:
				continue
			var middle := float(cell.y) + down[i] / 2.0
			if posmod(cell.x, 2) == 0:
				out.centre.append(Rect2(cell.x, middle - DASH_WIDE / 2.0, 1.0, DASH_WIDE))
			if posmod(cell.x, ARROW_EVERY) == 0:
				var along := clampf(cell.x + 0.5, across_from[i] + ARROW_LONG / 2.0, across_from[i] + across[i] - ARROW_LONG / 2.0)
				for way in [Vector2i.LEFT, Vector2i.RIGHT]:
					out.arrows.append({"at": Vector2(along, middle) + Vector2(keep_left(way)) * wide / 4.0, "way": Vector2(way)})
		elif across[i] <= wide and down[i] > wide:
			out.runs[i] = 2 | (across_from[i] * 2 + across[i] - gx * 2 + 128) << 8 | across[i] << 16
			if across_from[i] != gx:
				continue
			var middle := float(cell.x) + across[i] / 2.0
			if posmod(cell.y, 2) == 0:
				out.centre.append(Rect2(middle - DASH_WIDE / 2.0, cell.y, DASH_WIDE, 1.0))
			if posmod(cell.y, ARROW_EVERY) == 0:
				var top := float(down_from[i] + GRID.position.y)
				var along := clampf(cell.y + 0.5, top + ARROW_LONG / 2.0, top + down[i] - ARROW_LONG / 2.0)
				for way in [Vector2i.UP, Vector2i.DOWN]:
					out.arrows.append({"at": Vector2(middle, along) + Vector2(keep_left(way)) * wide / 4.0, "way": Vector2(way)})
