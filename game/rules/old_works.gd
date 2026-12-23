class_name OldWorks
extends RefCounted

# What whoever dug the old shafts left in them, so breaking into one shows somebody was here: worn rails with bits missing, a
# broken timber or two along the walls, and a lantern gone dark that's anyone's to take. A pocket nobody ever dug, so it has only
# loose stones. All of it's low or against a wall, and none of it's in the way.
#
# state.mine.old is {tile: Vector2i(what, way)}. The host works out what's in a shaft or a pocket as somebody breaks into it, and it's sent
# with the dig and saved, as once one's open the hill no longer says it was one. way is which of Plot.SIDES a line runs, or which wall something's against.

const RAILS := 0
# Its sleepers are there, and its rails are gone.
const SLEEPERS := 1
const TIMBER := 2
const LANTERN := 3
const STONES := 4
const KINDS := 5

# How often a tile of the line has lost its rails.
const LOST := 0.3
const TIMBERS := 2
# How many tiles long a straight is before there's a line down it.
const SHORTEST := 3
const LINES_APART := 3
# How often there's a loose sleeper on a tile that's off the line.
const LOOSE := 0.35
const STONES_IN := 0.6


# What's in the hollows that digging out a tile breaks into. The same hollow always has the same.
static func behind(hill: Dictionary, cell: Vector2i) -> Dictionary:
	var out := {}
	var luck := RandomNumberGenerator.new()
	for hollow in Hill.breaks_into(hill, cell):
		# From its own first tile, so it doesn't matter which side they came in by.
		var first: Vector2i = hollow.reduce(func(one: Vector2i, other: Vector2i) -> Vector2i: return other if other.y < one.y or other.y == one.y and other.x < one.x else one)
		var cells := Hill.hollow_at(hill, first)
		luck.seed = Hill.count_of(first) * 31 + cells.size()
		if cells.size() >= Hill.SHAFT_FROM:
			_fit_shaft(out, cells, luck)
		else:
			for one in cells:
				if luck.randf() < STONES_IN:
					out[one] = Vector2i(STONES, luck.randi() % 4)
	return out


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
	for i in range(by_walls.size() - 1, 0, -1):
		var other := luck.randi_range(0, i)
		var was: Array = by_walls[i]
		by_walls[i] = by_walls[other]
		by_walls[other] = was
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
	for key: Variant in saved:
		var cell: Variant = Hill.old_cell(key)
		var one: Variant = saved[key]
		if cell != null and Hill.has(cell) and Hill.kind_at(hill, cell) == Hill.FLOOR \
				and one is Vector2i and one.x >= 0 and one.x < KINDS and one.y >= 0 and one.y < Plot.SIDES.size():
			out[cell] = one
	return out
