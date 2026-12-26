class_name Frying
extends RefCounted

# The fryer's rules. Nothing here ticks or writes: every stage, cue, alarm and next click is worked out from the stamps
# the host put on the fryer and a time on the cook clock (Ages.cook_now), so every PC gets the same at the same clock, and
# a view can fire a cue or an alarm when a threshold is crossed.
#
# A fryer build carries, both {} when empty and never null:
#   basket: {"food", "count", "in_by", "down_at", "down_by", "shaken_by"}
#       down_at (cook clock), down_by and shaken_by only once they've happened. No down_at means it's up.
#   hanging: {"item", "count", "cold_at"}: lifted and waiting, a dish, burnt or rotten food.
#   acts: how many actions it has had. last_by: who did the last.

# In seconds on the cook clock from lowering. A shake of -1 means it never needs one.
const FOODS := {
	"cut_chips": {"makes": "hot_chips", "said": "chips", "shake": 20.0, "cooked": 45.0, "over": 65.0, "burnt": 85.0},
	"cut_sweet_chips": {"makes": "sweet_chips", "said": "chips", "shake": 20.0, "cooked": 45.0, "over": 65.0, "burnt": 85.0},
	"wings": {"makes": "chicken_wings", "said": "wings", "shake": -1.0, "cooked": 75.0, "over": 95.0, "burnt": 115.0},
}
const BASKET := 4
# The smoke alarm beeps from this long before the food burns until this long after.
const ALARM_BEFORE := 10.0
const ALARM_AFTER := 5.0
# Smoke rises from overcooked until this long after it burns.
const SMOKES_AFTER := 20.0
# How well a batch went: see how_well.
const JUST_RIGHT := 6.0
const OVERCOOKED_WELL := 0.25
const UNSHAKEN := 0.4
# How far a hotbox can be, middle to middle, for a lifted batch to tip into it.
const HOTBOX_WITHIN := 2.5

const RAW := 0
const COOKED := 1
const OVERCOOKED := 2
const BURNT := 3

const SHAKE_WORDS := "Cooking. Shake it when the oil goes quiet"
const LIFT_WORDS := "Cooking. Lift it when the bubbling calms"
const EMPTY_WORDS := "Put cut chips or raw wings in the basket"


static func is_down(basket: Dictionary) -> bool:
	return basket.has("down_at")


static func seconds_in(basket: Dictionary, now: float) -> float:
	return now - float(basket.down_at) if is_down(basket) else 0.0


static func _times(basket: Dictionary) -> Dictionary:
	return FOODS.get(basket.get("food", ""), {})


static func stage(basket: Dictionary, now: float) -> int:
	var times := _times(basket)
	if times.is_empty() or not is_down(basket):
		return RAW
	var s := seconds_in(basket, now)
	if s >= times.burnt:
		return BURNT
	if s >= times.over:
		return OVERCOOKED
	if s >= times.cooked:
		return COOKED
	return RAW


static func needs_shake(basket: Dictionary) -> bool:
	return _times(basket).get("shake", -1.0) >= 0.0


# Chips that are still raw, past their shake time and not shaken yet.
static func is_shake_due(basket: Dictionary, now: float) -> bool:
	return (is_down(basket) and needs_shake(basket) and not basket.has("shaken_by") and stage(basket, now) == RAW
		and seconds_in(basket, now) >= _times(basket).shake)


# "" while up or empty, "busy" while raw, "thick" when a shake is due, "calm" once cooked, and "smoking" from overcooked
# until SMOKES_AFTER has passed since it burnt.
static func cue(basket: Dictionary, now: float) -> String:
	if not is_down(basket) or _times(basket).is_empty():
		return ""
	match stage(basket, now):
		RAW:
			return "thick" if is_shake_due(basket, now) else "busy"
		COOKED:
			return "calm"
	return "smoking" if smokes(basket, now) else ""


static func smokes(basket: Dictionary, now: float) -> bool:
	var at := stage(basket, now)
	return at == OVERCOOKED or (at == BURNT and seconds_in(basket, now) < _times(basket).burnt + SMOKES_AFTER)


# What a click would put in: the basket's food if it has one; else the hand slot's, if it can be fried; else cut chips if
# carried; else wings if carried; else "". carries is {item: count} over the hand, bar and bag.
static func food_to_put(held: String, carries: Dictionary, basket: Dictionary) -> String:
	var food: String = basket.get("food", "")
	if food != "":
		return food
	if FOODS.has(held):
		return held
	for each: String in FOODS:
		if carries.get(each, 0) > 0:
			return each
	return ""


# The one click (plan call 14): "take" with food hanging; in the oil, "shake" or "lift" when due, else "wait"; with the
# basket up, "put_in" while it isn't full and that food is carried, "lower" when it's full or none is carried, and
# "nothing" with an empty basket and nothing to put in. Raw food can't be lifted.
static func next(fryer: Dictionary, held: String, carries: Dictionary, now: float) -> String:
	var hanging: Dictionary = fryer.get("hanging", {})
	if hanging.get("count", 0) > 0:
		return "take"
	var basket: Dictionary = fryer.get("basket", {})
	if is_down(basket):
		# A lowered basket with no food in it can always be lifted, so it never gets stuck.
		if _times(basket).is_empty() or basket.get("count", 0) <= 0 or stage(basket, now) != RAW:
			return "lift"
		return "shake" if is_shake_due(basket, now) else "wait"
	var food := food_to_put(held, carries, basket)
	var has_more: bool = food != "" and (held == food or carries.get(food, 0) > 0)
	if basket.get("count", 0) <= 0:
		return "put_in" if has_more else "nothing"
	return "put_in" if basket.count < BASKET and has_more else "lower"


# Shown on hover and said on a click that has nothing to do. Only for when next gives "wait" or "nothing".
static func waiting_words(fryer: Dictionary, now: float) -> String:
	var basket: Dictionary = fryer.get("basket", {})
	if not is_down(basket):
		return EMPTY_WORDS
	if needs_shake(basket) and not basket.has("shaken_by") and stage(basket, now) == RAW:
		return SHAKE_WORDS
	return LIFT_WORDS


# Each basket this person lowered that wanted something between was and now, as [[id, "shake" or "lift"]], to be told once.
static func crossed(state: Dictionary, fryers: Array, name: String, was: float, now: float) -> Array:
	var out := []
	for id in fryers:
		var fryer: Variant = state.builds.get(id)
		var basket: Dictionary = fryer.get("basket", {}) if fryer is Dictionary else {}
		if not is_down(basket) or _times(basket).is_empty() or basket.get("down_by", "") != name:
			continue
		if stage(basket, now) == COOKED and stage(basket, was) == RAW:
			out.append([id, "lift"])
		elif is_shake_due(basket, now) and not is_shake_due(basket, was):
			out.append([id, "shake"])
	return out


# How long's left to do what a basket wants, for somebody with the Cook's clock: "25s to go", "best for 6s", "overcooks in 14s". "" while
# there's nothing to do, or once it's burnt.
static func left_words(basket: Dictionary, now: float) -> String:
	var times := _times(basket)
	if times.is_empty() or not is_down(basket):
		return ""
	var s := seconds_in(basket, now)
	match stage(basket, now):
		RAW:
			return "%ds to go" % ceili(times.cooked - s) if is_shake_due(basket, now) else ""
		COOKED:
			var best: float = times.cooked + JUST_RIGHT - s
			return "best for %ds" % ceili(best) if best > 0.0 else "overcooks in %ds" % ceili(times.over - s)
		OVERCOOKED:
			return "burns in %ds" % ceili(times.burnt - s)
	return ""


# All of it: "Shake in 12s", "Shake now, 25s to go", "Lift in 24s", "Lift now, best for 6s".
static func clock_words(basket: Dictionary, now: float) -> String:
	var times := _times(basket)
	if times.is_empty() or not is_down(basket) or stage(basket, now) == BURNT:
		return ""
	var s := seconds_in(basket, now)
	if stage(basket, now) != RAW:
		return "Lift now, " + left_words(basket, now)
	if is_shake_due(basket, now):
		return "Shake now, " + left_words(basket, now)
	if needs_shake(basket) and not basket.has("shaken_by"):
		return "Shake in %ds" % ceili(times.shake - s)
	return "Lift in %ds" % ceili(times.cooked - s)


# How well a batch went, 0 to 1, if it were lifted now. It's as good as it gets for JUST_RIGHT seconds, and down to half that as it
# overcooks. Overcooked it's never more than OVERCOOKED_WELL, and burnt it's nothing. UNSHAKEN comes off chips that weren't shaken.
# is_helped is when it's not whoever lowered it, and then it's at least Trades.HELPED_WELL till it overcooks, so lifting a friend's can't hurt. It doesn't make up
# for chips nobody shook.
static func how_well(basket: Dictionary, now: float, is_helped := false) -> float:
	var at := stage(basket, now)
	if at == RAW or at == BURNT:
		return 0.0
	var well := OVERCOOKED_WELL
	if at == COOKED:
		var times := _times(basket)
		var late := maxf(seconds_in(basket, now) - times.cooked - JUST_RIGHT, 0.0)
		well = 1.0 - 0.5 * late / (times.over - times.cooked - JUST_RIGHT)
		if is_helped:
			well = maxf(well, Trades.HELPED_WELL)
	if needs_shake(basket) and not basket.has("shaken_by"):
		well = maxf(well - UNSHAKEN, 0.0)
	return well


# Whether some of this dish is on its way out of the fryer: in the oil and not burnt yet, or lifted, hanging and still hot.
static func has_coming(fryer: Dictionary, dish: String, now: float) -> bool:
	var hanging: Dictionary = fryer.get("hanging", {})
	if hanging.get("item", "") == dish and hanging.get("count", 0) > 0 and float(hanging.get("cold_at", 0.0)) > now:
		return true
	var basket: Dictionary = fryer.get("basket", {})
	return is_down(basket) and _times(basket).get("makes", "") == dish and basket.get("count", 0) > 0 and stage(basket, now) != BURNT


static func is_alarming(basket: Dictionary, now: float) -> bool:
	var times := _times(basket)
	if times.is_empty() or not is_down(basket):
		return false
	var s := seconds_in(basket, now)
	return s >= times.burnt - ALARM_BEFORE and s < times.burnt + ALARM_AFTER


# [{"id", "at": Vector2, "zone"}], from the given fryer ids, so nothing goes through every build each frame. One for each
# zone with an alarming fryer (its lowest id's), and one for each alarming fryer outside every zone (zone 0).
static func alarms(state: Dictionary, fryers: Array, now: float) -> Array:
	var ids := fryers.duplicate()
	ids.sort()
	var out := []
	var zones_heard := {}
	for id in ids:
		var build: Variant = state.builds.get(id)
		if not build is Dictionary or build.get("what", "") != "fryer":
			continue
		if not is_alarming(build.get("basket", {}), now):
			continue
		var zone := Zones.zone_at(state, Zones.cell_of(state, build))
		if zone != 0:
			if zones_heard.has(zone):
				continue
			zones_heard[zone] = true
		out.append({"id": id, "at": Plot.middle_of(build), "zone": zone})
	return out


# Every finished hotbox within HOTBOX_WITHIN of the fryer, middle to middle, nearest first (the lower id first when two are
# as near). Only asked on a lift, so going through the builds is fine.
static func hotboxes_for(state: Dictionary, fryer: Dictionary) -> Array:
	var middle := Plot.middle_of(fryer)
	var near := []
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what != "hotbox" or build.get("left", 0) > 0:
			continue
		var far := middle.distance_to(Plot.middle_of(build))
		if far <= HOTBOX_WITHIN:
			near.append([far, id])
	near.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return near.map(func(pair): return pair[1])
