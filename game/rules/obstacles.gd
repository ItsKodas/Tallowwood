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
# Cars parked in car spaces, kept apart from the rest since they come and go all day: {space: Box}, and how many of them keep
# people out of each tile and edge. near is {cell: [space]} for the tiles with some of them within a person's reach of each
# car, so walkers only look at the cars they could bump into.
var car_boxes := {}
var car_covered := {}
var car_shut := {}
var car_near := {}
# {space: [covered, shut, near]} for each car, so it's taken away just as it was put.
var _car_keeps := {}
# Counts every car parking or leaving.
var _cars_changed := 0


# Everywhere a search for a way went without finding it, so it got everywhere it could: {cell: true} for each. With what
# was in the way then, so they're forgotten if anything's added or taken away after.
var _explored: Array[Dictionary] = []
var _explored_with := []


# What each box keeps people out of, kept because it's slow to work out and they hardly ever move.
const MOST_KNOWN := 2000
static var _known := {}


func add_box(id: int, box: Box) -> void:
	boxes[id] = box
	var keeps := _known_of(box)
	covered.merge(keeps[0])
	shut.merge(keeps[1])


# A car's parked in this space.
func park(space: int, box: Box) -> void:
	unpark(space)
	var keeps := _known_of(box)
	car_boxes[space] = box
	_car_keeps[space] = keeps
	_count(car_covered, keeps[0], 1)
	_count(car_shut, keeps[1], 1)
	for cell in keeps[2]:
		if car_near.has(cell):
			car_near[cell].append(space)
		else:
			car_near[cell] = [space]
	_cars_changed += 1


# The car in this space has gone, if there was one.
func unpark(space: int) -> void:
	if not car_boxes.has(space):
		return
	var keeps: Array = _car_keeps[space]
	_count(car_covered, keeps[0], -1)
	_count(car_shut, keeps[1], -1)
	for cell in keeps[2]:
		var near: Array = car_near[cell]
		near.erase(space)
		if near.is_empty():
			car_near.erase(cell)
	car_boxes.erase(space)
	_car_keeps.erase(space)
	_cars_changed += 1


# The same, with these cars parked in it as well: {space: Box}. What it's a copy of stays as it was.
func with_cars(cars: Dictionary) -> Obstacles:
	var out := Obstacles.new()
	for field in ["cells", "edges", "doors", "boxes", "covered", "shut", "paths", "grown"]:
		out.set(field, get(field))
	for space: int in cars:
		out.park(space, cars[space])
	return out


static func _count(counts: Dictionary, keys: Dictionary, by: int) -> void:
	for key in keys:
		var many: int = counts.get(key, 0) + by
		if many > 0:
			counts[key] = many
		else:
			counts.erase(key)


static func _known_of(box: Box) -> Array:
	var key := [box.middle, box.half, box.angle]
	if not _known.has(key):
		if _known.size() >= MOST_KNOWN:
			_known.clear()
		_known[key] = _keeps_out_of(box)
	return _known[key]


# The tiles it keeps people out of, the edges they can't get across, and the tiles with some of them within a person's
# reach of it, whoever's standing there could bump into it.
static func _keeps_out_of(box: Box) -> Array:
	var covered := {}
	var shut := {}
	var near: Array[Vector2i] = []
	for cell in box.around(1):
		var middle := Vector2(cell) + Vector2.ONE * 0.5
		var far := box.far_from(middle)
		if far < Walking.ELBOW:
			covered[cell] = true
		# Some of the tile is in reach for sure when its middle's this near, and none of it when its middle's further than
		# half its corner to corner. In between, it's worked out.
		if far < Walking.ELBOW + 0.5 or far < Walking.ELBOW + Box.SLACK + 0.71 and box.overlaps(Box.of_rect(Rect2(cell, Vector2.ONE).grow(Walking.ELBOW + Box.SLACK))):
			near.append(cell)
		for side in [Vector2i.RIGHT, Vector2i.DOWN]:
			var way := Rect2(middle, Vector2(side)).grow(Walking.ELBOW * 0.8)
			if box.overlaps(Box.of_rect(way)):
				shut[Edges.between(cell, cell + side)] = true
	return [covered, shut, near]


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


# {cell: number}: which part of the land each tile is in. Anyone can walk between two with the same number, and nobody between
# two that differ. Cars come and go all day, so they're left out. It's one look over the whole land: see Farmhands._parts.
func parts() -> Dictionary:
	var out := {}
	var part := 0
	var land := Rect2i(0, -Plot.VERGE, Plot.SIZE.x, Plot.SIZE.y + Plot.VERGE)
	for start: Vector2i in Plot.cells(land):
		if out.has(start) or cells.has(start) or grown.has(start):
			continue
		part += 1
		out[start] = part
		var next: Array[Vector2i] = [start]
		while not next.is_empty():
			var cell: Vector2i = next.pop_back()
			for side: Vector2i in Plot.SIDES:
				var beside := cell + side
				if out.has(beside) or cells.has(beside) or grown.has(beside) or not land.has_point(beside):
					continue
				var edge := Edges.between(cell, beside)
				if not edges.has(edge) and not shut.has(edge):
					out[beside] = part
					next.append(beside)
	return out


func _sizes() -> Array:
	return [cells.size(), edges.size(), grown.size(), covered.size(), shut.size(), _cars_changed]


# Whether the whole tile's in the way.
func is_solid(cell: Vector2i) -> bool:
	return cells.has(cell)


# Whether a tile's part of the place, for a way through it, or for someone walking about by themselves.
func can_walk_on(cell: Vector2i) -> bool:
	return Plot.can_walk_on(cell)


func can_wander_to(cell: Vector2i) -> bool:
	return Plot.can_wander_to(cell)


func is_taken(cell: Vector2i) -> bool:
	return is_solid(cell) or covered.has(cell) or grown.has(cell) or car_covered.has(cell)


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
	if is_solid(to) or grown.has(to):
		return false
	var edge := Edges.between(from, to)
	return not edges.has(edge) and not shut.has(edge) and not car_shut.has(edge)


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
