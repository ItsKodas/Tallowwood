class_name Forging
extends RefCounted

# Heating iron at a forge, to hammer it on an anvil beside it (see Sharpening). Iron only softens, so it's worked hot, and put back in the fire once it's
# gone dull. Nothing here ticks or writes: see Anvils for the host's side, and AnvilBoard for the work itself.
#
# A forge build carries fire, how many heats are left in its coals. With none, the next one takes a lump of FUEL from whoever wants it, or the storage
# in reach. It's out by morning. A person carries heated, {rough tool: how many taps it's good for in all, while it's this hot}. How long it stays hot is up to
# AnvilBoard: the host only sees that nobody gets more than A_HEAT out of one.

const FORGE := "forge"
# How far from an anvil a forge can be, in tiles between the two.
const WITHIN := 3.0
# How many heats a lump of each is good for, the first used up first.
const FUEL := {"coal": 6, "charcoal": 2}
const A_HEAT := 8
# The host heats one no sooner than this after the last, in seconds on the cook clock.
const LEAST := 1.0

const NEEDS_FORGE := "Iron has to be hammered hot. Build a forge near this anvil"
const NEEDS_FUEL := "The forge is out. Burn some wood down to charcoal at it first"


static func is_forge(build: Variant) -> bool:
	return build is Dictionary and build.what == FORGE and build.get("left", 0) <= 0


static func fire(build: Dictionary) -> int:
	return build.get("fire", 0)


# The nearest forge that's near enough to an anvil, one that's still lit before any other, or 0.
static func by(state: Dictionary, anvil: int) -> int:
	var best := 0
	var least := INF
	for id: int in state.builds:
		if not is_forge(state.builds[id]):
			continue
		var far := Plot.far_from(Plot.middle_of(state.builds[anvil]), Plot.area(state.builds[id]))
		var score := far - (WITHIN * 2.0 if fire(state.builds[id]) > 0 else 0.0)
		if far <= WITHIN + 0.5 and score < least:
			least = score
			best = id
	return best


# What it'd burn next, out of what there is, or "".
static func fuel(count: Callable) -> String:
	for item: String in FUEL:
		if count.call(item) > 0:
			return item
	return ""


# Why iron can't be heated for this anvil, or "". count is how many of an item there are to hand.
static func why_not(state: Dictionary, anvil: int, count: Callable) -> String:
	var forge := by(state, anvil)
	if forge == 0:
		return NEEDS_FORGE
	return "" if fire(state.builds[forge]) > 0 or fuel(count) != "" else NEEDS_FUEL


# How many taps a rough tool of theirs is good for before it's got to go back in, or 0.
static func left(person: Dictionary, item: String) -> int:
	return maxi(person.get("heated", {}).get(item, 0) - Sharpening.taps(person, item), 0)


# On opening a save.
static func drop_bad(state: Dictionary) -> void:
	for person: Dictionary in state.people.values():
		if person.has("heated"):
			var was: Variant = person.heated
			if not was is Dictionary or not was.keys().all(func(item): return item in Things.ROUGH and was[item] is int and was[item] >= 0 and was[item] <= Sharpening.TAPS + A_HEAT):
				person.erase("heated")
	for build: Dictionary in state.builds.values():
		if build.has("fire") and (build.what != FORGE or not build.fire is int or build.fire < 0 or build.fire > FUEL.coal):
			build.erase("fire")
