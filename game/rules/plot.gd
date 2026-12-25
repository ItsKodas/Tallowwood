class_name Plot
extends RefCounted

# The shape of the land, in cells. x runs along the highway. y runs away from it, so the highway is below 0.

const SIZE := Vector2i(88, 68)
# The land was this size before 0.4.2. An old save's land grows to SIZE: see OldLand.
const FIRST_SIZE := Vector2i(44, 34)
# The highway, from its far edge to its near one. Each lane is as wide as a lane of a two-way driveway (LaneMap.TWO_WAY): this far
# from the middle line to the line at its edge, and the tar runs a little past each edge line. It was widened away from the land,
# so this side, the roadside strip and where drivers pull over are where they always were.
const ROAD_FROM := -9.6
const ROAD_TO := -2.9
const ROAD_MIDDLE := -6.25
const ROAD_LINES := 3.0
# Drivers keep left for a turn off the road: over on the land side of the near lane, where its middle was before the road
# was widened, so turns on and off it are as they were.
const TURNS_FROM := -3.95
# Down the middle of each lane. Traffic keeps left, so this side's goes towards x 0.
const NEAR_LANE := -4.75
const FAR_LANE := -7.75
# Where drivers pull over, and how far out people can walk.
const LAYBY := -1.75
const VERGE := 2
# How far out anyone who's playing can go, across the road to the other side. Customers stay on this one.
const WANDERS := 11
# Past this they're on the road itself.
const ROAD_EDGE := -2.85
# How far back from the front of something still counts as being in front of it.
const ROUND_THE_END := 0.3
# A sign has to be this close to the road.
const BY_ROAD := 3
const CLEARING := 3.2
const START := Vector2(44.5, 4.5)
const START_SPOTS: Array[Vector2] = [
	Vector2(44.5, 4.5), Vector2(43.0, 4.5), Vector2(46.0, 4.5), Vector2(44.5, 3.2), Vector2(44.5, 6.0),
	Vector2(43.0, 3.2), Vector2(46.0, 3.2), Vector2(43.0, 6.0), Vector2(46.0, 6.0), Vector2(44.5, 2.2),
]
# The bush gets thicker this far back from the road, and stays that thick beyond.
const THICKENS_OVER := 34.0
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


static func is_land(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, SIZE).has_point(cell)


static func can_walk_on(cell: Vector2i) -> bool:
	return Rect2i(0, -VERGE, SIZE.x, SIZE.y + VERGE).has_point(cell)


static func can_wander_to(cell: Vector2i) -> bool:
	return Rect2i(0, -WANDERS, SIZE.x, SIZE.y + WANDERS).has_point(cell)


# Turns go clockwise in quarters. The cell is always the corner nearest 0, 0.
static func size_of(what: String, turn: int) -> Vector2i:
	var size: Vector2i = Things.BUILDS[what].size
	return Vector2i(size.y, size.x) if turn % 2 == 1 else size


# Something lined up with the tiles has cell and turn. Anything that isn't has at and angle too, for its middle and how many
# degrees it's turned, and then cell and turn are only the nearest.
static func anywhere(what: String, at: Vector2, angle: int) -> Dictionary:
	return {"what": what, "cell": Vector2i(at.floor()), "turn": roundi(angle / 90.0) % 4, "at": at, "angle": angle}


# The tiles it takes up, or only the middle one if it isn't lined up with them.
static func area(build: Dictionary) -> Rect2i:
	return Rect2i(build.cell, Vector2i.ONE if build.has("at") else size_of(build.what, build.turn))


static func middle_of(build: Dictionary) -> Vector2:
	return build.at if build.has("at") else middle(area(build))


static func angle_of(build: Dictionary) -> float:
	return deg_to_rad(build.angle) if build.has("at") else build.turn * PI / 2.0


static func box_of(build: Dictionary) -> Box:
	return Box.of(build.at, Things.BUILDS[build.what].foot, angle_of(build)) if build.has("at") else Box.of_rect(Rect2(area(build)))


# Every tile that any of it is on.
static func cells_of(build: Dictionary) -> Array[Vector2i]:
	return box_of(build).cells() if build.has("at") else cells(area(build))


# Whether two things are in the same place.
static func is_clash(one: Dictionary, other: Dictionary) -> bool:
	if Things.can_share(one.what, other.what):
		return false
	if Hung.is_hung(one.what) or Hung.is_hung(other.what):
		return Hung.is_clash(one, other)
	if one.has("at") or other.has("at"):
		return box_of(one).overlaps(box_of(other))
	return area(one).intersects(area(other))


# Where someone sits: {at, facing}. With no back to it, they can face either way.
static func seat(build: Dictionary, place: int, is_turned: bool) -> Dictionary:
	var angle := angle_of(build)
	var kind: Dictionary = Things.BUILDS[build.what]
	var along: float = kind.seats[place]
	var across: float = kind.across[place] if kind.has("across") else 0.0
	if kind.has("turned"):
		is_turned = kind.turned[place]
	return {"at": middle_of(build) + Vector2(along, across).rotated(angle), "facing": wrapf(angle - PI / 2.0 + (PI if is_turned else 0.0), -PI, PI)}


# Where someone stands to sit there and gets up again: in front of most seats, but behind one at a table.
static func off_seat(build: Dictionary, seat: Dictionary, far: float) -> Vector2:
	return seat.at + Vector2.from_angle(seat.facing) * far * (-1.0 if Things.BUILDS[build.what].has("across") else 1.0)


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


# How far between two things, or 0 if they touch.
static func apart(one: Rect2i, other: Rect2i) -> float:
	return Vector2(Vector2i.ZERO.max(other.position - one.end).max(one.position - other.end)).length()


# Fresh land, the same every time for the same number. {cell: what}. The patches of forest, meadow and stone are where they'd
# be moved_by along, so land that's grown joins up with what was already there.
static func grow(number: int, moved_by := Vector2i.ZERO) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	# Land grown round an old save rolls its own luck, so the new strips aren't copies of rows of the old land.
	luck.seed = number if moved_by == Vector2i.ZERO else hash([number, moved_by])
	var forest := _noise(number, 0.085)
	var meadow := _noise(number + 1, 0.11)
	var stony := _noise(number + 2, 0.1)
	var out := {}
	for cell in cells(Rect2i(Vector2i.ZERO, SIZE)):
		var at := Vector2(cell - moved_by)
		var what := _what_grows(cell, forest.get_noise_2dv(at), meadow.get_noise_2dv(at), stony.get_noise_2dv(at), luck)
		if what != "" and (Vector2(cell) + Vector2.ONE * 0.5).distance_to(START) > CLEARING:
			out[cell] = what
	return out


# Thicker towards the back, with stony patches and open grass between.
static func _what_grows(cell: Vector2i, forest: float, meadow: float, stony: float, luck: RandomNumberGenerator) -> String:
	var roll := luck.randf()
	var pick := luck.randf()
	var small := luck.randf()
	var back := minf(cell.y / THICKENS_OVER, 1.0)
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


# What decides where a build stands and whether it's in the way, but not what's in it. Two builds with the same of
# these block and cover the same ground. Nothing is [].
static func place_of(build: Variant) -> Array:
	if build == null:
		return []
	return [build.get("what"), build.get("cell"), build.get("turn"), build.get("at"), build.get("angle"), build.get("on"),
		build.get("ledge"), build.get("left")]


# The same, but [] for a road, which is in nobody's way: laying one leaves blocked() as it was.
static func keeps_out(build: Variant) -> Array:
	return [] if build != null and Parking.is_road(build.get("what", "")) else place_of(build)


# Everything nobody can walk through. state is Homestead's.
static func blocked(state: Dictionary) -> Obstacles:
	var out := Obstacles.new()
	for cell in state.wild:
		if Things.WILD[state.wild[cell]].is_solid:
			out.grown[cell] = state.wild[cell]
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		# Up on a table or a window ledge, it's out of everyone's way.
		if Tops.rides(build):
			continue
		if build.has("at"):
			out.add_box(id, box_of(build))
		# Smaller than its tiles, like a lamp post, so only that much is in the way.
		elif Things.is_solid_build(build.what) and Things.BUILDS[build.what].has("foot"):
			out.add_box(id, Box.of(middle_of(build), Things.BUILDS[build.what].foot, angle_of(build)))
		elif Things.is_solid_build(build.what):
			for cell in cells(area(build)):
				out.cells[cell] = true
		elif Things.BUILDS[build.what].in == "Ground" and build.left <= 0:
			for cell in cells(area(build)):
				out.paths[cell] = true
	for edge in state.walls:
		if Things.PIECES[state.walls[edge].what].stops:
			out.edges[edge] = true
		else:
			out.doors[edge] = true
	return out


# What a step costs onto a path, and anywhere else, straight and across a corner. Someone will go half as far again to keep to
# a path.
const ON_PATH := Vector2i(10, 14)
const OFF_PATH := Vector2i(15, 21)
const CORNERS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]


# The best way between two cells, without the first: the shortest, straight or across corners, unless there's a path that's
# not much further. goals are the cells that will do. null if there's no way.
static func way(from: Vector2i, goals: Dictionary, in_the_way: Obstacles) -> Variant:
	var search := Search.new(from, goals, in_the_way)
	search.look()
	return search.found


# Looking for the way, all at once or a bit each frame, as looking all over the land takes a while.
class Search:
	# The way once it's over, or null if there's none.
	var found: Variant = null
	var is_over := false
	var _from: Vector2i
	var _goals: Dictionary
	var _in_the_way: Obstacles
	var _came := {}
	var _costs := {}
	var _by_cost: Array[Array] = []
	var _cost := 0


	func _init(from: Vector2i, goals: Dictionary, in_the_way: Obstacles) -> void:
		_from = from
		_goals = goals
		_in_the_way = in_the_way
		_came = {from: from}
		_costs = {from: 0}
		_by_cost = [[from]]
		if goals.has(from):
			found = []
			is_over = true
		elif goals.is_empty():
			is_over = true
		else:
			# Somewhere already looked all round without finding these, so there's no way to them.
			var known: Variant = in_the_way.explored_from(from)
			is_over = known != null and not goals.keys().any(func(goal): return known.has(goal))


	# Goes on looking till it's over, or till this time (Time.get_ticks_usec). Gives whether it's over.
	func look(until := 1 << 62) -> bool:
		if is_over:
			return true
		var goals := _goals
		var in_the_way := _in_the_way
		var came := _came
		var costs := _costs
		var by_cost := _by_cost
		var cost := _cost
		var ways := SIDES + CORNERS
		# Cheapest first. A step's never free, so no list grows while it's read.
		while cost < by_cost.size():
			for cell: Vector2i in by_cost[cost]:
				if costs[cell] != cost:
					continue
				if goals.has(cell):
					found = Plot._back_along(came, cell, _from)
					is_over = true
					return true
				for side in ways:
					var beside: Vector2i = cell + side
					var each: Vector2i = ON_PATH if in_the_way.paths.has(beside) else OFF_PATH
					var to := cost + (each.x if side.x == 0 or side.y == 0 else each.y)
					# Most have been got to already, which is quicker to tell than whether it's open.
					if costs.has(beside) and costs[beside] <= to:
						continue
					if not Plot.can_walk_on(beside) or not in_the_way.is_open_any(cell, beside):
						continue
					costs[beside] = to
					came[beside] = cell
					while by_cost.size() <= to:
						by_cost.append([])
					by_cost[to].append(beside)
			cost += 1
			if Time.get_ticks_usec() >= until:
				_cost = cost
				return false
		in_the_way.explored(came)
		is_over = true
		return true


# A short way round, like way but never through avoid, and giving up after looking at most cells, so it's cheap to ask while
# someone's in the way.
static func way_near(from: Vector2i, goals: Dictionary, in_the_way: Obstacles, avoid: Vector2i, most := 40) -> Variant:
	if goals.has(from):
		return []
	var came := {from: from}
	var next: Array[Vector2i] = [from]
	var looked := 0
	while not next.is_empty() and looked < most:
		var cell: Vector2i = next.pop_front()
		looked += 1
		if goals.has(cell):
			return _back_along(came, cell, from)
		for side in SIDES + CORNERS:
			var beside: Vector2i = cell + side
			if beside == avoid or came.has(beside) or not can_walk_on(beside) or not in_the_way.is_open_any(cell, beside):
				continue
			came[beside] = cell
			next.append(beside)
	return null


static func _back_along(came: Dictionary, to: Vector2i, from: Vector2i) -> Array:
	var out := [to]
	while came[out[0]] != from:
		out.push_front(came[out[0]])
	return out


# Which way a side of something faces, once it's turned.
static func side_way(side: String, turn: int) -> Vector2i:
	return [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][(Things.SIDES.find(side) + turn) % 4]


# The part of a build that's closest to a cell.
static func next_to(build: Dictionary, cell: Vector2i) -> Vector2i:
	var rect := area(build)
	return cell.clamp(rect.position, rect.end - Vector2i.ONE)


# {cell: who} for the cells where people stand to use a build, whether or not there's anything in the way. is_back is for
# storage in the back store, which only we use.
static func access(build: Dictionary, is_back := false) -> Dictionary:
	var out := {}
	var rect := area(build)
	var sides := Things.sides_of(build, is_back)
	for side in sides:
		for cell in cells(Rect2i(rect.position + side_way(side, build.turn) * rect.size, rect.size)):
			if not rect.has_point(cell) and (cell - next_to(build, cell)).length_squared() == 1:
				out[cell] = sides[side]
	return out


# Where a customer can stand to use a build. Not the other side of a wall.
static func beside(build: Dictionary, in_the_way: Obstacles) -> Dictionary:
	var out := {}
	var around := access(build)
	for cell in around:
		if around[cell] == Things.ANYONE and can_walk_on(cell) and not in_the_way.is_taken(cell) and not in_the_way.edges.has(Edges.between(cell, next_to(build, cell))):
			out[cell] = true
	return out


# Whether someone here is on a side of a build that it's used from. They can be off to the end of it, but not behind it. slack is
# how far off they might really be.
static func is_at_side(spot: Vector2, build: Dictionary, slack := 0.0) -> bool:
	var sides := Things.sides_of(build)
	if sides.is_empty() or sides.size() == Things.SIDES.size():
		return true
	var rect := area(build)
	return sides.keys().any(func(side):
		var out := Vector2(side_way(side, build.turn))
		return (spot - middle(rect)).dot(out) >= Vector2(rect.size).dot(out.abs()) / 2.0 - ROUND_THE_END - slack)
