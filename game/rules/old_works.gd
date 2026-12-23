class_name OldWorks
extends RefCounted

# What there is to see in the hollows people break into. In an old shaft it's what whoever dug it left, so it shows somebody was here: worn
# rails with bits missing, a broken timber or two along the walls, and a lantern gone dark that's anyone's to take. A pocket has loose
# stones, or tree roots come down through its roof, or water getting in. A cavern was there before anybody, so there's nothing of theirs in it: only what water's left over a long time.
# All of it's low or against a wall, and none of it's in the way.
#
# state.mine.old is {tile: Vector2i(what, way)}. The host works out what's in a hollow as somebody breaks into it, and it's sent
# with the dig and saved, as once one's open the hill no longer says it was one. way is which of Plot.SIDES a line runs, or which wall something's against.

const RAILS := 0
# Its sleepers are there, and its rails are gone.
const SLEEPERS := 1
const TIMBER := 2
const LANTERN := 3
const STONES := 4
# Water that gets in down a wall and drips into a puddle, and roots down one.
const SEEP := 5
const ROOTS := 6
# Pale stone that water's laid down: over the floor, and in stubby points by the walls.
const FLOWS := 7
const POINTS := 8
const KINDS := 9

# How often a tile of the line has lost its rails.
const LOST := 0.3
const TIMBERS := 2
# How many tiles long a straight is before there's a line down it.
const SHORTEST := 3
const LINES_APART := 3
# How often there's a loose sleeper on a tile that's off the line.
const LOOSE := 0.35
const STONES_IN := 0.6
# How often a pocket has a seep or roots in it instead.
const SEEPS_IN := 0.2
const ROOTS_IN := 0.2
# In a cavern: how many tiles there are for each patch of pale stone, how far one goes, all of it as near its middle as the first of these and less
# and less of it out to the second, in tiles, how likely what's by a wall is to have points on it, and any tile to have loose stones. And how
# many tiles there are for each seep, and how likely one is to have roots in it.
const FLOW_EACH := 32
const FLOW_GOES := Vector2(1.0, 2.7)
const POINTS_BY := 0.3
const STONES_OVER := 0.07
const SEEP_EACH := 45
const CAVERN_ROOTS := 0.35


# What's in the hollows that digging out some tiles breaks into. The same hollow always has the same.
static func behind(hill: Dictionary, dug: Array[Vector2i]) -> Dictionary:
	var out := {}
	var luck := RandomNumberGenerator.new()
	for hollow in Hill.breaks_into(hill, dug):
		# From its own first tile, so it doesn't matter which side they came in by.
		var first: Vector2i = hollow.reduce(func(one: Vector2i, other: Vector2i) -> Vector2i: return other if other.y < one.y or other.y == one.y and other.x < one.x else one)
		var cells := Hill.hollow_at(hill, first)
		luck.seed = Hill.count_of(first) * 31 + cells.size()
		if Hill.kind_at(hill, first) == Hill.CAVERN:
			_fit_cavern(out, hill, cells, luck)
		elif cells.size() >= Hill.SHAFT_FROM:
			_fit_shaft(out, cells, luck)
		else:
			var lot := luck.randf()
			var by_wall := _by_walls(hill, cells, luck)
			if lot < SEEPS_IN + ROOTS_IN and not by_wall.is_empty():
				out[by_wall[0][0]] = Vector2i(SEEP if lot < SEEPS_IN else ROOTS, by_wall[0][1])
			for one in cells:
				if not out.has(one) and luck.randf() < STONES_IN:
					out[one] = Vector2i(STONES, luck.randi() % 4)
	return out


# [tile, which way the wall is] for each tile of a hollow with only rock on one side of it, in any order.
static func _by_walls(hill: Dictionary, cells: Array[Vector2i], luck: RandomNumberGenerator) -> Array:
	var out := []
	for cell in cells:
		var ways := range(Plot.SIDES.size()).filter(func(way: int) -> bool: return Hill.kind_at(hill, cell + Plot.SIDES[way]) in Hill.SWINGS)
		if not ways.is_empty():
			out.append([cell, ways[luck.randi() % ways.size()]])
	_shuffle(out, luck)
	return out


static func _fit_cavern(out: Dictionary, hill: Dictionary, cells: Array[Vector2i], luck: RandomNumberGenerator) -> void:
	var by_walls := _by_walls(hill, cells, luck)
	var seeps := cells.size() / SEEP_EACH + (1 if luck.randf() < float(cells.size() % SEEP_EACH) / SEEP_EACH else 0)
	var roots := 2 if luck.randf() < CAVERN_ROOTS else 0
	for i in by_walls.size():
		var what := SEEP if i < seeps else ROOTS if i < seeps + roots else POINTS if luck.randf() < POINTS_BY else -1
		if what >= 0:
			out[by_walls[i][0]] = Vector2i(what, by_walls[i][1])
	var middles := range(cells.size() / FLOW_EACH + 1).map(func(_i: int) -> Vector2i: return cells[luck.randi() % cells.size()])
	for cell in cells:
		var far: float = middles.map(func(middle: Vector2i) -> float: return Vector2(cell - middle).length()).min()
		var lot := luck.randf()
		var is_stones := luck.randf() < STONES_OVER
		if not out.has(cell) and (is_stones or lot > smoothstep(FLOW_GOES.x, FLOW_GOES.y, far)):
			out[cell] = Vector2i(STONES if is_stones else FLOWS, luck.randi() % 4)


static func _shuffle(list: Array, luck: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var other := luck.randi_range(0, i)
		var was: Variant = list[i]
		list[i] = list[other]
		list[other] = was


# A line runs down each straight, but never two near each other side by side, and a few loose sleepers lie off it. The rest goes against walls, clear of the lines where there's room for it.
static func _fit_shaft(out: Dictionary, cells: Array[Vector2i], luck: RandomNumberGenerator) -> void:
	# {cell: which way its line runs}
	var line := {}
	var left := cells.duplicate()
	while true:
		var run := _longest(left)
		if run.size() < SHORTEST:
			break
		for cell in run:
			line[cell] = Plot.SIDES.find(run[1] - run[0])
		var way: Vector2i = run[1] - run[0]
		var across := Vector2i(way.y, way.x)
		left = left.filter(func(cell: Vector2i) -> bool: return not range(-LINES_APART, LINES_APART + 1).any(func(by: int) -> bool: return cell + across * by in run))
	var by_walls := []
	for cell in cells:
		for way in Plot.SIDES.size():
			if not cell + Plot.SIDES[way] in cells:
				by_walls.append([cell, way])
				break
	_shuffle(by_walls, luck)
	by_walls.sort_custom(func(a: Array, b: Array) -> bool: return not a[0] in line and b[0] in line)
	for cell in cells:
		if not line.has(cell) and luck.randf() < LOOSE:
			out[cell] = Vector2i(SLEEPERS, luck.randi() % 4)
	for cell: Vector2i in line:
		out[cell] = Vector2i(SLEEPERS if luck.randf() < LOST else RAILS, line[cell])
	for i in mini(TIMBERS + 1, by_walls.size()):
		out[by_walls[i][0]] = Vector2i(LANTERN if i == 0 else TIMBER, by_walls[i][1])


static func _longest(cells: Array[Vector2i]) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for cell in cells:
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var run: Array[Vector2i] = []
			var next := cell
			while next in cells:
				run.append(next)
				next += way
			if run.size() > best.size():
				best = run
	return best


# On opening a save, only what makes sense, in what's been dug.
static func good(saved: Variant, hill: Dictionary) -> Dictionary:
	var out := {}
	if not saved is Dictionary:
		return out
	for cell: Variant in saved:
		var one: Variant = saved[cell]
		if cell is Vector2i and Hill.has(cell) and Hill.kind_at(hill, cell) == Hill.FLOOR \
				and one is Vector2i and one.x >= 0 and one.x < KINDS and one.y >= 0 and one.y < Plot.SIDES.size():
			out[cell] = one
	return out
