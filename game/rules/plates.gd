class_name Plates
extends RefCounted

# The plates in someone's hands: person.plates, one record each, {dish, day}, day being when it was made. home is true on one
# made with food made here (Ages.HOME), which drivers tip for. A hot dish has cold_at, and dries when it came from a hotbox: see
# Hot.out_of_hotbox. A hot one with neither has gone cold. by is whose work it is, when that's known (see Whose), grade how good, and baked and
# grew whose bread and crops are in it (see Trades). Staff carry one record the same, their walker's plate.

# What a plate takes from its food's stamp and gives back to it.
const KEEPS := [Ages.HOME, "by", "grade", "baked", "grew"]


# A plate of each of these, made today, with extra on every one.
static func of(dishes_in: Array, extra := {}) -> Array:
	return dishes_in.map(func(dish): return {"dish": dish, "day": Ages.today}.merged(extra, true))


# A plate of this from a Bag.take record.
static func from_food(dish: String, food: Dictionary) -> Dictionary:
	var out := {"dish": dish, "day": Ages.day_of(food)}
	for key in KEEPS:
		if food.has(key):
			out[key] = food[key]
	return out


# The dishes in someone's hands, one a plate, in order.
static func dishes(person: Dictionary) -> Array:
	return person.get("plates", []).map(func(plate): return plate.dish)


# Which of these to hand over for the dish, or -1 when none can be served: the hot one going cold first, or for a cold dish the
# oldest.
static func next(plates: Array, dish: String) -> int:
	if Dishes.is_hot(dish):
		return Kitchen.soonest_cold(plates, dish)
	var out := -1
	for i in plates.size():
		if plates[i].dish == dish and (out < 0 or Ages.day_of(plates[i]) < Ages.day_of(plates[out])):
			out = i
	return out


# The stamp it goes back into storage with. A hot one's never hotter than it was.
static func like(plate: Dictionary) -> Dictionary:
	var out := {"day": Ages.day_of(plate)}
	if Dishes.is_hot(plate.dish):
		out["hot"] = Hot.into_hotbox(plate)
	for key in KEEPS:
		if plate.has(key):
			out[key] = plate[key]
	return out


# A save from before had the dishes' names in plates, with old_plates which were from yesterday, home_plates which were made
# here, and warm how hot each hot one was. day is the save's.
static func fill_old(person: Dictionary, day: int) -> void:
	if person.has("plates"):
		var old := _list(person, "old_plates")
		var home := _list(person, "home_plates")
		var warm := _list(person, "warm")
		var out := []
		for plate: Variant in _list(person, "plates"):
			if plate is Dictionary and plate.get("dish") is String and Dishes.is_dish(plate.dish):
				# Whatever isn't what it should be goes.
				for field in ["day", "cold_at", "dries"]:
					if plate.has(field) and not (plate[field] is int or plate[field] is float):
						plate.erase(field)
				if plate.has("by") and not plate.by is String:
					plate.erase("by")
				if Trades.grade_of(plate) == 0:
					plate.erase("grade")
				for part: String in Trades.PARTS:
					if Trades.part_of(plate, part).is_empty():
						plate.erase(part)
				if not plate.has("day"):
					plate["day"] = day
				out.append(plate)
			if not plate is String or not Dishes.is_dish(plate):
				continue
			var one := {"dish": plate, "day": day - 1 if plate in old else day}
			old.erase(plate)
			if plate in home:
				one[Ages.HOME] = true
				home.erase(plate)
			var which := warm.find_custom(func(hot): return hot is Dictionary and hot.get("dish") == plate)
			if which >= 0:
				one.merge(warm.pop_at(which))
			out.append(one)
		person.plates = out
	for field in ["old_plates", "home_plates", "warm"]:
		person.erase(field)


static func _list(person: Dictionary, field: String) -> Array:
	return person[field].duplicate() if person.get(field) is Array else []
