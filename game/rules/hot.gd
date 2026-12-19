class_name Hot
extends RefCounted

# Hot food's second clock: how long it stays hot. A hot slot is {item, count, day, hot}, hot being the game hour it dries out
# in a hotbox. Plates in hands run on the cook clock instead (Ages.cook_now), which is never hurried at night.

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
		return "Gone cold. It can't be served. Throw it in a bin."
	var left := float(slot.hot) - Ages.now
	if left > 1.0:
		return "Keeps hot here for about %d more hours." % int(left)
	return "Dries out within the hour."
