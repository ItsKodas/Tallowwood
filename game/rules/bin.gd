class_name Bin
extends RefCounted

# What's in a wheelie bin, and what to ask about before it goes in. A bin's rubbish is a list of stacks like any storage's, but
# it's never called slots, so nothing that counts, sells, cooks, builds or stocks from storage ever looks in it. It isn't there
# till something's thrown in. Homestead empties it at the end of the day.

const WHAT := "bin"
const HOLDS := 24
# In dollars, how much a stack has to be worth before it asks.
const ASK_FROM := 40
# There's always more of it to chop, cut or dig, so a stack of it never asks.
const PLENTY := ["wood", "sticks", "stone", "gravel", "grass", "flowers", "planks", "bricks"]


# A copy, with every slot there.
static func rubbish(build: Dictionary) -> Array:
	var out: Array = build.get("rubbish", []).duplicate(true)
	while out.size() < HOLDS:
		out.append(null)
	return out


# Whether there's anything in it that isn't rotten or burnt.
static func has_good(build: Dictionary) -> bool:
	return build.get("rubbish", []).any(func(slot): return slot != null and not Ages.is_waste(slot.item))


# What this many would cost to get again, or fetch, in dollars, as near as anything says.
static func worth(item: String, many: int) -> int:
	var each := maxf(StaffWorth.price_of(item), maxf(TownStock.price(item), Bronze.PRICES.get(item, 0)))
	return roundi(each * many)


# Whether it asks first: tools, anything metal, benches, a flashlight and Bert's finds always, as they've no price or there's
# only one about, and anything else once there's enough of it.
static func is_dear(item: String, many: int) -> bool:
	if item in PLENTY or Ages.is_waste(item):
		return false
	return Things.is_a_tool(item) or item in Things.METAL or item in Things.MOULDS or item in Things.ROUGH or item in Things.OFF_HAND \
		or Things.BUILDS.has(item) and Things.BUILDS[item].has("cost") or item.begins_with("find_") or worth(item, many) >= ASK_FROM


# The rubbish left once a bin's emptied for the night, given how many of each thing there are out of the bins (Discovered.held)
# and how many people play here. The first axe, pickaxe and scythe can't be made or bought, so one stays in the bin while
# there'd be fewer of its kind than people. held is counted up as they're kept.
static func after_emptying(build: Dictionary, held: Dictionary, people: int) -> Array:
	var out := []
	for slot: Variant in build.get("rubbish", []):
		if slot == null or not slot.item in Things.TOOLS:
			continue
		var has := 0
		for one: String in Things.of_kind(slot.item):
			has += held.get(one, 0)
		if has < people:
			held[slot.item] = held.get(slot.item, 0) + 1
			out.append(slot)
	return out
