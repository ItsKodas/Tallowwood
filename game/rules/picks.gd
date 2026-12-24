class_name Picks
extends RefCounted

# How good each pickaxe is, and what a swing of it does to the mine's rock. The further in, the harder the rock (see Layers), so each layer takes a better one.
#
# Every tile takes a WHOLE's worth, everyone's swings at it together, whatever each of them has: state.mine.hits is how much of that it's had.

const NONE := -1
const COPPER := 0
const BRONZE := 1
const IRON := 2
const TIERS := {Things.PICKAXE: COPPER, "bronze_pickaxe": BRONZE, "iron_pickaxe": IRON}
# What each is made of, for whoever's told it's too soft.
const METALS: Array[String] = ["copper", "bronze", "iron"]

const WHOLE := 60
# What a swing's worth at plain rock with the pickaxe that's only just hard enough for it, then the next one up, and then any better: 5 swings, 4 and 3.
const ROCK: Array[int] = [12, 15, 20]
# Two swings each, whatever they're done with.
const CRUMBLY := 30
# Six, with any of them, so there's time for everyone to get a few in before the cart's full.
const COAL := 10
# One of the rocks across the way in takes 30. The first of it takes bronze, and cracks it, and any pickaxe clears the rest away.
const FALLEN := 2
const CRACKED := 10


# How good a pickaxe is, or NONE for anything that isn't one.
static func tier(item: String) -> int:
	return TIERS.get(item, NONE)


static func metal(item: String) -> String:
	return METALS[maxi(tier(item), COPPER)]


# How good what's in someone's hands is. While they've a friend's off the hook, any of their own digs as that does, if it's better.
static func in_hand(state: Dictionary, name: String, item: String) -> int:
	return maxi(tier(item), CrewHook.lent(state, name)) if TIERS.has(item) else NONE


# The best of their own that someone has on them, or NONE.
static func own(person: Dictionary) -> int:
	var best := NONE
	for item: String in TIERS:
		if TIERS[item] > best and Carry.count(person, item) > 0:
			best = TIERS[item]
	return best


# The same with a friend's off the hook.
static func best(state: Dictionary, name: String) -> int:
	var mine := own(state.people[name])
	return maxi(mine, CrewHook.lent(state, name)) if mine > NONE else NONE


# The least that gets through plain rock in a layer.
static func wanted(layer: int) -> int:
	return layer + BRONZE


# What a swing is worth at a tile that's had this much already, or 0 if it only bounces off.
static func share(kind: int, layer: int, with: int, had := 0) -> int:
	if with < COPPER:
		return 0
	match kind:
		Hill.COAL:
			return COAL
		Hill.FALLEN:
			return FALLEN if with >= BRONZE or had >= CRACKED else 0
		Hill.ROCK, Hill.CRUMBLY:
			var better := with - wanted(layer)
			if better >= 0:
				return CRUMBLY if kind == Hill.CRUMBLY else ROCK[mini(better, ROCK.size() - 1)]
	return 0


# How many swings plain rock in a layer takes, for the words on a pickaxe, or 0 for one that's too soft.
static func swings(layer: int, with: int) -> int:
	var each := share(Hill.ROCK, layer, with)
	return ceili(float(WHOLE) / each) if each > 0 else 0


# The same for one tile and what's in someone's hands, as it is now.
static func share_at(state: Dictionary, name: String, item: String, cell: Vector2i) -> int:
	return share(Mine.kind(cell), Mine.layer(cell), in_hand(state, name, item), state.mine.hits.get(cell, 0))


# How far through a tile is, from 0 to 1.
static func done(state: Dictionary, cell: Vector2i) -> float:
	return clampf(state.get("mine", {}).get("hits", {}).get(cell, 0) / float(WHOLE), 0.0, 1.0)
