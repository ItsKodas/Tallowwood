class_name Hot
extends RefCounted

# Hot food's second clock: how long it stays hot. A hot slot is {item, count, day, hot}, hot being the game hour it dries out
# in a hotbox. Plates in hands run on the cook clock instead (Ages.cook_now), which is never hurried at night.

# Hot food gone cold that no hotbox takes back.
const CANT_SERVE := "Gone cold. It can't be served. Throw it in a bin."
# In your hands, in real seconds on the cook clock.
const HANDS_SECONDS := 60.0
# In a hotbox, in game hours.
const HOTBOX_HOURS := 10.0


# The game hour food put in a hotbox now dries out.
static func in_hotbox() -> float:
	return Ages.now + HOTBOX_HOURS


# The cook clock's second a plate picked up now goes cold.
static func in_hands() -> float:
	return Ages.cook_now + HANDS_SECONDS


# Still hot in its hotbox. A slot with no hot is cold.
static func slot_is_hot(slot: Dictionary) -> bool:
	return float(slot.get("hot", 0.0)) > Ages.now


# What hovering over hot food in a hotbox says.
static func slot_words(slot: Dictionary) -> String:
	if not slot_is_hot(slot):
		return CANT_SERVE
	var left := float(slot.hot) - Ages.now
	if left > 1.0:
		var hours := int(left)
		return "Keeps hot here for about %d more %s." % [hours, "hour" if hours == 1 else "hours"]
	return "Dries out within the hour."


# For its bar, as Ages.left. Dried out has none: slot_words says what to do with it.
static func slot_left(slot: Dictionary) -> Dictionary:
	if not slot_is_hot(slot):
		return {}
	# Whatever's still in a hotbox at the end of the day goes off overnight.
	var till_end := Ages.today * 24.0 + Day.PASS_OUT - Ages.now
	var left := minf(float(slot.hot) - Ages.now, till_end)
	var hours := int(left)
	var words := "Under an hour" if left <= 1.0 else "Till tonight" if left == till_end else "%d %s" % [hours, "hour" if hours == 1 else "hours"]
	return _bar(left / HOTBOX_HOURS, words)


# The same for a hot plate in your hands. Gone cold, plate_words says what to do with it.
static func plate_left(plate: Dictionary) -> Dictionary:
	if not plate_is_hot(plate):
		return {}
	var left := float(plate.get("cold_at", 0.0)) - Ages.cook_now
	if plate.has("dries"):
		left = minf(left, (float(plate.dries) - Ages.now) * Day.SECONDS_AN_HOUR)
	return _bar(left / HANDS_SECONDS, "Hot")


static func _bar(share: float, words: String) -> Dictionary:
	return {"share": clampf(share, 0.0, 1.0), "stage": 0 if share > 0.4 else 1 if share > 0.15 else 2, "words": words, "advice": ""}


# How many of a hot dish are still hot in these slots. Use it for every count of a hot dish: Bag.count counts dried stacks
# too, which Bag.take never takes.
static func hot_count(slots: Array, dish: String) -> int:
	var total := 0
	for slot in slots:
		if slot != null and slot.item == dish and slot_is_hot(slot):
			total += slot.count
	return total


# How many hot dishes in a hotbox have dried out: they can't be served, so they're thrown out with the rotten food.
static func dried_in(build: Dictionary) -> int:
	if build.get("what", "") != "hotbox":
		return 0
	var total := 0
	for slot in build.get("slots", []):
		if slot != null and Dishes.is_hot(slot.item) and not slot_is_hot(slot):
			total += slot.count
	return total


# A plate taken out of a hotbox stack that dries at slot_hot, at now on the cook clock: hot for HANDS_SECONDS, and never past
# when its stack would have dried. A person's warm holds one of these, with its dish, for each hot dish in their hands. now is
# passed in: on the host it's state.cook_clock, never Ages.cook_now.
static func out_of_hotbox(slot_hot: float, now: float) -> Dictionary:
	return {"cold_at": now + HANDS_SECONDS, "dries": slot_hot}


# A plate in hand still hot: by the cook clock, and before its stack would have dried, if it came from one.
static func plate_is_hot(plate: Dictionary) -> bool:
	return float(plate.get("cold_at", 0.0)) > Ages.cook_now and (not plate.has("dries") or float(plate.dries) > Ages.now)


# Whether a hotbox takes a plate back: before its stack would have dried, or, for one never in a hotbox, while it's hot.
static func can_go_back(plate: Dictionary) -> bool:
	if plate.has("dries"):
		return float(plate.dries) > Ages.now
	return plate_is_hot(plate)


# The hour a plate put back in a hotbox dries out: its stack's, so moving it never makes it hotter. One never in a hotbox
# keeps the share of its minute it has left, of the hotbox's ten hours.
static func into_hotbox(plate: Dictionary) -> float:
	if plate.has("dries"):
		return float(plate.dries)
	return Ages.now + clampf((float(plate.get("cold_at", 0.0)) - Ages.cook_now) / HANDS_SECONDS, 0.0, 1.0) * HOTBOX_HOURS


# What hovering over a hot plate in your hands says.
static func plate_words(plate: Dictionary) -> String:
	if plate_is_hot(plate):
		return "Hot for a little while yet."
	if can_go_back(plate):
		return "Gone cold. A hotbox will take it back."
	return CANT_SERVE


# Someone holding a hot plate steams.
static func steams(person: Dictionary) -> bool:
	return person.get("warm", []).any(func(plate): return plate_is_hot(plate))
