class_name RoofLook
extends RefCounted

# A roof over any shape of floor, as three meshes: a plain sheet, what's laid on it (see RoofCover), and the walls and trim under it. The
# sheet is one surface with no steps in it:
# every outside wall is the foot of a slope, as steep as all the rest, except the ends of wings, which are gables. So wings meet in
# valleys and corners turn by themselves. See _shape(). Every fold is on a half tile or across the corners of one, so half-tile
# squares cut the right way across show all of them.

const COLORS := {"planks": Color("a07d6b"), "bricks": Color("b5583f")}
# Copper by how old it looks, as Roofs.age has it: bright, brown, brown going green, and green.
const COPPERS := [Color("ee8a52"), Color("93704f"), Color("8f9470"), Color("60af90")]
# Its lowest edge clears the top of the walls.
const BASE := PieceLook.HIGH + 0.11
const HALF := 0.5
const QUARTER := 0.25
# Past the walls it only falls this much as fast, so its edge doesn't hide the windows.
const FLATTER := 0.2
# Where each tile's cut for the bits past the walls: how far they stick out, from either side of it, and the middle.
const CUTS := [0.0, Roofs.EAVES, HALF, 1.0 - Roofs.EAVES, 1.0]
# The board along an edge: how far down it goes, how far up on the end of a slope, and how thick it is.
const TRIM_DEEP := 0.14
const TRIM_UP := 0.09
const TRIM_THICK := 0.07
# How far apart the ends of the rafters are, along a low edge.
const RAFTER := Vector2(0.1, 0.13)
# The frame on a timber gable, when it's this many tiles wide.
const FRAMED_FROM := 3
# How far along each side of it the braces go, from its middle, before they meet the slope.
const BRACED := 0.45
# The low walls around a flat one, and how far up the roof itself is.
const FRONT_HIGH := 0.5
const DECK := 0.08
# The boards inside its ends.
const ROW := 0.21
# A notch only goes in under the slope beside it when the house is this deep there, so under an ordinary slope its eaves are no more
# than halfway up. See _is_split() for one in a gable.
const NOTCH_DEEP := 4


# look is {what, of, turn, ages}, with ages from Roofs.ages for copper, and walls is the state's, for what the ends are made of.
# Gives {sheet, top, under}.
static func make(cells: Dictionary, look: Dictionary, walls: Dictionary) -> Dictionary:
	var sheet := Blocks.new()
	var top := Blocks.new()
	var under := Blocks.new()
	var colors := _colors(cells, look)
	var downs := PackedVector2Array()
	if look.what == "flat":
		_flat(sheet, under, cells, colors, walls)
	else:
		downs = _sloping(sheet, top, under, cells, _shape(cells, look), look.of, colors, walls)
	return {"sheet": sheet.mesh(Blocks.roof()), "top": top.mesh(Blocks.roof(), Vector3.ONE, downs), "under": under.mesh(Blocks.eaves())}


# The ends as they are from in the room, which only shows in first person.
static func lining(cells: Dictionary, look: Dictionary, walls: Dictionary) -> ArrayMesh:
	var out := Blocks.new()
	if look.what != "flat":
		_line_ends(out, cells, _shape(cells, look), walls)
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
		return func(at: Vector2, _inside: Vector2) -> float: return _past_wall((at.dot(way) - from) * lean)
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
		return _past_wall(out * slope)


static func _past_wall(high: float) -> float:
	return high if high >= 0.0 else high * FLATTER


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


static func _sloping(sheet: Blocks, top: Blocks, under: Blocks, cells: Dictionary, shape: Callable, of: String, colors: Dictionary, walls: Dictionary) -> PackedVector2Array:
	var faces := []
	for cell in cells:
		_tile(faces, Vector2(cell), shape)
	_eaves(faces, under, cells, shape)
	for corners: Array in faces:
		# The dark between what's laid on it.
		var normal: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		sheet.face(corners, normal if normal.y > 0.0 else -normal, COLORS.get(of, COPPERS[1]).darkened(0.6))
	var downs := RoofCover.lay(top, faces, BASE, of, colors)
	_ends_of(under, cells, shape, walls)
	return downs


# The ends from in the room. This closes the gap over the walls under a slope too.
static func _line_ends(on: Blocks, cells: Dictionary, shape: Callable, walls: Dictionary) -> void:
	for edge in _rim(cells):
		var from: Vector2 = edge.from
		for i in 2:
			var a: Vector2 = from + edge.along * HALF * i
			var b: Vector2 = from + edge.along * HALF * (i + 1)
			var inside: Vector2 = (a + b) / 2.0 - edge.out * QUARTER
			_end_wall(on, a, b, shape.call(a, inside), shape.call(b, inside), -edge.out, _is_stone(walls, edge.at))


# One tile of it: all in one, or in quarters if it's folded anywhere. A fold's always along or across, or on the slant, and starts
# from a corner, the middle or halfway along a side, so if those are all flat, all of it is.
static func _tile(faces: Array, at: Vector2, shape: Callable) -> void:
	var middle := at + Vector2(HALF, HALF)
	var corners := [at, at + Vector2(1.0, 0.0), at + Vector2.ONE, at + Vector2(0.0, 1.0)]
	var highs := corners.map(func(spot): return shape.call(spot, middle))
	var high: float = shape.call(middle, middle)
	var is_flat := absf(highs[0] + highs[2] - high * 2.0) < 0.001 and absf(highs[1] + highs[3] - high * 2.0) < 0.001
	for i in 4:
		is_flat = is_flat and absf(shape.call((corners[i] + corners[(i + 1) % 4]) / 2.0, middle) * 2.0 - highs[i] - highs[(i + 1) % 4]) < 0.001
	if is_flat:
		faces.append(range(4).map(func(i): return _up(corners[i], highs[i])))
		return
	for x in [0.0, HALF]:
		for y in [0.0, HALF]:
			_square(faces, at + Vector2(x, y), Vector2(HALF, HALF), shape)


# One rectangle of it, folded whichever way the middle says, as two triangles, or as it is if it's flat.
static func _square(faces: Array, at: Vector2, size: Vector2, shape: Callable) -> void:
	var middle := at + size / 2.0
	var spots := [at, at + Vector2(size.x, 0.0), at + size, at + Vector2(0.0, size.y)]
	var points := spots.map(func(spot): return Vector3(spot.x, BASE + shape.call(spot, middle), spot.y))
	var high: float = BASE + shape.call(middle, middle)
	if absf(points[0].y + points[2].y - high * 2.0) < 0.001 and absf(points[1].y + points[3].y - high * 2.0) < 0.001:
		faces.append(points)
		return
	var is_first: bool = absf((points[0].y + points[2].y) / 2.0 - high) <= absf((points[1].y + points[3].y) / 2.0 - high)
	for three in [[0, 1, 2], [0, 2, 3]] if is_first else [[0, 1, 3], [1, 2, 3]]:
		faces.append(three.map(func(i): return points[i]))


static func _up(at: Vector2, high: float) -> Vector3:
	return Vector3(at.x, BASE + high, at.y)


# A bit of the end from in the room, in plain boards or stones. out is the side it's seen from.
static func _end_wall(under: Blocks, a: Vector2, b: Vector2, high_a: float, high_b: float, out: Vector2, is_stone: bool) -> void:
	var lift := BASE - PieceLook.HIGH
	var colors: Array = [StoneLook.STONES[0], StoneLook.STONES[1]] if is_stone else [TimberLook.BOARDS[0], TimberLook.BOARDS[1]]
	var wall := PackedVector2Array([Vector2(0.0, -lift), Vector2(HALF, -lift), Vector2(HALF, maxf(high_b, 0.0) - 0.02), Vector2(0.0, maxf(high_a, 0.0) - 0.02)])
	for row in ceili((maxf(high_a, high_b) + lift) / ROW):
		var strip := PackedVector2Array([Vector2(-1.0, row * ROW - lift), Vector2(1.0, row * ROW - lift), Vector2(1.0, (row + 1) * ROW - lift), Vector2(-1.0, (row + 1) * ROW - lift)])
		for part in RoofCover.cut(wall, strip):
			var corners: Array = Array(part).map(func(spot): return _up(a.lerp(b, spot.x / HALF) + out * Edges.THIN, spot.y))
			under.face(corners, Vector3(out.x, 0.0, out.y), colors[row % 2])


# The wall over each outside edge that's under the end of a gable or the high side of one slope, in what the wall it stands on is.
static func _ends_of(under: Blocks, cells: Dictionary, shape: Callable, walls: Dictionary) -> void:
	var lift := BASE - PieceLook.HIGH
	for run: Dictionary in _runs(cells, walls):
		# How high it is every half tile along.
		var highs := []
		for i in run.many * 2 + 1:
			var at: Vector2 = run.from + run.along * HALF * i
			highs.append(maxf(shape.call(at, at - run.out * QUARTER + run.along * (QUARTER if i == 0 else -QUARTER)), 0.0))
		var most: float = highs.max()
		if most < 0.01:
			continue
		var outline := PackedVector2Array([Vector2(run.many, -lift), Vector2(0.0, -lift)])
		for i in highs.size():
			outline.append(Vector2(i * HALF, highs[i] - 0.02))
		_clad(under, run, outline, most)
		for i in [0, run.many * 2]:
			if highs[i] > 0.05:
				_corner(under, run, i * HALF, highs[i] - 0.03)
		if not run.is_stone and run.is_whole and run.many >= FRAMED_FROM and highs.front() < 0.01 and highs.back() < 0.01:
			_frame(under, run, highs.find(most) * HALF if run.many % 2 == 0 or highs.count(most) < 2 else run.many / 2.0, most)


# Boards or stones over all of this outline, whose spots are how far along the run they are, and how high over BASE.
static func _clad(under: Blocks, run: Dictionary, outline: PackedVector2Array, high: float) -> void:
	var out := Vector3(run.out.x, 0.0, run.out.y)
	var low: float = BASE - PieceLook.HIGH
	var tall: float = StoneLook.ROW if run.is_stone else TimberLook.BOARD
	var line := hash(Vector2i((run.from * 2.0).round()))
	# What's behind them, dark in the gaps.
	for whole in RoofCover.cut(outline, PackedVector2Array([Vector2(-1.0, -1.0), Vector2(run.many + 1.0, -1.0), Vector2(run.many + 1.0, high + 1.0), Vector2(-1.0, high + 1.0)])):
		under.face(Array(whole).map(func(spot): return _on_run(run, spot, 0.04)), out, StoneLook.GAP if run.is_stone else TimberLook.LIP)
	for row in ceili((high + low) / tall):
		var from := -RoofCover._roll(line, row, 0) * 0.8
		var i := 0
		while from < run.many:
			i += 1
			var chance := RoofCover._roll(line, row, i)
			var to := from + (lerpf(0.3, 0.62, chance) if run.is_stone else lerpf(1.2, 3.0, chance))
			var bottom := row * tall - low
			var color: Color = (StoneLook.STONES if run.is_stone else TimberLook.BOARDS)[hash(Vector3i(line, row, i + 50)) & 3]
			var far: float = lerpf(StoneLook.LOW_OUT, StoneLook.HIGH_OUT, RoofCover._roll(line, row, i + 90)) if run.is_stone else TimberLook.LOW_OUT
			for part in RoofCover.cut(outline, PackedVector2Array([Vector2(from + 0.02, bottom + 0.02), Vector2(to, bottom + 0.02), Vector2(to, bottom + tall), Vector2(from + 0.02, bottom + tall)])):
				var out_at := func(spot: Vector2) -> float: return far if run.is_stone else lerpf(TimberLook.LOW_OUT, TimberLook.TOP_OUT, (spot.y - bottom) / tall)
				under.face(Array(part).map(func(spot): return _on_run(run, spot, out_at.call(spot))), out, color)
				# Its lower edge, and a stone's top.
				for j in part.size():
					var a := part[j]
					var b := part[(j + 1) % part.size()]
					if absf(a.y - b.y) < 0.001 and (absf(a.y - bottom - 0.02) < 0.001 or run.is_stone):
						var is_low := absf(a.y - bottom - 0.02) < 0.001
						under.face([_on_run(run, a, 0.04), _on_run(run, b, 0.04), _on_run(run, b, out_at.call(b)), _on_run(run, a, out_at.call(a))], Vector3.DOWN if is_low else Vector3.UP, color.darkened(0.45) if is_low else color.lightened(0.08))
			from = to


# What's over the corner at the end of a run, because the boards or stones of its two sides only just meet there.
static func _corner(under: Blocks, run: Dictionary, along: float, high: float) -> void:
	if run.along.x < 0.5:
		return
	var low := BASE - PieceLook.HIGH
	under.box(_up(run.from + run.along * along, (high - low) / 2.0), Vector3(0.24, high + low, 0.24), StoneLook.STONES[1] if run.is_stone else TimberLook.LOG)


static func _on_run(run: Dictionary, spot: Vector2, out: float) -> Vector3:
	return _up(run.from + run.along * spot.x + run.out * out, spot.y)


# A post up the middle, a beam across the bottom, and a brace either side.
static func _frame(under: Blocks, run: Dictionary, middle: float, high: float) -> void:
	var bar := func(a: Vector2, b: Vector2) -> void:
		# There's a dark line down both sides, or it's lost in the shade.
		for one in [[0.13, 0.14, TimberLook.LOG], [0.2, 0.09, TimberLook.LIP.darkened(0.3)]]:
			var p := _on_run(run, a, one[1])
			var q := _on_run(run, b, one[1])
			under.box((p + q) / 2.0, Vector3(one[0], 0.09, p.distance_to(q)), one[2], Basis.looking_at((q - p).normalized(), Vector3(run.out.x, 0.0, run.out.y)))
	bar.call(Vector2(middle, -0.05), Vector2(middle, high - 0.05))
	bar.call(Vector2(0.0, 0.0), Vector2(run.many, 0.0))
	for end in [0.0, run.many]:
		bar.call(Vector2(middle, 0.05), Vector2(lerpf(middle, end, BRACED), high * (1.0 - BRACED) - 0.05))


# The outside edges, in straight runs of the same thing: {from, along, out, many, is_stone, is_whole}. from is the end that along goes
# from, and a whole one goes from corner to corner.
static func _runs(cells: Dictionary, walls: Dictionary) -> Array:
	var out := []
	for side in Plot.SIDES:
		var along := Vector2i(absi(side.y), absi(side.x))
		var is_edge := func(cell: Vector2i) -> bool: return cells.has(cell) and not cells.has(cell + side)
		for cell: Vector2i in cells:
			if not is_edge.call(cell):
				continue
			var is_stone := _is_stone(walls, Edges.between(cell, cell + side))
			var is_same := func(other: Vector2i) -> bool: return is_edge.call(other) and _is_stone(walls, Edges.between(other, other + side)) == is_stone
			if is_same.call(cell - along):
				continue
			var many := 1
			while is_same.call(cell + along * many):
				many += 1
			out.append({"from": Vector2(cell) + Vector2(maxi(side.x, 0), maxi(side.y, 0)), "along": Vector2(along), "out": Vector2(side), "many": many, "is_stone": is_stone,
				"is_whole": not is_edge.call(cell - along) and not is_edge.call(cell + along * many)})
	return out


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


# What sticks out past the walls, with a board along the end of it and the ends of the rafters under its low sides.
static func _eaves(faces: Array, under: Blocks, cells: Dictionary, shape: Callable) -> void:
	var around := _past_walls(cells)
	for small: Vector2i in around:
		var room := _room_of(small)
		_square(faces, room.position, room.size, shape)
		var middle := room.get_center()
		for side in Plot.SIDES:
			var next: Vector2i = small + side
			if around.has(next) or cells.has(_tile_of(next)):
				continue
			var out := Vector2(side)
			var along := Vector2(absf(out.y), absf(out.x))
			var edge := middle + out * room.size / 2.0
			var ends := [edge - along * room.size / 2.0, edge + along * room.size / 2.0]
			var highs := ends.map(func(end): return shape.call(end, middle))
			var is_low := _is_low(shape, highs, edge, out, middle)
			_trim(under, ends, highs, out, is_low)
			# One each half tile, starting at the walls' corners.
			var which := posmod(small.x if along.x > 0.0 else small.y, 4)
			if is_low and which % 2 == 0:
				var turn := Vector3(absf(out.x), 0.0, absf(out.y)) * (Roofs.EAVES - 0.02) + Vector3(along.x, 0.0, along.y) * RAFTER.x + Vector3.UP * RAFTER.y
				var foot: Vector2 = ends[0] - out * (Roofs.EAVES / 2.0 - 0.03)
				under.box(_up(foot, highs[0] - 0.1), turn, TimberLook.LOG.darkened(0.12))


# The bits of a roof out past its walls. Each tile's cut in four each way, and a bit's named by its tile times 4 and which of them it is.
static func _past_walls(cells: Dictionary) -> Dictionary:
	var around := {}
	for cell in cells:
		if _is_inside(cells, cell):
			continue
		for x in range(-1, 5):
			for y in range(-1, 5):
				var small: Vector2i = cell * 4 + Vector2i(x, y)
				if not cells.has(_tile_of(small)):
					around[small] = true
	return around


# Whether the rain runs off this edge: it's level, and the roof goes up from it.
static func _is_low(shape: Callable, highs: Array, edge: Vector2, out: Vector2, middle: Vector2) -> bool:
	return absf(highs[0] - highs[1]) < 0.001 and shape.call(edge - out * 0.05, middle) > highs[0] + 0.001


# Every edge the rain runs off, all along the end of the eaves, as [{from, to, out, high}]. roofs is every tile with a roof, as one
# that comes up against another roof has no edge there. look is as in make().
static func low_edges(cells: Dictionary, look: Dictionary, roofs: Dictionary) -> Array:
	if look.what == "flat":
		return []
	var shape := _shape(cells, look)
	var around := _past_walls(cells)
	# The bits of edge on each line, as {[out, how far out]: [[from, to, high]]}, along the line.
	var lines := {}
	for small: Vector2i in around:
		if roofs.has(_tile_of(small)):
			continue
		var room := _room_of(small)
		var middle := room.get_center()
		for side in Plot.SIDES:
			var next: Vector2i = small + side
			if around.has(next) or cells.has(_tile_of(next)):
				continue
			# Past the end of its own wall, in front of the roof beside it, that one's edge is there.
			var behind := _tile_of(small) - side
			if roofs.has(behind) and not cells.has(behind):
				continue
			var out := Vector2(side)
			var along := out.abs().orthogonal().abs()
			var edge := middle + out * room.size / 2.0
			var half: Vector2 = along * room.size / 2.0
			var highs := [shape.call(edge - half, middle), shape.call(edge + half, middle)]
			if _is_low(shape, highs, edge, out, middle):
				lines.get_or_add([side, roundi(edge.dot(out) * 20.0)], []).append([(edge - half).dot(along), (edge + half).dot(along), highs[0], edge - half])
	var found := []
	for line in lines:
		var out := Vector2(line[0])
		var along := out.abs().orthogonal().abs()
		var bits: Array = lines[line]
		bits.sort_custom(func(one, other): return one[0] < other[0])
		var last := {}
		for bit in bits:
			if not last.is_empty() and absf(last.end - bit[0]) < 0.01 and absf(last.high - BASE - bit[2]) < 0.01:
				last.end = bit[1]
				last.to = bit[3] + along * (bit[1] - bit[0])
				continue
			last = {"from": bit[3], "to": bit[3] + along * (bit[1] - bit[0]), "out": out, "high": BASE + bit[2], "end": bit[1]}
			found.append(last)
	return found


# Whether there's more roof on every side of a tile, and off every corner.
static func _is_inside(cells: Dictionary, cell: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if not cells.has(cell + Vector2i(x, y)):
				return false
	return true


# The board along one edge. On the end of a slope it comes up past the ends of the rows. A low one stays under them.
static func _trim(under: Blocks, ends: Array, highs: Array, out: Vector2, is_low: bool) -> void:
	var up := -0.005 if is_low else TRIM_UP
	var normal := Vector3(out.x, 0.0, out.y)
	var color := TimberLook.LOG.darkened(0.04)
	var a := _up(ends[0], highs[0])
	var b := _up(ends[1], highs[1])
	var inner := -normal * TRIM_THICK
	under.face([a + Vector3.DOWN * TRIM_DEEP, b + Vector3.DOWN * TRIM_DEEP, b + Vector3.UP * up, a + Vector3.UP * up], normal, color)
	if not is_low:
		under.face([a + Vector3.UP * up, b + Vector3.UP * up, b + inner + Vector3.UP * up, a + inner + Vector3.UP * up], Vector3.UP, color.lightened(0.06))
		under.face([a + inner, b + inner, b + inner + Vector3.UP * up, a + inner + Vector3.UP * up], -normal, color.darkened(0.1))


static func _tile_of(small: Vector2i) -> Vector2i:
	return Vector2i(floori(small.x / 4.0), floori(small.y / 4.0))


static func _room_of(small: Vector2i) -> Rect2:
	var tile := _tile_of(small)
	var which := small - tile * 4
	return Rect2(Vector2(tile) + Vector2(CUTS[which.x], CUTS[which.y]), Vector2(CUTS[which.x + 1] - CUTS[which.x], CUTS[which.y + 1] - CUTS[which.y]))


static func _flat(sheet: Blocks, under: Blocks, cells: Dictionary, covers: Dictionary, walls: Dictionary) -> void:
	for cell in cells:
		sheet.face([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN].map(func(corner): return _up(Vector2(cell) + corner, DECK - 0.1)), Vector3.UP, covers[cell])
	var low := BASE - PieceLook.HIGH
	for run in _runs(cells, walls):
		var outline := PackedVector2Array([Vector2(run.many, -low), Vector2(0.0, -low), Vector2(0.0, FRONT_HIGH), Vector2(run.many, FRONT_HIGH)])
		_clad(under, run, outline, FRONT_HIGH)
		_clad(under, run.merged({"out": -run.out}, true), outline, FRONT_HIGH)
		for end in [0.0, run.many]:
			_corner(under, run, end, FRONT_HIGH)
		var middle: Vector2 = run.from + run.along * run.many / 2.0
		var size: Vector3 = Vector3(run.along.x, 0.0, run.along.y) * (run.many + 0.3) + Vector3(absf(run.out.x), 0.0, absf(run.out.y)) * 0.3 + Vector3.UP * 0.1
		under.box(_up(middle, FRONT_HIGH), size, StoneLook.CAP if run.is_stone else TimberLook.LOG)
