class_name Lanterns
extends RefCounted

# Mine lanterns, which people hang through the tunnels they've dug. One stays lit for good, for everyone, and whoever takes it down has it.
#
# state.mine.lanterns is {tile: way}. The tile is the cell of floor it lights from, and way is which side of
# that it hangs on: 1 to 4 for Plot.SIDES, or 0 for one standing on the floor. So each tile of floor has one at most. An old one that's
# gone dark, in a shaft nobody's been in for years, has DARK added to its way. Taken down, it's as good as any.

const ITEM := "mine_lantern"
const STANDS := 0
const DARK := 8
# In a new hill already, floor tile and wall, gone dark with nobody there for decades. Lit, they're some light on a first visit and a few to take further in: just inside, at the
# corner where the way splits, by the second chamber, and one in each. Each is on rock nobody would dig first: too hard to, with
# only hard rock behind it, or out of the way in a corner.
const FIRST: Array = [
	[Vector2i(42, 46), Vector2i.LEFT], [Vector2i(50, 42), Vector2i.RIGHT], [Vector2i(55, 43), Vector2i.UP],
	[Vector2i(45, 36), Vector2i.LEFT], [Vector2i(63, 46), Vector2i.DOWN],
]
# At least this far apart, in tiles, and no more than this many lit. The old ones that are found dark don't count till somebody hangs them up.
const APART := 3.0
const MOST := 1000
# How far its light gets, stopped by rock.
const REACH := 4.5

const TOO_CLOSE := "There's a lantern too close to there."
const ENOUGH := "The mine's got all %d lanterns it can hold."
const NOT_HERE := "Lanterns only go in the tunnels."
const NEEDS_ONE := "You haven't got a lantern."
const NOT_ON_ORE := "It won't hold on that. Hang it on plain rock."
const TAKE_DOWN_FIRST := "Take the lantern down first."


static func all(state: Dictionary) -> Dictionary:
	return state.get("mine", {}).get("lanterns", {})


# The ones a new hill starts with. They're only lit for a stop that had the mine before anyone had to light them.
static func first(are_lit := false) -> Dictionary:
	var out := {}
	for one: Array in FIRST:
		out[one[0]] = Plot.SIDES.find(one[1]) + 1 + (0 if are_lit else DARK)
	return out


static func is_lit(way: int) -> bool:
	return way < DARK


# The rock tile one hangs on, or its own tile if it stands.
static func hangs_on(cell: Vector2i, way: int) -> Vector2i:
	return cell + (Vector2i.ZERO if way % DARK == STANDS else Plot.SIDES[way % DARK - 1])


# Whether there's one hanging on a rock tile, from any side.
static func is_on(state: Dictionary, rock: Vector2i) -> bool:
	var lanterns := all(state)
	for i in Plot.SIDES.size():
		if lanterns.get(rock - Plot.SIDES[i], STANDS) % DARK == i + 1:
			return true
	return false


# Why one can't go there, or "".
static func why_not(state: Dictionary, cell: Vector2i, way: int) -> String:
	if not Hill.has(cell) or not Mine.is_floor(cell) or Mine.is_in_shaft(cell):
		return NOT_HERE
	# The floor of a landing's taken up, and it's lit.
	if way == STANDS and Landings.over(state, cell) != Mine.NOWHERE:
		return Landings.LIT_ALREADY
	if way != STANDS:
		var on := cell + Plot.SIDES[way - 1]
		if Mine.is_floor(on):
			return NOT_HERE
		if Mine.deposit_at(on) != Mine.NOWHERE:
			return NOT_ON_ORE
	var lanterns := all(state)
	if lanterns.size() >= MOST and lanterns.values().filter(is_lit).size() >= MOST:
		return ENOUGH % MOST
	for other in around(state, Vector2(cell), APART):
		if Vector2(other - cell).length() < APART:
			return TOO_CLOSE
	return ""


# The tiles with a lantern within this far of a spot, give or take a tile. There can be a thousand of them all over the hill, so only the
# tiles there are looked at.
static func around(state: Dictionary, spot: Vector2, within: float) -> Array[Vector2i]:
	var lanterns := all(state)
	var from := Vector2i((spot - Vector2.ONE * within).floor())
	return Plot.cells(Rect2i(from, Vector2i((spot + Vector2.ONE * within).floor()) - from + Vector2i.ONE)).filter(func(cell: Vector2i) -> bool: return lanterns.has(cell))


# Where one is on the ground, in the mine's own cells: against its wall, or in the middle of its tile.
static func spot_of(cell: Vector2i, way: int) -> Vector2:
	var middle := Vector2(cell) + Vector2.ONE * 0.5
	return middle if way % DARK == STANDS else middle + Vector2(Plot.SIDES[way % DARK - 1]) * 0.3


# Whether any that's lit lights where someone's standing, with no rock between.
static func is_near(state: Dictionary, spot: Vector2) -> bool:
	var lanterns := all(state)
	return around(state, spot, REACH).any(func(cell: Vector2i) -> bool: return is_lit(lanterns[cell]) and spot_of(cell, lanterns[cell]).distance_to(spot) <= REACH and Mine.clear_line(spot_of(cell, lanterns[cell]), spot))


# On opening a save, only the ones that are still somewhere a lantern can be.
static func good(saved: Variant, hill: Dictionary) -> Dictionary:
	var out := {}
	if not saved is Dictionary:
		return out
	var lit := 0
	for cell: Variant in saved:
		var way: Variant = saved[cell]
		if not cell is Vector2i or not Hill.has(cell) or not way is int or way < 0 or way % DARK > Plot.SIDES.size() or way >= DARK * 2 or Hill.kind_at(hill, cell) != Hill.FLOOR:
			continue
		if way % DARK != STANDS and Hill.kind_at(hill, hangs_on(cell, way)) == Hill.FLOOR:
			continue
		lit += 1 if is_lit(way) else 0
		if lit <= MOST or not is_lit(way):
			out[cell] = way
	return out


# How many lit ones people had hung in a hill that can't be kept, for giving back. The ones it started with are there again in the new one.
# From before the hill went on for ever, each is kept by its count instead of its cell (see Hill.count_of).
static func hung_in(saved: Variant) -> int:
	if not saved is Dictionary:
		return 0
	var were_first := first().keys()
	were_first.append_array(were_first.map(Hill.count_of))
	return saved.keys().filter(func(key: Variant) -> bool: return (key is int or key is Vector2i) and not key in were_first and saved[key] is int and is_lit(saved[key])).size()


# This many, on piles by where everyone starts.
static func give_back(state: Dictionary, many: int) -> void:
	OldRacks.put_on_piles(state, ITEM, Trips.spill_plan(state, Vector2i(Plot.START.floor()), ITEM, many, {}))
