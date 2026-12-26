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
	return Things.is_a_tool(item) or item in Things.METAL or item in Things.FUEL or item in Things.MOULDS or item in Things.ROUGH or item in Things.OFF_HAND \
		or Things.BUILDS.has(item) and Things.BUILDS[item].has("cost") or item.begins_with("find_") or worth(item, many) >= ASK_FROM


# What a stop can be stuck without: the first tools can't be made or bought, and a hoe or a can takes an anvil.
static var KEPT: Array = Things.TOOLS + [Things.HOE, Things.WATERING_CAN]


# How many people have none of each of those on them, copper or bronze, as {kind: many}. Someone away counts too.
static func without_tools(people: Dictionary) -> Dictionary:
	var out := {}
	for kind: String in KEPT:
		out[kind] = people.values().filter(func(person): return not Carry.has_tool(person, kind)).size()
	return out


# The rubbish left once a bin's emptied for the night. Those are in KEPT, and a bronze one costs a lot to
# make, so for everyone who has none of a kind, one of that kind stays in the bin. without is from without_tools, and is
# counted down as they're kept.
static func after_emptying(build: Dictionary, without: Dictionary) -> Array:
	var out := []
	for slot: Variant in build.get("rubbish", []):
		if slot == null:
			continue
		var kind: String = Things.WATERING_CAN if slot.item in Things.CANS else Things.kind_of(slot.item)
		if without.get(kind, 0) > 0:
			without[kind] -= 1
			out.append(slot)
	return out
