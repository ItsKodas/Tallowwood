class_name RoofLook
extends RefCounted

# A roof over any shape of floor, as two meshes: the top, and the walls and trim under it. See Roofs.rects(): it's the highest of
# a simple roof over each rectangle that fits. Every fold is on a half tile or across the corners of one, so half-tile squares
# cut the right way across show all of them.

const COLORS := {"planks": Color("8f7468"), "bricks": Color("b5583f")}
# Its lowest edge clears the top of the walls.
const BASE := PieceLook.HIGH + 0.11
const HALF := 0.5
const QUARTER := 0.25
const TRIM_DEEP := 0.12
# The low walls around a flat one, and how far up the roof itself is.
const FRONT_HIGH := 0.5
const DECK := 0.08
const ROW := 0.21


# look is {what, of, turn}, and walls is the state's, for what the ends are made of. Gives {top, under}.
static func make(cells: Dictionary, look: Dictionary, walls: Dictionary) -> Dictionary:
	var top := Blocks.new()
	var under := Blocks.new()
	if look.what == "flat":
		_flat(top, under, cells, COLORS[look.of], walls)
	else:
		_sloping(top, under, cells, _shape(cells, look), COLORS[look.of], walls)
	return {"top": top.mesh(Blocks.roof()), "under": under.mesh(Blocks.eaves())}


# Gives how high it is over a spot. The second spot says which square that's the corner of, because there can be a step between two.
static func _shape(cells: Dictionary, look: Dictionary) -> Callable:
	if look.what == "skillion":
		var way: Vector2i = Plot.SIDES[look.turn]
		var along := cells.keys().map(func(cell): return Vector2(cell).dot(way))
		# A tile is named for its corner nearest 0, 0, which is its high side when it goes up towards there.
		var from: float = along.min() - (1.0 if way.x + way.y < 0 else 0.0)
		var lean: float = minf(Roofs.LEANS, Roofs.LEANS_HIGHEST / (along.max() - along.min() + 1.0))
		return func(at: Vector2, _inside: Vector2) -> float: return (at.dot(way) - from) * lean
	var rects := Roofs.rects(cells)
	# The two sides each slopes up from. A hipped one goes up from all four.
	var shapes := rects.map(func(rect: Rect2i):
		var axis := 0 if rect.size.x <= rect.size.y else 1
		return {"room": Rect2(rect).grow(Roofs.EAVES), "low": Vector2(rect.position), "high": Vector2(rect.end), "axes": [0, 1] if look.what == "hip" else [axis if look.turn == 0 else 1 - axis]})
	for one in shapes:
		one.ends = _turns_at(one, shapes)
	var widest: float = shapes.map(func(one): return one.axes.map(func(axis): return one.high[axis] - one.low[axis]).min()).max()
	var slope := minf(Roofs.SLOPE, Roofs.HIGHEST / (widest / 2.0))
	return func(at: Vector2, inside: Vector2) -> float:
		var out := -INF
		for one in shapes:
			if one.room.has_point(inside):
				var high := INF
				for axis in one.axes:
					high = minf(high, minf(at[axis] - one.low[axis], one.high[axis] - at[axis]))
				for end in one.ends:
					high = minf(high, (at[end.axis] - end.at) * end.way)
				out = maxf(out, high)
		return out * slope


# The ends of one wing that run into the side of another, like at the corner of an L. Those slope up instead of ending in a wall,
# so the ridges meet and turn the corner, and neither pokes out of the other's far side.
static func _turns_at(one: Dictionary, shapes: Array) -> Array:
	var out := []
	if one.axes.size() > 1:
		return out
	var across: int = one.axes[0]
	var along := 1 - across
	for side in [{"of": "low", "way": 1.0}, {"of": "high", "way": -1.0}]:
		if shapes.any(func(other): return other.axes == [along] and other[side.of][along] == one[side.of][along] and other.low[across] <= one.low[across] and other.high[across] >= one.high[across]):
			out.append({"axis": along, "at": one[side.of][along], "way": side.way})
	return out


static func _sloping(top: Blocks, under: Blocks, cells: Dictionary, shape: Callable, color: Color, walls: Dictionary) -> void:
	for cell in cells:
		for x in [0.0, HALF]:
			for y in [0.0, HALF]:
				_square(top, Vector2(cell) + Vector2(x, y), HALF, shape, color)
		# A step up to a higher part of it, between two tiles or in the middle of one.
		for axis in 2:
			for past in [0.0, HALF]:
				for along in [0.0, HALF]:
					var from := Vector2(cell)
					from[axis] += past
					from[1 - axis] += along
					var to := from
					to[1 - axis] += HALF
					var off := Vector2.ZERO
					off[axis] = QUARTER
					var middle := (from + to) / 2.0
					if past > 0.0 or cells.has(Vector2i((middle - off).floor())):
						_step(under, from, to, middle - off, middle + off, shape)
	for edge in _rim(cells):
		var from: Vector2 = edge.from
		for i in 2:
			var a: Vector2 = from + edge.along * HALF * i
			var b: Vector2 = from + edge.along * HALF * (i + 1)
			var inside: Vector2 = (a + b) / 2.0 - edge.out * QUARTER
			_end_wall(under, a, b, shape.call(a, inside), shape.call(b, inside), edge.out, _is_stone(walls, edge.at))
	_eaves(top, under, cells, shape, color)


# One square of it, folded whichever way the middle says.
static func _square(top: Blocks, at: Vector2, size: float, shape: Callable, color: Color) -> void:
	var middle := at + Vector2.ONE * size / 2.0
	var spots := [at, at + Vector2(size, 0.0), at + Vector2(size, size), at + Vector2(0.0, size)]
	var points := spots.map(func(spot): return Vector3(spot.x, BASE + shape.call(spot, middle), spot.y))
	var high: float = BASE + shape.call(middle, middle)
	var is_first: bool = absf((points[0].y + points[2].y) / 2.0 - high) <= absf((points[1].y + points[3].y) / 2.0 - high)
	for three in [[0, 1, 2], [0, 2, 3]] if is_first else [[0, 1, 3], [1, 2, 3]]:
		var corners: Array = three.map(func(i): return points[i])
		var normal: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		top.face(corners, normal if normal.y > 0.0 else -normal, color)


static func _step(under: Blocks, a: Vector2, b: Vector2, one: Vector2, other: Vector2, shape: Callable) -> void:
	var highs := [a, b].map(func(at): return [shape.call(at, one), shape.call(at, other)])
	if highs.all(func(pair): return absf(pair[0] - pair[1]) < 0.01):
		return
	var out := (other - one).normalized() * (1.0 if highs[0][0] + highs[1][0] > highs[0][1] + highs[1][1] else -1.0)
	under.face([_up(a, highs[0].min()), _up(b, highs[1].min()), _up(b, highs[1].max()), _up(a, highs[0].max())], Vector3(out.x, 0.0, out.y), PieceLook.BOARDS[0])


static func _up(at: Vector2, high: float) -> Vector3:
	return Vector3(at.x, BASE + high, at.y)


# The wall under the end of a gable or the high side of one slope, in boards or stones like the wall it stands on.
static func _end_wall(under: Blocks, a: Vector2, b: Vector2, high_a: float, high_b: float, out: Vector2, is_stone: bool) -> void:
	var lift := BASE - PieceLook.HIGH
	if maxf(high_a, high_b) < 0.01:
		return
	var colors: Array = [PieceLook.PAVING[0], PieceLook.PAVING[1]] if is_stone else PieceLook.BOARDS
	var wall := PackedVector2Array([Vector2(0.0, -lift), Vector2(HALF, -lift), Vector2(HALF, maxf(high_b, 0.0) - 0.02), Vector2(0.0, maxf(high_a, 0.0) - 0.02)])
	for row in ceili((maxf(high_a, high_b) + lift) / ROW):
		var strip := PackedVector2Array([Vector2(-1.0, row * ROW - lift), Vector2(1.0, row * ROW - lift), Vector2(1.0, (row + 1) * ROW - lift), Vector2(-1.0, (row + 1) * ROW - lift)])
		for part in Geometry2D.intersect_polygons(wall, strip):
			var corners: Array = Array(part).map(func(spot): return _up(a.lerp(b, spot.x / HALF) + out * Edges.THIN, spot.y))
			under.face(corners, Vector3(out.x, 0.0, out.y), colors[row % 2])


# Which of the walls round these are stone. It's all that a roof needs to know of them.
static func stones(cells: Dictionary, walls: Dictionary) -> Array:
	return _rim(cells).map(func(edge): return _is_stone(walls, edge.at))


static func _is_stone(walls: Dictionary, at: Vector2i) -> bool:
	# A door's the same as the wall beside it.
	if walls.get(at, {}).get("what", "") == "door":
		var along := Vector2i(0, 2) if at.x & 1 == 0 else Vector2i(2, 0)
		return [-2, -1, 1, 2].any(func(i): return "stone" in walls.get(at + along * i, {}).get("what", ""))
	return "stone" in walls.get(at, {}).get("what", "")


# Every outside edge: {at, from, along, out}.
static func _rim(cells: Dictionary) -> Array:
	var out := []
	for cell in cells:
		for side in Plot.SIDES:
			if not cells.has(cell + side):
				var middle := Vector2(cell) + Vector2.ONE * 0.5 + Vector2(side) * 0.5
				var along := Vector2(side).orthogonal()
				out.append({"at": Edges.between(cell, cell + side), "from": middle - along * 0.5, "along": along, "out": Vector2(side)})
	return out


# What sticks out past the walls, with a board along the end of it.
static func _eaves(top: Blocks, under: Blocks, cells: Dictionary, shape: Callable, color: Color) -> void:
	var around := {}
	for cell in cells:
		for x in range(-1, 5):
			for y in range(-1, 5):
				var small: Vector2i = cell * 4 + Vector2i(x, y)
				if not cells.has(Vector2i((Vector2(small) / 4.0).floor())):
					around[small] = true
	for small in around:
		var at := Vector2(small) * QUARTER
		_square(top, at, QUARTER, shape, color)
		var middle := at + Vector2.ONE * QUARTER / 2.0
		for side in Plot.SIDES:
			var next: Vector2i = small + side
			if around.has(next) or cells.has(Vector2i((Vector2(next) / 4.0).floor())):
				continue
			var out := Vector2(side)
			var ends := [middle + (out - out.orthogonal()) * QUARTER / 2.0, middle + (out + out.orthogonal()) * QUARTER / 2.0]
			var highs := ends.map(func(end): return shape.call(end, middle))
			under.face([_up(ends[0], highs[0] - TRIM_DEEP), _up(ends[1], highs[1] - TRIM_DEEP), _up(ends[1], highs[1] + 0.01), _up(ends[0], highs[0] + 0.01)], Vector3(out.x, 0.0, out.y), PieceLook.TRIM)


static func _flat(top: Blocks, under: Blocks, cells: Dictionary, color: Color, walls: Dictionary) -> void:
	for cell in cells:
		top.face([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN].map(func(corner): return _up(Vector2(cell) + corner, DECK - 0.1)), Vector3.UP, color)
	var high := FRONT_HIGH + BASE - PieceLook.HIGH
	for edge in _rim(cells):
		var is_stone := _is_stone(walls, edge.at)
		var colors: Array = [PieceLook.PAVING[0], PieceLook.PAVING[1]] if is_stone else PieceLook.BOARDS
		var middle: Vector2 = edge.from + edge.along * 0.5
		var size := func(deep: float, tall: float) -> Vector3: return Vector3(absf(edge.along.x) + absf(edge.out.x) * deep, tall, absf(edge.along.y) + absf(edge.out.y) * deep)
		for i in 3:
			under.box(Vector3(middle.x, PieceLook.HIGH + high * (i + 0.5) / 3.0, middle.y), size.call(PieceLook.THICK - 0.02 * (i % 2), high / 3.0 - 0.01), colors[i % 2])
		var cap: Vector3 = size.call(PieceLook.THICK + 0.1, 0.08)
		under.box(Vector3(middle.x, PieceLook.HIGH + high, middle.y), cap + Vector3(absf(edge.along.x), 0.0, absf(edge.along.y)) * PieceLook.THICK, PieceLook.TRIM)
