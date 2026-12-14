class_name Plot
extends RefCounted

# The shape of the land, in cells. x runs along the highway. y runs away from it, so the highway is below 0.

const SIZE := Vector2i(44, 34)
const ROAD_FROM := -7.0
# Traffic keeps left, so this side's goes towards x 0.
const NEAR_LANE := -3.95
const FAR_LANE := -5.95
# Where drivers pull over, and how far out people can walk.
const LAYBY := -1.75
const VERGE := 2
# A sign has to be this close to the road.
const BY_ROAD := 3
const CLEARING := 3.2
const START := Vector2(22.5, 4.5)
const START_SPOTS: Array[Vector2] = [
	Vector2(22.5, 4.5), Vector2(21.0, 4.5), Vector2(24.0, 4.5), Vector2(22.5, 3.2), Vector2(22.5, 6.0),
	Vector2(21.0, 3.2), Vector2(24.0, 3.2), Vector2(21.0, 6.0), Vector2(24.0, 6.0), Vector2(22.5, 2.2),
]
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


static func is_land(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, SIZE).has_point(cell)


static func can_walk_on(cell: Vector2i) -> bool:
	return Rect2i(0, -VERGE, SIZE.x, SIZE.y + VERGE).has_point(cell)


# Turns go clockwise in quarters. The cell is always the corner nearest 0, 0.
static func size_of(what: String, turn: int) -> Vector2i:
	var size: Vector2i = Things.BUILDS[what].size
	return Vector2i(size.y, size.x) if turn % 2 == 1 else size


static func area(build: Dictionary) -> Rect2i:
	return Rect2i(build.cell, size_of(build.what, build.turn))


static func cells(rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			out.append(Vector2i(x, y))
	return out


static func middle(rect: Rect2i) -> Vector2:
	return Vector2(rect.position) + Vector2(rect.size) / 2.0


# From a spot to the nearest part of a rectangle of cells.
static func far_from(spot: Vector2, rect: Rect2i) -> float:
	return spot.distance_to(spot.clamp(Vector2(rect.position), Vector2(rect.end)))


# Fresh land, the same every time for the same number. {cell: what}.
static func grow(number: int) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var forest := _noise(number, 0.085)
	var meadow := _noise(number + 1, 0.11)
	var stony := _noise(number + 2, 0.1)
	var out := {}
	for cell in cells(Rect2i(Vector2i.ZERO, SIZE)):
		var what := _what_grows(cell, forest.get_noise_2dv(cell), meadow.get_noise_2dv(cell), stony.get_noise_2dv(cell), luck)
		if what != "" and (Vector2(cell) + Vector2.ONE * 0.5).distance_to(START) > CLEARING:
			out[cell] = what
	return out


# Thicker towards the back, with stony patches and open grass between.
static func _what_grows(cell: Vector2i, forest: float, meadow: float, stony: float, luck: RandomNumberGenerator) -> String:
	var roll := luck.randf()
	var pick := luck.randf()
	var small := luck.randf()
	var back := float(cell.y) / SIZE.y
	if stony > 0.3 and roll < 0.4:
		return "boulder" if pick < 0.4 else "rock"
	if roll < 0.12 + back * 0.18 + forest * 0.3:
		return "gum" if pick < 0.6 else "wattle" if pick < 0.84 else "sapling" if pick < 0.92 else "log"
	if small < 0.08:
		return "bush"
	if small < 0.115:
		return "rock"
	if small < 0.125:
		return "boulder"
	if meadow > 0.18 and small < 0.4:
		return "flowers"
	if small < 0.62 + meadow * 0.5:
		return "grass" if pick < 0.75 else "weeds"
	return ""


static func _noise(number: int, frequency: float) -> FastNoiseLite:
	var out := FastNoiseLite.new()
	out.seed = number
	out.frequency = frequency
	out.noise_type = FastNoiseLite.TYPE_SIMPLEX
	return out


# Everything nobody can walk through. state is Homestead's.
static func blocked(state: Dictionary) -> Obstacles:
	var out := Obstacles.new()
	for cell in state.wild:
		if Things.WILD[state.wild[cell]].is_solid:
			out.cells[cell] = true
	for build in state.builds.values():
		if Things.is_solid_build(build.what):
			for cell in cells(area(build)):
				out.cells[cell] = true
	for edge in state.walls:
		if Things.PIECES[state.walls[edge].what].stops:
			out.edges[edge] = true
		else:
			out.doors[edge] = true
	return out


# The shortest way between two cells, without the first. goals are the cells that will do. null if there's no way.
static func way(from: Vector2i, goals: Dictionary, in_the_way: Obstacles) -> Variant:
	if goals.has(from):
		return []
	var came := {from: from}
	var next: Array[Vector2i] = [from]
	while not next.is_empty():
		var after: Array[Vector2i] = []
		for cell in next:
			for side in SIDES:
				var beside: Vector2i = cell + side
				if came.has(beside) or not in_the_way.is_open(cell, beside) or not can_walk_on(beside):
					continue
				came[beside] = cell
				if goals.has(beside):
					return _back_along(came, beside, from)
				after.append(beside)
		next = after
	return null


static func _back_along(came: Dictionary, to: Vector2i, from: Vector2i) -> Array:
	var out := [to]
	while came[out[0]] != from:
		out.push_front(came[out[0]])
	return out


# The free cells around a build, where someone can stand to use it. Not the other side of a wall.
static func beside(build: Dictionary, in_the_way: Obstacles) -> Dictionary:
	var out := {}
	var rect := area(build)
	for cell in cells(rect.grow(1)):
		var is_corner := (cell.x < rect.position.x or cell.x >= rect.end.x) and (cell.y < rect.position.y or cell.y >= rect.end.y)
		if not rect.has_point(cell) and not is_corner and can_walk_on(cell) and not in_the_way.cells.has(cell) and not in_the_way.edges.has(Edges.between(cell, cell.clamp(rect.position, rect.end - Vector2i.ONE))):
			out[cell] = true
	return out
