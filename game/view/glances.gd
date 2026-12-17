class_name Glances
extends RefCounted

# Strangers look about as they go: now and then at something in front of them, more often at what we've made than anything
# else. It's only looked at, so every PC works it out for itself.

# Seconds between one glance and the next, and how long each lasts.
const EVERY := Vector2(2.0, 6.0)
const LASTS := Vector2(0.6, 1.5)
# How far off they notice anything, in cells.
const SEES := 7.0
# How much they'd rather look at each. Our sign and garden first, as it's ours.
const OURS := 3.0
const MOVING := 2.0
const BUILT := 1.0
# Travellers look about this much more often, and farmers find the garden this much more worth a look.
const TRAVELLERS := 0.6
const FARMERS_SOIL := 2.0
# How many lift a hand to a truck going past at dusk, so a crowd doesn't wave as one.
const WAVES := 0.25


# Something within sight in front of them, from things ([{at, worth}]), the worthier the likelier. Its spot, or null.
# How often a stranger of this kind looks about. Travellers look about most.
static func every(kind: String) -> Vector2:
	return EVERY * (TRAVELLERS if kind == "traveller" else 1.0)


# What someone of this kind finds worth a look: a farmer looks at the garden twice as much.
static func worth(one: Dictionary, kind: String) -> float:
	return one.worth * (FARMERS_SOIL if kind == "farmer" and one.get("what", "") == "soil" else 1.0)


static func pick(at: Vector2, facing: float, things: Array, luck: RandomNumberGenerator, kind := "") -> Variant:
	var seen := []
	var all := 0.0
	for one in things:
		var spot: Vector2 = one.at
		if spot.distance_to(at) > SEES or spot.is_equal_approx(at):
			continue
		if absf(angle_difference(facing, (spot - at).angle())) > Person.SEES_TO:
			continue
		seen.append(one)
		all += worth(one, kind)
	if seen.is_empty():
		return null
	var pick_at := luck.randf() * all
	for one in seen:
		pick_at -= worth(one, kind)
		if pick_at <= 0.0:
			return one.at
	return seen[-1].at


# Whether this one waves at this truck, if they see it. Every PC agrees, though it's only looked at.
static func waves_at(id: int, vehicle_id: int) -> bool:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([id, vehicle_id, "wave"])
	return luck.randf() < WAVES
