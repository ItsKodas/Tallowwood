class_name Discovered
extends RefCounted

# What this group has come across, for good: anything any of them has ever carried, stored or planted, in state.discovered as
# {item: true}. Shops only sell what's been discovered. A dish counts once everything that goes in it does, so it can be put
# on before the first one's made. Only the host adds to it (Homestead.change). Land with no record, as tests make, knows
# everything.

const NOT_YET := "Nobody here's come across that yet."


static func is_on(state: Dictionary) -> bool:
	return state.has("discovered")


static func knows(state: Dictionary, thing: String) -> bool:
	if not is_on(state) or state.discovered.has(thing):
		return true
	return Dishes.is_dish(thing) and _has_all(state.discovered, Dishes.takes(thing))


static func _has_all(items: Dictionary, wanted: Dictionary) -> bool:
	return not wanted.is_empty() and wanted.keys().all(func(item): return items.has(item))


# What a change on the land brings that nobody's come across before.
static func new_in(state: Dictionary, change: Dictionary) -> Array:
	if not is_on(state):
		return []
	var seen := {}
	match change.do:
		"person":
			_add_person(seen, change.person)
		"build":
			if change.build is Dictionary:
				_add_slots(seen, change.build.get("slots"))
		"soil":
			if change.soil is Dictionary:
				_add(seen, change.soil.get("what"))
		"garden":
			for soil: Variant in change.soil.values():
				if soil is Dictionary:
					_add(seen, soil.get("what"))
		"work":
			if change.work is Dictionary:
				_add_ready(seen, change.work)
	return seen.keys().filter(func(item): return not state.discovered.has(item))


# A save from before this: all it has now, all it's sold, gathered or made, and whatever its shops already sell.
static func for_old(state: Dictionary) -> void:
	var seen := held(state)
	for soil: Variant in state.get("soil", {}).values():
		if soil is Dictionary:
			_add(seen, soil.get("what"))
	for deed: Variant in state.get("deeds", {}).keys() + state.get("deeds_today", {}).keys():
		if deed is String and deed.get_slice(":", 0) in ["sold", "gathered", "made"]:
			_add(seen, deed.get_slice(":", 1))
	for item: Variant in state.get("pastries_found", []):
		_add(seen, item)
	for item in state.get("keeps", {}):
		_add(seen, item)
	for id in state.get("builds", {}):
		if Tills.is_till(state, state.builds[id]):
			var list := Tills.list_of(state, id)
			for item in list.items:
				_add(seen, item)
			if list.every_dish:
				for dish in Tills.dishes_kept(state, Zones.zone_of(state, id)):
					_add(seen, dish)
	state.discovered = {}
	for item in seen:
		state.discovered[item] = true


static func drop_bad(state: Dictionary) -> void:
	if not state.has("discovered"):
		return
	if not state.discovered is Dictionary:
		state.erase("discovered")
		return
	for item: Variant in state.discovered.keys():
		if not item is String or not Things.ITEMS.has(item):
			state.discovered.erase(item)


# Everything anyone's carrying (staff only what goes in dishes: Staff.in_arms) and everything in storage, on the ground or made and waiting, as {item: many}. With only_here,
# not what's gone off with someone who isn't playing.
static func held(state: Dictionary, only_here := false) -> Dictionary:
	var out := {}
	for person: Dictionary in state.people.values():
		if not only_here or person.get("here", false):
			_add_person(out, person)
	for build: Dictionary in state.builds.values():
		_add_slots(out, build.get("slots"))
		var basket: Dictionary = build.get("basket", {})
		_add(out, basket.get("food"), int(basket.get("count", 0)))
		var hanging: Dictionary = build.get("hanging", {})
		_add(out, hanging.get("item"), int(hanging.get("count", 0)))
	for item: String in state.get("in_arms", {}):
		_add(out, item, state.in_arms[item])
	for work: Variant in state.get("work", {}).values():
		if work is Dictionary:
			_add_ready(out, work)
	return out


# What we have now, as {thing: true}: what's held or growing, and any dish that everything for is.
static func have_now(state: Dictionary) -> Dictionary:
	var out := {}
	for item in held(state, true):
		out[item] = true
	for soil: Variant in state.get("soil", {}).values():
		if soil is Dictionary and soil.get("what", "") != "" and not Garden.is_dead(soil):
			out[soil.what] = true
	for dish in Dishes.ALL:
		if _has_all(out, Dishes.takes(dish)):
			out[dish] = true
	return out


static func _add(to: Dictionary, item: Variant, many := 1) -> void:
	if item is String and Things.ITEMS.has(item):
		to[item] = to.get(item, 0) + many


static func _add_slots(to: Dictionary, slots: Variant) -> void:
	if slots is Array:
		for slot: Variant in slots:
			if slot is Dictionary and slot.get("count", 0) > 0:
				_add(to, slot.get("item"), slot.count)


static func _add_person(to: Dictionary, person: Dictionary) -> void:
	_add_slots(to, person.get("bar"))
	_add_slots(to, person.get("pack"))
	# An old save's plates are only the dishes' names.
	for plate: Variant in person.get("plates", []):
		_add(to, plate.get("dish") if plate is Dictionary else plate)


static func _add_ready(to: Dictionary, work: Dictionary) -> void:
	if work.get("ready") is Dictionary:
		for item: Variant in work.ready:
			_add(to, item, int(work.ready[item]))
