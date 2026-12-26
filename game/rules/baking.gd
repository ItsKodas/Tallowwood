class_name Baking
extends RefCounted

# The oven's and the hand mill's rules. Like Frying, nothing here ticks or writes: an oven's stage, and so whether it smells
# done or has burnt, is worked out from when the tray went in on the cook clock (Ages.cook_now), so every PC gets the same at
# the same clock and nothing is sent while it bakes.
#
# An oven build carries tray, {} when empty and never null: {"food", "count", "in_at", "in_by"}, what went in (a BAKES key),
# how many of what it makes are still in there, when it went in on the cook clock, and who put it in. One tray at a time. low is
# whoever put it in keeping a low flame (Perks.LOW_FLAME), so it takes LOW times as long to burn, slept that it stayed in overnight, and
# well how carefully it was baked (how_well), settled as the first of it comes out.
# acts is how many actions it has had, and last_by who did the last, as a fryer's.

# Keyed by what goes in, so more can be baked later (a raw tray of pastries in, pastries out). needs is how many go in a
# tray, gives how many come out, bakes how long it takes on the cook clock, and burns how long after it's done a tray left
# in burns. A game hour to bake, and three more before it burns, so whoever put it in has time to come back for it.
# Every raw tray of pastries goes on after the flour (see Pastries.bakes): a whole tray in, baked pastries out.
const _BAKES := {
	"flour": {"needs": 2, "makes": "loaves", "gives": 4, "bakes": 60.0, "burns": 180.0},
}
static var BAKES: Dictionary = _BAKES.merged(Pastries.bakes())
# What comes out of an oven, for is_home.
static var _MAKES: Dictionary = _made_by(BAKES)
# It smells done this long before it burns, or would without a low flame.
const SMELLS_BEFORE := 20.0
const LOW := 2.0

# How well a tray went goes by how soon it came out once it was done: as good as it gets for JUST_RIGHT seconds, then down to nothing at
# SPENT. A friend who takes yours out can't hurt it: it's at least Trades.HELPED_WELL for the seconds in HELPS_FOR. For pastries that's a while after
# they smell done, as that's when anybody else hears of it.
const JUST_RIGHT := 10.0
const SPENT := {"loaves": 60.0}
const PASTRY_SPENT := 30.0
const HELPS_FOR := {"loaves": 60.0}
const PASTRY_HELPS_FOR := 20.0

const EMPTY := 0
const BAKING := 1
const DONE := 2
const SMELLS := 3
const BURNT := 4

# The hand mill: each lot of TAKES ground gives GIVES. The handle goes round TURNS times a lot, and the host takes a lot no
# sooner than LEAST seconds on the cook clock after the same person's last, so a lot can't be had for nothing.
const MILL_TAKES := {"wheat": 2}
const MILL_GIVES := {"flour": 1}
const TURNS := 3.0
const LEAST := 1.0

const TOO_FAST := "Steady on, the stones are slipping"
const NO_WHEAT := "Out of wheat. Two sheaves make a bag of flour"


static func is_baking_food(item: String) -> bool:
	return BAKES.has(item)


# Whether this is made in our own oven, so it carries the home mark out of it (Ages.HOME).
static func is_home(item: String) -> bool:
	return _MAKES.has(item)


static func _made_by(bakes: Dictionary) -> Dictionary:
	var out := {}
	for bake in bakes.values():
		out[bake.makes] = true
	return out


static func _bake(tray: Dictionary) -> Dictionary:
	return BAKES.get(tray.get("food", ""), {})


static func done_at(tray: Dictionary) -> float:
	return float(tray.get("in_at", 0.0)) + float(_bake(tray).get("bakes", 0.0))


static func burns_at(tray: Dictionary) -> float:
	return done_at(tray) + float(_bake(tray).get("burns", 0.0)) * (LOW if tray.get("low", false) else 1.0)


static func stage(tray: Dictionary, now: float) -> int:
	if tray.get("count", 0) <= 0 or _bake(tray).is_empty():
		return EMPTY
	if now >= burns_at(tray):
		return BURNT
	# A low flame puts off the burning, and everyone still smells it as soon.
	if now >= done_at(tray) + float(_bake(tray).burns) - SMELLS_BEFORE:
		return SMELLS
	if now >= done_at(tray):
		return DONE
	return BAKING


# What comes out of it now: what it makes, or burnt food.
static func comes_out(tray: Dictionary, now: float) -> String:
	return Ages.BURNT if stage(tray, now) == BURNT else _bake(tray).get("makes", "")


# How well a tray went, 0 to 1, if it came out now. is_helped is when it's not whoever put it in who takes it out.
static func how_well(tray: Dictionary, now: float, is_helped := false) -> float:
	if tray.has("well"):
		return tray.well
	if tray.get("slept", false) or not stage(tray, now) in [DONE, SMELLS]:
		return 0.0
	var late := now - done_at(tray)
	var well := 1.0 - clampf((late - JUST_RIGHT) / (float(SPENT.get(_bake(tray).makes, PASTRY_SPENT)) - JUST_RIGHT), 0.0, 1.0)
	return maxf(well, Trades.HELPED_WELL) if is_helped and late <= float(HELPS_FOR.get(_bake(tray).makes, PASTRY_HELPS_FOR)) else well


# How long a tray has, for whoever can tell (Perks.BAKERS_CLOCK): "42s to go", "best for 6s", "burns in 24s", or "" when it's empty or burnt.
static func left_words(tray: Dictionary, now: float) -> String:
	match stage(tray, now):
		BAKING:
			return "%ds to go" % ceili(done_at(tray) - now)
		DONE, SMELLS:
			var best := done_at(tray) + JUST_RIGHT - now
			return "best for %ds" % ceili(best) if best > 0.0 and not tray.get("slept", false) else "burns in %ds" % ceili(burns_at(tray) - now)
	return ""


# {item: count} of what can be baked, over someone's hand, hotbar and bag.
static func carries(person: Dictionary) -> Dictionary:
	var out := {}
	for slot in Carry.everything(person):
		if slot != null and BAKES.has(slot.item):
			out[slot.item] = out.get(slot.item, 0) + int(slot.count)
	return out


# What a click would put in: the hand slot's, if a tray of it is carried, else the first a tray of which is carried, else "".
static func food_to_put(held: String, carries: Dictionary) -> String:
	if BAKES.has(held) and carries.get(held, 0) >= BAKES[held].needs:
		return held
	for food in carries:
		if carries[food] >= BAKES[food].needs:
			return food
	return ""


# The one click: "take" once it's done (or burnt), "wait" while it bakes, and empty, "put_in" with a tray's worth carried, or
# "nothing".
static func next(oven: Dictionary, held: String, carries: Dictionary, now: float) -> String:
	match stage(oven.get("tray", {}), now):
		BAKING:
			return "wait"
		EMPTY:
			return "put_in" if food_to_put(held, carries) != "" else "nothing"
	return "take"


# What hovering over an oven says, for the step next gives. clock is the steady cook clock for whoever can tell how long it has
# (Perks.BAKERS_CLOCK), or -1.
static func words(oven: Dictionary, next_step: String, held: String, carries: Dictionary, now: float, clock := -1.0) -> String:
	var tray: Dictionary = oven.get("tray", {})
	var left := left_words(tray, clock) if clock >= 0.0 else ""
	match next_step:
		"put_in":
			var food := food_to_put(held, carries)
			return "Click to put in a tray: %s" % Things.some(food, BAKES[food].needs)
		"wait":
			return "Still baking: %s%s" % [Things.ITEMS[_bake(tray).makes].name.to_lower(), ", " + left if left != "" else ""]
		"take":
			var some := Things.some(comes_out(tray, now), tray.count)
			match stage(tray, now):
				SMELLS:
					return "It smells done. Click to take out %s%s" % [some, ", " + left if left != "" else " before it burns"]
				BURNT:
					return "Burnt. Click to take out %s for the bin" % some
			return "Click to take out %s%s" % [some, ", " + left if left != "" else ""]
	var first: String = BAKES.keys()[0]
	return "Put in %s to bake %s, or a tray of pastries" % [Things.some(first, BAKES[first].needs), Things.some(BAKES[first].makes, BAKES[first].gives)]


# A tray that stayed in overnight. Nothing steps through the night, so whatever's in comes out of it just done, with its
# whole time to burn from dawn, and nobody's care to show for it. One that had already burnt stays burnt.
static func after_night(tray: Dictionary, now: float) -> Dictionary:
	if stage(tray, now) in [EMPTY, BURNT]:
		return tray
	var out := tray.merged({"in_at": now - float(_bake(tray).bakes), "slept": true}, true)
	# Even if some of it came out in good time.
	out.erase("well")
	out.erase("helped")
	return out


# Every oven id given whose tray has just crossed into done, smelling done or burnt between was and now: [[id, stage]], so
# each PC can tell it once, as the fryer's alarm is heard.
static func crossed(state: Dictionary, ovens: Array, was: float, now: float) -> Array:
	var out := []
	for id in ovens:
		var oven: Variant = state.builds.get(id)
		if not oven is Dictionary or oven.get("what", "") != "oven":
			continue
		var tray: Dictionary = oven.get("tray", {})
		var before := stage(tray, was)
		var after := stage(tray, now)
		if after != before and after in [DONE, SMELLS, BURNT]:
			out.append([id, after])
	return out
