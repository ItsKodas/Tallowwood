class_name Lanterns
extends RefCounted

# Mine lanterns, which people hang through the tunnels they've dug. One stays lit for good, for everyone, and whoever takes it down has it.
#
# state.mine.lanterns is {tile: way}. The tile is the floor it lights from, by its place in the hill (Hill.at), and way is which side of
# that it hangs on: 1 to 4 for Plot.SIDES, or 0 for one standing on the floor. So each tile of floor has one at most. An old one that's
# gone dark, in a shaft nobody's been in for years, has DARK added to its way. Taken down, it's as good as any.

const ITEM := "mine_lantern"
const STANDS := 0
const DARK := 8
# Lit already in a new hill, floor tile and wall, so there's some light on a first visit and a few to take further in: just inside, at the
# corner where the way splits, by the second chamber, and one in each. Each is on rock nobody would dig first: too hard to, with
# only hard rock behind it, or out of the way in a corner.
const FIRST: Array = [
	[Vector2i(42, 46), Vector2i.LEFT], [Vector2i(50, 42), Vector2i.RIGHT], [Vector2i(55, 43), Vector2i.UP],
	[Vector2i(45, 36), Vector2i.LEFT], [Vector2i(63, 46), Vector2i.DOWN],
]
# So they stay quick to draw: at least this far apart, in tiles, and no more than this many.
const APART := 3.0
const MOST := 150
# There can be this many more, as the one in each old shaft's found however many are up.
const FOUND := 4
# How far its light gets, stopped by rock.
const REACH := 4.5

const TOO_CLOSE := "There's a lantern too close to there."
const ENOUGH := "The mine's got all %d lanterns it can hold."
const NOT_HERE := "Lanterns only go in the tunnels."
const NEEDS_ONE := "You haven't got a lantern."
const SLAB_THERE := "Not there. That's where slabs come up."
const TAKE_DOWN_FIRST := "Take the lantern down first."


static func all(state: Dictionary) -> Dictionary:
	return state.get("mine", {}).get("lanterns", {})


# The ones a new hill starts with.
static func first() -> Dictionary:
	var out := {}
	for one: Array in FIRST:
		out[Hill.at(one[0])] = Plot.SIDES.find(one[1]) + 1
	return out


static func is_lit(way: int) -> bool:
	return way < DARK


# The rock tile one hangs on, or its own tile if it stands.
static func hangs_on(i: int, way: int) -> Vector2i:
	return Hill.cell_of(i) + (Vector2i.ZERO if way % DARK == STANDS else Plot.SIDES[way % DARK - 1])


# Whether there's one hanging on a rock tile, from any side.
static func is_on(state: Dictionary, rock: Vector2i) -> bool:
	var lanterns := all(state)
	for i in Plot.SIDES.size():
		var floor_cell := rock - Plot.SIDES[i]
		if Hill.has(floor_cell) and lanterns.get(Hill.at(floor_cell), STANDS) % DARK == i + 1:
			return true
	return false


# Why one can't go there, or "".
static func why_not(state: Dictionary, cell: Vector2i, way: int) -> String:
	if not Hill.has(cell) or not Mine.is_floor(cell):
		return NOT_HERE
	if way != STANDS:
		var on := cell + Plot.SIDES[way - 1]
		if Mine.is_floor(on):
			return NOT_HERE
		if Mine.kind(on) == Hill.SLAB:
			return SLAB_THERE
	var lanterns := all(state)
	if lanterns.size() >= MOST:
		return ENOUGH % MOST
	for i: int in lanterns:
		if Vector2(Hill.cell_of(i) - cell).length() < APART:
			return TOO_CLOSE
	return ""


# Where one is on the ground, in the mine's own cells: against its wall, or in the middle of its tile.
static func spot_of(i: int, way: int) -> Vector2:
	var middle := Vector2(Hill.cell_of(i)) + Vector2.ONE * 0.5
	return middle if way % DARK == STANDS else middle + Vector2(Plot.SIDES[way % DARK - 1]) * 0.3


# Whether any that's lit lights where someone's standing.
static func is_near(state: Dictionary, spot: Vector2) -> bool:
	var lanterns := all(state)
	for i: int in lanterns:
		if is_lit(lanterns[i]) and spot_of(i, lanterns[i]).distance_to(spot) <= REACH:
			return true
	return false


# On opening a save, only the ones that are still somewhere a lantern can be.
static func good(saved: Variant, hill: PackedByteArray) -> Dictionary:
	var out := {}
	if not saved is Dictionary:
		return out
	for i: Variant in saved:
		var way: Variant = saved[i]
		if out.size() >= MOST + FOUND or not i is int or not way is int or i < 0 or i >= hill.size() or way < 0 or way % DARK > Plot.SIDES.size() or way >= DARK * 2 or hill[i] != Hill.FLOOR:
			continue
		var on := hangs_on(i, way)
		if way % DARK == STANDS or Hill.has(on) and hill[Hill.at(on)] != Hill.FLOOR:
			out[i] = way
	return out
