class_name Winding
extends RefCounted

# The old winding house, once in every hill: a high room in The Rust with a great wheel over a shaft, for everyone to turn together. As it comes round, the
# lamps left down the shaft come up one by one and hang along its beams. With all of them up it's lit for good, and the ore cart stops there (see Landings).
#
# It's in whichever cavern people break into in The Rust, by luck, and by the fourth at the latest, so nobody misses it. Nobody can have
# seen in there, so it's put there as they do. state.mine.winding is {"broken": how many caverns that is so far, "at": its first tile, "turned"}, and "at" is only there once it is.

const SIZE := Landings.SIZES[Landings.WINDING]
# How likely it is to be in the first, the second and so on.
const LUCK: Array[float] = [0.2, 0.35, 0.6, 1.0]
# Its shaft, which nobody can walk over, from its first tile.
const SHAFT := Rect2i(4, 2, 2, 2)
const LAMPS := 8
# How many pushes bring a lamp up, how long one takes someone, in seconds, and how near the shaft's edge they've to be.
const PUSHES := 8
const PUSH_EVERY := 0.6
const REACH := 1.7
# How much of the cavern the room has to take in, in tiles.
const TAKES_IN := 6
const LAMP_REACH := 7.0
# Where the lamps that come up are hung, each on a post of its own, from its first tile: four along the back and four along the front.
const HANGS: Array[Vector2] = [Vector2(1.0, 0.7), Vector2(8.0, 6.3), Vector2(8.0, 0.7), Vector2(1.0, 6.3), Vector2(3.35, 0.7), Vector2(5.65, 6.3), Vector2(5.65, 0.7), Vector2(3.35, 6.3)]

const TURN_IT := "Hold to turn the old wheel"
const FOUND := "%s found an old winding house, %d m in. Get everyone down there: its wheel still turns."
const LAMP_UP := "%d of %d lamps up"
const WORKS := "Every lamp's up. The ore cart stops at the winding house from now on."


static func of(state: Dictionary) -> Dictionary:
	return state.get("mine", {}).get("winding", {})


static func is_found(state: Dictionary) -> bool:
	return of(state).has("at")


static func lamps_up(winding: Dictionary) -> int:
	return mini(winding.get("turned", 0) / PUSHES, LAMPS)


# Whether a lamp that's up lights where someone's standing, with no rock between.
static func is_lit(winding: Dictionary, spot: Vector2) -> bool:
	if not winding.has("at"):
		return false
	for i in lamps_up(winding):
		var lamp := Vector2(winding.at) + HANGS[i]
		if lamp.distance_to(spot) <= LAMP_REACH and Mine.clear_line(lamp, spot):
			return true
	return false


static func is_done(winding: Dictionary) -> bool:
	return lamps_up(winding) >= LAMPS


static func shaft_of(first: Vector2i) -> Rect2i:
	return Rect2i(first + SHAFT.position, SHAFT.size)


# The middle of the wheel, over the shaft.
static func middle_of(first: Vector2i) -> Vector2:
	return Rect2(shaft_of(first)).get_center()


# Whether someone's near enough to push.
static func can_push(state: Dictionary, spot: Vector2) -> bool:
	var winding := of(state)
	return winding.has("at") and not is_done(winding) and Plot.far_from(spot, shaft_of(winding.at)) <= REACH


# Where it goes in a cavern that's being broken into: the first tile of the room that takes in the most of it and never breaks into anywhere else, or
# touches a lump of ore, or NOWHERE. opened is every tile that's opening up, and taken is {tile: true} for whatever else it has to
# keep off: landings, and rock with a lantern on it.
static func fit(hill: Dictionary, layers: Dictionary, opened: Array[Vector2i], taken := {}) -> Vector2i:
	var cavern := {}
	for cell in opened:
		cavern[cell] = true
	var box := Rect2i(opened[0], Vector2i.ONE)
	for cell in opened:
		box = box.expand(cell).expand(cell + Vector2i.ONE)
	var ok := {}
	for cell in Plot.cells(box.grow(SIZE.x)):
		var kind := Hill.kind_at(hill, cell)
		ok[cell] = cavern.has(cell) or hill.has(Hill.block_of(cell)) and kind in [Hill.FLOOR, Hill.ROCK, Hill.CRUMBLY, Hill.COAL] and Layers.at(layers, cell) == Layers.RUST
	var best := Mine.NOWHERE
	var most := TAKES_IN - 1
	for first in Plot.cells(Rect2i(box.position - SIZE + Vector2i.ONE, box.size + SIZE - Vector2i.ONE)):
		var room := Rect2i(first, SIZE)
		# What's round it has to be plain too, or it'd break into it.
		var fits := Plot.cells(room.grow(1)).all(func(cell: Vector2i) -> bool: return ok.get(cell, false)) and not Plot.cells(room).any(func(cell: Vector2i) -> bool: return taken.has(cell))
		if fits and Plot.cells(shaft_of(first)).all(func(cell: Vector2i) -> bool: return Hill.kind_at(hill, cell) != Hill.FLOOR):
			var inside := Plot.cells(room).filter(func(cell: Vector2i) -> bool: return cavern.has(cell)).size()
			if inside > most:
				most = inside
				best = first
	return best


# On opening a save.
static func good(saved: Variant, hill: Dictionary) -> Dictionary:
	if not saved is Dictionary or not saved.get("broken") is int:
		return {}
	var out := {"broken": maxi(saved.broken, 0)}
	if saved.get("at") is Vector2i and Plot.cells(Rect2i(saved.at, SIZE)).all(func(cell: Vector2i) -> bool: return Hill.has(cell) and Hill.kind_at(hill, cell) == Hill.FLOOR):
		out.at = saved.at
		out.turned = clampi(saved.turned, 0, PUSHES * LAMPS) if saved.get("turned") is int else 0
	return out
