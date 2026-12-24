class_name RoofLook
extends RefCounted

# A roof over any shape of floor, as two meshes: the top, and the walls and trim under it. It's one surface with no steps in it:
# every outside wall is the foot of a slope, as steep as all the rest, except the ends of wings, which are gables. So wings meet in
# valleys and corners turn by themselves. See _shape(). Every fold is on a half tile or across the corners of one, so half-tile
# squares cut the right way across show all of them.

const COLORS := {"planks": Color("8f7468"), "bricks": Color("b5583f")}
# Copper by how old it looks, as Roofs.age has it: bright, brown, brown going green, and green.
const COPPERS := [Color("ee8a52"), Color("93704f"), Color("8f9470"), Color("60af90")]
# Its lowest edge clears the top of the walls.
const BASE := PieceLook.HIGH + 0.11
const HALF := 0.5
const QUARTER := 0.25
const TRIM_DEEP := 0.12
# The low walls around a flat one, and how far up the roof itself is.
const FRONT_HIGH := 0.5
const DECK := 0.08
const ROW := 0.21
# A notch only goes in under the slope beside it when the house is this deep there, so under an ordinary slope its eaves are no more
# than halfway up. See _is_split() for one in a gable.
const NOTCH_DEEP := 4


# look is {what, of, turn, ages}, with ages from Roofs.ages for copper, and walls is the state's, for what the ends are made of. Gives {top, under}.
static func make(cells: Dictionary, look: Dictionary, walls: Dictionary) -> Dictionary:
	var top := Blocks.new()
	var under := Blocks.new()
	if look.what == "flat":
		_flat(top, under, cells, _colors(cells, look), walls)
	else:
		_sloping(top, under, cells, _shape(cells, look), _colors(cells, look), walls)
	return {"top": top.mesh(Blocks.copper_roof() if look.of == Roofs.COPPER else Blocks.roof()), "under": under.mesh(Blocks.eaves())}


# The ends as they are from in the room, which only shows in first person.
static func lining(cells: Dictionary, look: Dictionary, walls: Dictionary) -> ArrayMesh:
	var out := Blocks.new()
	if look.what != "flat":
		_ends_of(out, cells, _shape(cells, look), walls, true)
	return out.mesh(Blocks.lining())


# How high the roof is over any spot under it, as a function of the spot. look is as in make().
static func height(cells: Dictionary, look: Dictionary) -> Callable:
	if look.what == "flat":
		return func(_at: Vector2) -> float: return BASE + DECK - 0.1
	var shape := _shape(cells, look)
	return func(at: Vector2) -> float: return BASE + shape.call(at, at)


# Each tile's colour, as {cell: color}. Only copper's goes by the tile, and never its shape.
static func _colors(cells: Dictionary, look: Dictionary) -> Dictionary:
	var ages: Dictionary = look.get("ages", {})
	var out := {}
	for cell in cells:
		out[cell] = COPPERS[ages.get(cell, 0)] if look.of == Roofs.COPPER else COLORS[look.of]
	return out


# Gives how high it is over a spot. The second spot is the middle of the square being drawn, which says which rectangles count.
static func _shape(cells: Dictionary, look: Dictionary) -> Callable:
	if look.what == "skillion":
		var way: Vector2i = Plot.SIDES[look.turn]
		var along := cells.keys().map(func(cell): return Vector2(cell).dot(way))
		# A tile is named for its corner nearest 0, 0, which is its high side when it goes up towards there.
		var from: float = along.min() - (1.0 if way.x + way.y < 0 else 0.0)
		var lean: float = minf(Roofs.LEANS, Roofs.LEANS_HIGHEST / (along.max() - along.min() + 1.0))
		return func(at: Vector2, _inside: Vector2) -> float: return (at.dot(way) - from) * lean
	var whole := _with_notches(cells)
	var rects := Roofs.rects(whole)
	var gables := {} if look.what == "hip" else _gables(whole, rects, look.turn, cells)
	# The four sides each slopes up from. One at a gable is out of the way, so the ridge goes on over the wall.
	var shapes := []
	var tallest := 0.0
	for rect in rects:
		var last := rect.end - Vector2i.ONE
		var low := Vector2(rect.position)
		var high := Vector2(rect.end)
		for axis in 2:
			var back := Vector2i.ZERO
			back[axis] = -1
			if gables.has(Edges.between(rect.position, rect.position + back)):
				low[axis] = -INF
			if gables.has(Edges.between(last, last - back)):
				high[axis] = INF
		shapes.append({"room": Rect2(rect).grow(Roofs.EAVES), "low": low, "high": high})
		var wide := high - low
		tallest = maxf(tallest, minf(wide.x, wide.y) / 2.0)
	var slope := minf(Roofs.SLOPE, Roofs.HIGHEST / tallest)
	# The ones that reach each tile, because a big house has many.
	var near := {}
	return func(at: Vector2, inside: Vector2) -> float:
		var cell := Vector2i(inside.floor())
		if not near.has(cell):
			near[cell] = shapes.filter(func(one): return one.room.intersects(Rect2(cell, Vector2.ONE)))
		var out := -INF
		for one in near[cell]:
			if one.room.has_point(inside):
				var up: Vector2 = (at - one.low).min(one.high - at)
				out = maxf(out, minf(up.x, up.y))
		return out * slope


# Whether turning it makes no difference over these, because the same walls are gables both ways.
static func is_same_turned(cells: Dictionary, what: String) -> bool:
	if what != "gable":
		return Roofs.DESIGNS[what].turns == 1
	var whole := _with_notches(cells)
	var rects := Roofs.rects(whole)
	return _gables(whole, rects, 0, cells) == _gables(whole, rects, 1, cells)


# These with the small notches in their outline filled in, one tile deep and no more than a third of that side. The roof's shaped as
# if they weren't there, so the slope beside each comes to its wall a little higher up, and the ridge stays straight.
static func _with_notches(cells: Dictionary) -> Dictionary:
	var out := cells.duplicate()
	var rects := Roofs.rects(cells)
	# Many pairs in a big house join up into the same one.
	var joined := {}
	for i in rects.size():
		for j in i:
			joined[rects[i].merge(rects[j])] = true
	for rect in joined:
		for cell in _notches(cells, rect):
			out[cell] = true
	return out


# What this is short of being all floor, or [] if that's more than small notches.
static func _notches(cells: Dictionary, rect: Rect2i) -> Array:
	var out := []
	if mini(rect.size.x, rect.size.y) < 3:
		return out
	# They're only one tile deep, so any gap further in rules it out. Most show up at the corners.
	var inner := rect.grow(-1)
	var last := inner.end - Vector2i.ONE
	if [inner.position, last, Vector2i(inner.position.x, last.y), Vector2i(last.x, inner.position.y)].any(func(cell): return not cells.has(cell)):
		return out
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var cell := Vector2i(x, y)
			if not cells.has(cell):
				if inner.has_point(cell):
					return []
				out.append(cell)
	var on_side := {}
	for cell in out:
		# The sides it's right beside, with floor behind it.
		var sides := Plot.SIDES.filter(func(side): return not rect.has_point(cell + side) and cells.has(cell - side))
		if sides.is_empty():
			return []
		for side in sides:
			on_side[side] = on_side.get(side, 0) + 1
	for side in on_side:
		var axis := 0 if side.x != 0 else 1
		if rect.size[axis] < NOTCH_DEEP or on_side[side] * 3 > rect.size[1 - axis]:
			return []
	return out


# The outside walls that are gables, as {edge: true}. Only a wall with a corner at both ends can be one, never two that share a
# corner, and not one that _is_split(). floor is the real floor, without its notches filled in. A wing gets one when it's at least as
# long as it's wide. Turned, only the wings that go across the biggest part do, and its own ends slope, or a plain house has its
# ridge the short way.
static func _gables(cells: Dictionary, rects: Array[Rect2i], turn: int, floor: Dictionary) -> Dictionary:
	var ends := _ends(cells).filter(func(end): return not _is_split(end, floor))
	var wings := ends.filter(func(end): return end.deep >= end.cells.size())
	if turn == 1:
		var biggest := rects[0]
		for rect in rects:
			if rect.get_area() > biggest.get_area():
				biggest = rect
		var axis := 0 if biggest.size.x <= biggest.size.y else 1
		var turned := ends.filter(func(end): return end.out[axis] != 0 and (end in wings or ends.any(func(other): return _is_across(end, other))))
		if not turned.is_empty():
			wings = turned
	# The narrowest first, so a ridge goes along what it's over, then those with one at the other end too.
	for wing in wings:
		wing.is_pair = wings.any(func(other): return _is_across(wing, other))
	wings.sort_custom(func(one, other):
		if one.cells.size() != other.cells.size():
			return one.cells.size() < other.cells.size()
		if one.is_pair != other.is_pair:
			return one.is_pair
		return one.out.x == 0 and other.out.x != 0)
	var out := {}
	var has_one := []
	for wing in wings:
		if has_one.any(func(other): return (other.out.x == 0) != (wing.out.x == 0) and wing.cells.any(func(cell): return other.cells.has(cell))):
			continue
		has_one.append(wing)
		for cell in wing.cells:
			out[Edges.between(cell, cell + wing.out)] = true
	return out


# Every straight stretch of outside wall with a corner at both ends: {out, cells, deep}, where deep is how far back from it there's
# floor all the way along.
static func _ends(cells: Dictionary) -> Array:
	var out := []
	for side in Plot.SIDES:
		var along := Vector2i(absi(side.y), absi(side.x))
		for cell in cells:
			if cells.has(cell + side) or cells.has(cell - along) or cells.has(cell - along + side):
				continue
			var run := [cell]
			while cells.has(run.back() + along) and not cells.has(run.back() + along + side):
				run.append(run.back() + along)
			if cells.has(run.back() + along + side):
				continue
			var deep := 1
			while run.all(func(one): return cells.has(one - side * deep)):
				deep += 1
			out.append({"out": side, "cells": run, "deep": deep})
	return out


# Whether a gable here would have a tall slot cut up into it, over a notch with wall on both sides. One that comes no higher than a
# notch under an ordinary slope is fine, and so is one at the corner, where the gable only stops short.
static func _is_split(end: Dictionary, floor: Dictionary) -> bool:
	var wide: int = end.cells.size()
	var slope := minf(Roofs.SLOPE, Roofs.HIGHEST / (wide / 2.0))
	var walls := range(wide).filter(func(i): return floor.has(end.cells[i]))
	return range(walls.front(), walls.back()).any(func(i): return not floor.has(end.cells[i]) and minf(mini(i + 1, wide - i), wide / 2.0) * slope > Roofs.SLOPE + 0.01)


# Whether these are the two sides of a house, straight across from each other for nearly all of their length.
static func _is_across(one: Dictionary, other: Dictionary) -> bool:
	if one.out != -other.out:
		return false
	var axis := 0 if one.out.x != 0 else 1
	var far: int = other.cells[0][axis]
	var facing: Array = one.cells.filter(func(cell):
		var there: Vector2i = cell
		there[axis] = far
		return other.cells.has(there))
	return facing.size() * 4 >= maxi(one.cells.size(), other.cells.size()) * 3 and one.deep + other.deep > absi(far - one.cells[0][axis])


static func _sloping(top: Blocks, under: Blocks, cells: Dictionary, shape: Callable, colors: Dictionary, walls: Dictionary) -> void:
	for cell in cells:
		for x in [0.0, HALF]:
			for y in [0.0, HALF]:
				_square(top, Vector2(cell) + Vector2(x, y), HALF, shape, colors[cell])
	_ends_of(under, cells, shape, walls, false)
	_eaves(top, under, cells, shape, colors)


# The wall over each outside edge. Lining it is the side that faces the room, and closes the gap over the walls under a slope too.
static func _ends_of(on: Blocks, cells: Dictionary, shape: Callable, walls: Dictionary, is_lining: bool) -> void:
	for edge in _rim(cells):
		var from: Vector2 = edge.from
		for i in 2:
			var a: Vector2 = from + edge.along * HALF * i
			var b: Vector2 = from + edge.along * HALF * (i + 1)
			var inside: Vector2 = (a + b) / 2.0 - edge.out * QUARTER
			var high_a: float = shape.call(a, inside)
			var high_b: float = shape.call(b, inside)
			if is_lining or maxf(high_a, high_b) >= 0.01:
				_end_wall(on, a, b, high_a, high_b, -edge.out if is_lining else edge.out, _is_stone(walls, edge.at))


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


static func _up(at: Vector2, high: float) -> Vector3:
	return Vector3(at.x, BASE + high, at.y)


# The wall under the end of a gable or the high side of one slope, in boards or stones like the wall it stands on. out is the side it's seen from.
static func _end_wall(under: Blocks, a: Vector2, b: Vector2, high_a: float, high_b: float, out: Vector2, is_stone: bool) -> void:
	var lift := BASE - PieceLook.HIGH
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


# What sticks out past the walls, with a board along the end of it. Each bit is the colour of the tile it's beside, or at a
# corner the tile it's off the corner of.
static func _eaves(top: Blocks, under: Blocks, cells: Dictionary, shape: Callable, colors: Dictionary) -> void:
	var around := {}
	var is_beside := {}
	for cell in cells:
		for x in range(-1, 5):
			for y in range(-1, 5):
				var small: Vector2i = cell * 4 + Vector2i(x, y)
				if not cells.has(Vector2i((Vector2(small) / 4.0).floor())):
					var beside := x == clampi(x, 0, 3) or y == clampi(y, 0, 3)
					if beside or not is_beside.has(small):
						around[small] = colors[cell]
					if beside:
						is_beside[small] = true
	for small in around:
		var at := Vector2(small) * QUARTER
		_square(top, at, QUARTER, shape, around[small])
		var middle := at + Vector2.ONE * QUARTER / 2.0
		for side in Plot.SIDES:
			var next: Vector2i = small + side
			if around.has(next) or cells.has(Vector2i((Vector2(next) / 4.0).floor())):
				continue
			var out := Vector2(side)
			var ends := [middle + (out - out.orthogonal()) * QUARTER / 2.0, middle + (out + out.orthogonal()) * QUARTER / 2.0]
			var highs := ends.map(func(end): return shape.call(end, middle))
			under.face([_up(ends[0], highs[0] - TRIM_DEEP), _up(ends[1], highs[1] - TRIM_DEEP), _up(ends[1], highs[1] + 0.01), _up(ends[0], highs[0] + 0.01)], Vector3(out.x, 0.0, out.y), PieceLook.TRIM)


static func _flat(top: Blocks, under: Blocks, cells: Dictionary, covers: Dictionary, walls: Dictionary) -> void:
	for cell in cells:
		top.face([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN].map(func(corner): return _up(Vector2(cell) + corner, DECK - 0.1)), Vector3.UP, covers[cell])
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
