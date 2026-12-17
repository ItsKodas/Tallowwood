class_name Obstacles
extends RefCounted

# What nobody can walk through: whole tiles, the walls between them, and things that aren't lined up with the tiles. Doors
# open, so they're only here for helping people through. What grows is in the way of a whole tile for travellers and
# staff, but people only bump into its body. See WildBody.

var cells := {}
var edges := {}
var doors := {}
# {id: Box}
var boxes := {}
# Where the boxes are, for whoever goes from the middle of one tile to the next: the tiles they can't stand in, and the edges
# they can't get across.
var covered := {}
var shut := {}
# The tiles with a path built on them, which people would rather walk along.
var paths := {}
# {cell: what} for the trees, rocks and the rest that grow on their own tiles and keep travellers and staff off them.
var grown := {}


# Everywhere a search for a way went without finding it, so it got everywhere it could: {cell: true} for each. With what
# was in the way then, so they're forgotten if anything's added or taken away after.
var _explored: Array[Dictionary] = []
var _explored_with := []


# What each box keeps people out of, kept because it's slow to work out and they hardly ever move.
const MOST_KNOWN := 2000
static var _known := {}


func add_box(id: int, box: Box) -> void:
	boxes[id] = box
	var key := [box.middle, box.half, box.angle]
	if not _known.has(key):
		if _known.size() >= MOST_KNOWN:
			_known.clear()
		_known[key] = _keeps_out_of(box)
	covered.merge(_known[key][0])
	shut.merge(_known[key][1])


static func _keeps_out_of(box: Box) -> Array:
	var covered := {}
	var shut := {}
	for cell in box.around(1):
		var middle := Vector2(cell) + Vector2.ONE * 0.5
		if box.far_from(middle) < Walking.ELBOW:
			covered[cell] = true
		for side in [Vector2i.RIGHT, Vector2i.DOWN]:
			var way := Rect2(middle, Vector2(side)).grow(Walking.ELBOW * 0.8)
			if box.overlaps(Box.of_rect(way)):
				shut[Edges.between(cell, cell + side)] = true
	return [covered, shut]


# All anyone can get to from here, if a search from somewhere they can get to went everywhere. Otherwise null.
func explored_from(cell: Vector2i) -> Variant:
	if _explored_with != _sizes():
		_explored.clear()
		return null
	for one in _explored:
		if one.has(cell):
			return one
	return null


# A search got to all of these and no further.
func explored(reached: Dictionary) -> void:
	if _explored_with != _sizes():
		_explored.clear()
		_explored_with = _sizes()
	_explored.append(reached)


func _sizes() -> Array:
	return [cells.size(), edges.size(), grown.size(), covered.size(), shut.size()]


func is_taken(cell: Vector2i) -> bool:
	return cells.has(cell) or covered.has(cell) or grown.has(cell)


# Whether someone can go from one tile to one beside it, across a corner too. Across a corner, both ways round it have to be
# open, so nobody squeezes between two things or clips the end of a wall.
func is_open_any(from: Vector2i, to: Vector2i) -> bool:
	if from.x == to.x or from.y == to.y:
		return is_open(from, to)
	var one := Vector2i(to.x, from.y)
	var other := Vector2i(from.x, to.y)
	return is_open(from, one) and is_open(one, to) and is_open(from, other) and is_open(other, to)


# Whether someone can go straight from one tile to the next.
func is_open(from: Vector2i, to: Vector2i) -> bool:
	if cells.has(to) or grown.has(to):
		return false
	var edge := Edges.between(from, to)
	return not edges.has(edge) and not shut.has(edge)


# [Box, round] for each thing that's grown near a spot that someone could bump into from there.
func bodies_near(spot: Vector2) -> Array:
	var out := []
	if grown.is_empty():
		return out
	var home := Vector2i(spot.floor())
	for x in range(home.x - 1, home.x + 2):
		for y in range(home.y - 1, home.y + 2):
			var cell := Vector2i(x, y)
			if grown.has(cell):
				var body := WildBody.of(cell, grown[cell])
				if not body.is_empty():
					out.append(body)
	return out


# How much of their speed someone has left, pushing through a bush or not.
func slowing(spot: Vector2) -> float:
	var out := 1.0
	if grown.is_empty():
		return out
	var home := Vector2i(spot.floor())
	for x in range(home.x - 1, home.x + 2):
		for y in range(home.y - 1, home.y + 2):
			var cell := Vector2i(x, y)
			var slows: float = Things.WILD.get(grown.get(cell, ""), {}).get("slows", 1.0)
			if slows < out:
				var placed := WildBody.placed(cell, grown[cell])
				if spot.distance_to(placed.foot) < WildBody.SLOW_REACH * placed.size:
					out = slows
	return out
