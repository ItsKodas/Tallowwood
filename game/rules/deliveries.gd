class_name Deliveries
extends RefCounted

# Pallets standing at the stop, waiting for one of us to collect what's on them. It's read from state.builds alone, so it's the
# same on every PC, for anyone who joins late and in any save. A pallet's gone the moment it's empty.
#
# from_shop on a pallet is who sent it, as Pages has them, and for_staff is there when staff ordered it (SeedOrders). A town one has
# from_town instead. Pallets from before these were kept have neither.

const WHOLE := "the delivery"


# The ids of them all, lowest first.
static func standing(state: Dictionary) -> Array:
	var out: Array = state.builds.keys().filter(func(id): return state.builds[id].what == "pallet")
	out.sort()
	return out


# Whether staff's own seed order came on it. One that doesn't say who sent it counts if it's nothing but seeds, so an old save with a
# few of theirs standing doesn't get more.
static func is_staffs(build: Dictionary) -> bool:
	if build.what != "pallet":
		return false
	if build.has("for_staff") or build.has("from_shop") or build.has("from_town"):
		return build.get("for_staff") == true
	return _items(build).all(func(item): return item in Things.SEEDS)


# "Collect the seeds staff ordered from Dot's", going by what's still on it.
static func task(build: Dictionary) -> String:
	if build.get("from_town") is Array:
		var buyers: Array = build.from_town
		return "Collect what %s bought in town" % TownWords.names(buyers) if not buyers.is_empty() else "Collect the things from town"
	var items := _items(build)
	var what := WHOLE
	if not items.is_empty() and items.all(func(item): return item in Things.SEEDS):
		what = "the seeds"
	elif items.size() == 1:
		what = "the %s" % Things.ITEMS[items[0]].name.to_lower()
	var shop: Dictionary = Pages.BUSINESSES.get(build.get("from_shop", ""), {})
	if shop.is_empty():
		return "Collect %s" % (what if what != WHOLE else "what's on the pallet")
	return "Collect %s%s from %s" % [what, " staff ordered" if build.get("for_staff") == true else "", shop.short]


# Each kind of thing on it, once.
static func _items(build: Dictionary) -> Array:
	var out := {}
	for slot: Variant in build.get("slots", []):
		if slot != null:
			out[slot.item] = true
	return out.keys()
