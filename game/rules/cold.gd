class_name Cold
extends RefCounted

# Which food staff keep in a fridge, and how much of one it can fill. Food that lasts longer cold goes in a fridge with room before
# any crate or shelf, as it's picked (Harvest), as it's carried to a kitchen or as a Stocker tidies (Stocking). Food a shop sells
# as it is stays on its shelves, as nothing's sold out of a fridge, and storage set up for one food by name keeps it.

# Slots left for meals in a fridge that takes them, while there's a prep table: with nowhere to put a meal, nobody can make one.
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


# How many more go in this storage with these slots: what Bag has room for, less the slots a fridge leaves for meals.
static func room(state: Dictionary, build: Dictionary, slots: Array, item: String, like: Dictionary) -> int:
	var most := Bag.room_for(slots, item, like)
	if most == 0 or build.what != "fridge" or Dishes.is_dish(item) or not _keeps_meals(state, build):
		return most
	var empty := slots.count(null)
	var meals := slots.filter(func(slot: Variant) -> bool: return slot != null and Dishes.is_dish(slot.item)).size()
	return most - mini(empty, maxi(FOR_MEALS - meals, 0)) * Bag.stack_of(item)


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


static func _keeps_meals(state: Dictionary, build: Dictionary) -> bool:
	if not Dishes.COLD.any(func(dish: String) -> bool: return Storing.wants(build, dish)):
		return false
	return Zones.index(state).keys().any(func(zone: int) -> bool: return not Zones.prep_tables_in(state, zone).is_empty())
