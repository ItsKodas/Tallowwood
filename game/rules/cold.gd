class_name Cold
extends RefCounted

# Which food staff keep in a fridge, and how much of one it can fill. Food that lasts longer cold goes in a fridge with room before
# any crate or shelf, as it's picked (Harvest), as it's carried to a kitchen or as a Stocker tidies (Stocking). Food a shop sells
# as it is stays on its shelves, as nothing's sold out of a fridge, and storage set up for one food by name keeps it.

# Slots left for meals in a fridge that takes them, while there's a prep table: with nowhere to put a meal, nobody can make one.
# One more for cut chips while there's a fryer, till there are some in it.
const FOR_MEALS := 4

# {item: true} of what lasts longer in a fridge, made the first time it's asked.
static var _gains := {}


# Whether it lasts longer in a fridge. Meals have their own rules (Kitchen.fridges).
static func gains(item: String) -> bool:
	if _gains.is_empty():
		for food: String in Ages.LIVES:
			if Ages.life(food, "fridge") > Ages.life(food, "shelf"):
				_gains[food] = true
		for food: String in Ages.NIGHTS:
			_gains[food] = true
	return _gains.has(item)


# Whether it's a fridge that takes this food.
static func takes(build: Dictionary, item: String) -> bool:
	return build.what == "fridge" and not Dishes.is_dish(item) and Storing.wants(build, item)


# Set up for this food by its name, so it's where somebody wants it.
static func is_named(build: Dictionary, item: String) -> bool:
	var takes_only: Variant = build.get("takes")
	return takes_only != null and item in takes_only.items


# How many more go in this storage with these slots: what Bag has room for, less the slots a fridge leaves for meals. A kitchen
# with none of something it cooks with can use one of those all the same, as there are no meals without it.
static func room(state: Dictionary, build: Dictionary, slots: Array, item: String, like: Dictionary) -> int:
	var most := Bag.room_for(slots, item, like)
	if most == 0 or build.what != "fridge" or Dishes.MADE.has(item):
		return most
	var keeps := for_meals(state, build, slots)
	var out := most - keeps * Bag.stack_of(item)
	return Bag.stack_of(item) if out <= 0 and keeps > 1 and _is_lacking(state, build, slots, item) else out


# How many of a fridge's empty slots are kept for meals.
static func for_meals(state: Dictionary, build: Dictionary, slots: Array) -> int:
	var empty := slots.count(null)
	if empty == 0:
		return 0
	var meals := 0
	var has_chips := false
	for slot: Variant in slots:
		if slot != null and slot.item in Dishes.CUT:
			has_chips = true
		elif slot != null and Dishes.is_dish(slot.item):
			meals += 1
	var has_table := false
	var has_fryer := false
	for lists: Dictionary in Zones.index(state).values():
		for id: int in lists.makers:
			if state.builds[id].left <= 0:
				has_table = has_table or state.builds[id].what == "prep_table"
				has_fryer = has_fryer or state.builds[id].what == "fryer"
	var out := 0
	if has_table and Dishes.COLD.any(func(dish: String) -> bool: return Storing.wants(build, dish)):
		out = maxi(FOR_MEALS - meals, 0)
	if has_table and has_fryer and not has_chips and Dishes.CUT.any(func(cut: String) -> bool: return Storing.wants(build, cut)):
		out += 1
	return mini(empty, out)


# The same storage in the order this food goes in: what's set up for it by name, then fridges, then the rest. What doesn't
# last any longer cold only goes in a fridge last of all.
static func first(state: Dictionary, ids: Array, item: String) -> Array:
	var named := []
	var cold := []
	var rest := []
	for id: int in ids:
		var build: Dictionary = state.builds[id]
		(cold if build.what == "fridge" else named if is_named(build, item) or Storing.is_own_pile(build, item) else rest).append(id)
	return named + cold + rest if gains(item) else named + rest + cold


# Whether the fridge's own kitchen cooks with it and has none, in these slots or the rest of its storage.
static func _is_lacking(state: Dictionary, build: Dictionary, slots: Array, item: String) -> bool:
	var zone := Zones.kitchen_zone(state, build)
	if zone == 0 or slots.any(func(slot: Variant) -> bool: return slot != null and slot.item == item) or not Stocking.cooked_in(state, zone).has(item):
		return false
	return not Zones.storage_in(state, zone).any(func(id: int) -> bool: return Bag.count(state.builds[id].get("slots", []), item) > 0)
