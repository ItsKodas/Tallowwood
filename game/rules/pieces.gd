class_name Pieces
extends RefCounted

# Laying out the pieces of a building. See Things.PIECES for what they are, and Edges for how places are named.


static func goes_at(what: String, at: Vector2i) -> bool:
	return is_on_land(at) and (Edges.is_cell(at) if Things.PIECES[what].is_floor else Edges.is_edge(at))


# One side of an edge is enough, so walls can stand along the end of the land.
static func is_on_land(at: Vector2i) -> bool:
	if Edges.is_cell(at):
		return Plot.is_land(Edges.cell_of(at))
	return Edges.is_edge(at) and Edges.sides(at).any(Plot.is_land)


# Doors next to each other go in twos, counted from the start of the row. is_door says whether there's one at an edge. This is
# the other one of the two, or null.
static func other_door(at: Vector2i, is_door: Callable) -> Variant:
	var along := Vector2i(0, 2) if at.x & 1 == 0 else Vector2i(2, 0)
	var before := 0
	while is_door.call(at - along * (before + 1)):
		before += 1
	var other := at - along if before % 2 == 1 else at + along
	return other if is_door.call(other) else null


static func far_from(spot: Vector2, at: Vector2i) -> float:
	if Edges.is_cell(at):
		return Plot.far_from(spot, Rect2i(Edges.cell_of(at), Vector2i.ONE))
	var wall := Edges.rect(at)
	return spot.distance_to(spot.clamp(wall.position, wall.end))


# Everywhere this goes when it's dragged from one place to another. Floors fill the tiles between. Walls run straight along
# from an edge, or, for an area, go round the tiles between.
static func laid(what: String, from: Vector2i, to: Vector2i, is_area: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var end := to.clamp(Vector2i.ZERO, Plot.SIZE * 2)
	if what == "door" or not from.clamp(Vector2i.ZERO, Plot.SIZE * 2) == from:
		if goes_at(what, from):
			out.append(from)
		return out
	if Things.PIECES[what].is_floor:
		if goes_at(what, from):
			for cell in Plot.cells(_tiles(from, end)):
				if Plot.is_land(cell):
					out.append(Edges.of_cell(cell))
	elif is_area:
		if Edges.is_cell(from):
			var tiles := _tiles(from, end)
			for cell in Plot.cells(tiles):
				for side in Plot.SIDES:
					if not tiles.has_point(cell + side) and goes_at(what, Edges.of_cell(cell) + side):
						out.append(Edges.of_cell(cell) + side)
	elif goes_at(what, from):
		var axis := 1 if from.x & 1 == 0 else 0
		for along in range(mini(from[axis], end[axis] | 1), maxi(from[axis], end[axis] | 1) + 1, 2):
			var at := from
			at[axis] = along
			if goes_at(what, at):
				out.append(at)
	return out


# Never past the ends of the land.
static func _tiles(from: Vector2i, to: Vector2i) -> Rect2i:
	var last := Plot.SIZE - Vector2i.ONE
	var a := Edges.cell_of(from).clamp(Vector2i.ZERO, last)
	var b := Edges.cell_of(to).clamp(Vector2i.ZERO, last)
	return Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE)
