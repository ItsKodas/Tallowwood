class_name Storing
extends RefCounted

# What a piece of storage can be set up to take. A setup is {tags, items, by} in the build's takes: anything with one of the
# tags, or on the list of items. No takes at all means Anything the kind can hold. See Homestead.takes for what it can hold.

const TAGS := ["Raw", "Wood", "Stone", "Building", "Farming", "Produce", "Food", "Meal", "Gear", "Town", "Waste", Pastries.TAG]
# Most ids in one request.
const MOST_AT_ONCE := 80
# And in one that pastes a setup, so it stays small enough to send with every item a setup can name.
const PASTED_AT_ONCE := 30

# {kind: {item: true}}: what each kind can hold, made the first time it's asked (see holds).
static var _holds := {}
# What a fridge holds: its own list, then every baked pastry (see items_for).
static var _fridge: Array = []
# {kind: [item]}: what a setup can name one by one, made the first time it's asked (see nameable).
static var _nameable := {}
# {kind: [tag]}: the tags a kind has something for (see tags_for).
static var _tags := {}


static func tags_of(item: String) -> Array:
	return Things.ITEMS.get(item, {}).get("tags", [])


# What the kind can hold, in order.
static func items_for(what: String) -> Array:
	if what == "fridge":
		# Baked pastries keep five days in a fridge (Pastries.LIFE). Built here as BUILDS is a constant.
		if _fridge.is_empty():
			_fridge = Things.BUILDS.fridge.only + Pastries.baked_ids() + [Pastries.MINCE]
		return _fridge
	return Things.BUILDS[what].get("only", Things.STORABLE)


# What a setup can name one by one: what the kind can hold, less anything from town, which goes only by the Town tag, and
# every pastry, which goes only by the Pastry tag. So there's no chip for each find or pastry, and the largest paste stays
# small enough to send.
static func nameable(what: String) -> Array:
	var out: Variant = _nameable.get(what)
	if out == null:
		out = items_for(what).filter(func(item): return not TownStock.is_town(item) and not Pastries.is_pastry(item))
		out.make_read_only()
		_nameable[what] = out
	return out


# The tags that have something in them this kind can hold, in the order they're listed.
static func tags_for(what: String) -> Array:
	var out: Variant = _tags.get(what)
	if out == null:
		var held := holds(what)
		out = TAGS.filter(func(tag): return held.keys().any(func(item): return tag in tags_of(item)))
		out.make_read_only()
		_tags[what] = out
	return out


# Storage that's built. Goods on the ground and stockpiles have no setup.
static func can_set(what: String) -> bool:
	var kind: Dictionary = Things.BUILDS[what]
	return (kind.get("in", "") == "Storage" or what == "fridge") and not kind.get("is_loose", false) and not kind.get("is_stockpile", false)


# What the kind can hold (items_for, Homestead.takes) as a set, {item: true}, for looking up often. Read only.
static func holds(what: String) -> Dictionary:
	var out: Variant = _holds.get(what)
	if out == null:
		out = {}
		for item in items_for(what):
			out[item] = true
		out.make_read_only()
		_holds[what] = out
	return out


static func wants(build: Dictionary, item: String) -> bool:
	if not holds(build.what).has(item):
		return false
	var takes: Variant = build.get("takes")
	if takes == null:
		return true
	return item in takes.items or tags_of(item).any(func(tag): return tag in takes.tags)


# It was set up for this, rather than being open to Anything.
static func is_set_for(build: Dictionary, item: String) -> bool:
	return build.get("takes") != null and wants(build, item)


# The same storage in four bands, each in the order it came: the item's own stockpiles, then set up for it, then set to
# Anything, then the rest.
static func wanting_first(state: Dictionary, ids: Array, item: String) -> Array:
	var piles := []
	var set_up := []
	var open := []
	var rest := []
	for id in ids:
		var build: Dictionary = state.builds[id]
		if is_own_pile(build, item):
			piles.append(id)
		elif is_set_for(build, item):
			set_up.append(id)
		elif build.get("takes") == null:
			open.append(id)
		else:
			rest.append(id)
	return piles + set_up + open + rest


# Whether it's a stockpile of this item.
static func is_own_pile(build: Dictionary, item: String) -> bool:
	return Things.is_stockpile(build.what) and holds(build.what).has(item)


# What's in it that it doesn't want. Rotten and burnt food are never one: they stay put until a bin run takes it.
static func strays(build: Dictionary) -> Array:
	var out := []
	for slot in build.get("slots", []):
		if slot != null and not Ages.is_waste(slot.item) and not wants(build, slot.item) and not slot.item in out:
			out.append(slot.item)
	return out


# The setup once a tag or an item is switched on or off, or null for Anything. Just one of tag and item is given.
static func toggled(build: Dictionary, tag: String, item: String, is_on: bool) -> Variant:
	var current: Variant = build.get("takes")
	if (tag == "") == (item == ""):
		return current
	if tag != "" and not tag in tags_for(build.what):
		return current
	if item != "" and not item in nameable(build.what):
		return current
	var tags: Array = current.tags.duplicate() if current != null else []
	var items: Array = current.items.duplicate() if current != null else []
	var list: Array = tags if tag != "" else items
	var name := tag if tag != "" else item
	if is_on and not name in list:
		list.append(name)
	elif not is_on:
		list.erase(name)
	tags.sort_custom(func(a, b): return TAGS.find(a) < TAGS.find(b))
	if tags.is_empty() and items.is_empty():
		return null
	return {"tags": tags, "items": items}


# A setup that came from somewhere else, kept to what this kind can take. Null if nothing's left.
static func cleaned(takes: Variant, what: String) -> Variant:
	if not takes is Dictionary or not takes.get("tags") is Array or not takes.get("items") is Array:
		return null
	var allowed_tags := tags_for(what)
	# A town thing named on its own is left out, as it's taken only by its tag.
	var allowed_items := nameable(what)
	var tags := []
	for tag in takes.tags:
		if tag is String and tag in allowed_tags and not tag in tags:
			tags.append(tag)
	tags.sort_custom(func(a, b): return TAGS.find(a) < TAGS.find(b))
	var items := []
	for item in takes.items:
		if item is String and item in allowed_items and not item in items:
			items.append(item)
	if tags.is_empty() and items.is_empty():
		return null
	return {"tags": tags, "items": items}


# For checking a save: no setup, or a whole one with names that exist.
static func is_sound(takes: Variant) -> bool:
	if takes == null:
		return true
	if not takes is Dictionary or not takes.get("tags") is Array or not takes.get("items") is Array:
		return false
	if takes.has("by") and not takes.by is String:
		return false
	return takes.tags.all(func(tag): return tag is String and tag in TAGS) \
		and takes.items.all(func(item): return item is String and Things.ITEMS.has(item))
