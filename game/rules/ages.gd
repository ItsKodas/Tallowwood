class_name Ages
extends RefCounted

# Food keeps for a while, then goes off. Lives are in game hours (Day.SECONDS_AN_HOUR real seconds each). A slot that holds food can
# carry {day, off, at}: the day it was made or picked, the game hour it goes off, and where it's been kept. Dishes carry only the
# day. Food with none of these counts as fresh today.

const _LIVES := {
	# Long enough that whichever's ripe first is still good once the slowest thing it goes in a dish with is ripe too.
	"lettuces": {"shelf": 144.0, "fridge": 288.0},
	"radishes": {"shelf": 144.0, "fridge": 288.0},
	"strawberries": {"shelf": 144.0, "fridge": 288.0},
	"tomatoes": {"shelf": 168.0, "fridge": 336.0},
	"loaves": {"shelf": 96.0, "fridge": 192.0},
	"wraps": {"shelf": 96.0, "fridge": 192.0},
	"pumpkins": {"shelf": 240.0, "fridge": 240.0},
	"pineapples": {"shelf": 240.0, "fridge": 240.0},
	"potatoes": {"shelf": 240.0, "fridge": 240.0},
	"beetroot": {"shelf": 240.0, "fridge": 288.0},
	"sweet_corn": {"shelf": 144.0, "fridge": 288.0},
	"sweet_potatoes": {"shelf": 240.0, "fridge": 240.0},
	"watermelons": {"shelf": 240.0, "fridge": 240.0},
	"wings": {"shelf": 24.0, "fridge": 72.0},
	"butter": {"shelf": 48.0, "fridge": 240.0},
	"butter_dough": {"shelf": 24.0, "fridge": 72.0},
	"plain_dough": {"shelf": 24.0, "fridge": 72.0},
}
# With every baked pastry's (see Pastries.LIFE).
static var LIVES: Dictionary = _LIVES.merged(Pastries.lives())
# Made food that keeps by nights, like a dish, not by hours: a lot of cut chips.
const NIGHTS := ["cut_chips"]
const ROTTEN := "rotten_food"
# Food made here, from our own oven (and, later, our own pastry), carries HOME: true in its stamp, so it never stacks with
# bought food and keeps the mark through every move. Drivers tip HOME_TIP for each one they buy, on top of its price.
const HOME := "home"
const HOME_TIP := 1
const BURNT := "burnt_food"
# Hours left at or under which food is to be used today, and on the turn.
const TODAY_HOURS := 24.0
const TURN_HOURS := 8.0

# The clock every PC reads: the game day, and Pages.now.
static var today := 0
static var now := 0.0
# Real seconds of play, as the host last said, which fryers and hot plates run on. Never hurried at night.
static var cook_now := 0.0
# What set_clock last gave it. A PC creeps no further than this and two clock changes, in case changes stop coming.
static var _said := 0.0


static func set_clock(state: Dictionary) -> void:
	today = int(state.day)
	now = Pages.now(state)
	_said = state.get("cook_clock", 0.0)
	cook_now = _said


# Between clock changes each PC keeps the cook clock going by its own frames; the next change snaps it back to the host's.
static func creep(seconds: float) -> void:
	cook_now = minf(cook_now + seconds, _said + 2.0 * Homestead.CLOCK_SECONDS)


# How many hours the item lasts at a place. A place with no row (a freezer, for now) lasts as long as a fridge.
static func life(item: String, at: String) -> float:
	return LIVES[item].get(at, LIVES[item].fridge)


# A dish, or a lot of cut chips: kept by the night. They only carry the day they were made.
static func by_nights(item: String) -> bool:
	return Dishes.is_dish(item) or item in NIGHTS


# Rotten or burnt: waste, thrown in a bin, never stocked, and never of any day.
static func is_waste(item: String) -> bool:
	return item == ROTTEN or item == BURNT


# A slot or a Bag.take record of food made here.
static func is_home(slot: Dictionary) -> bool:
	return slot.get(HOME, false) == true


# How many of Bag.take's records' goods were made here.
static func home_count(took: Array) -> int:
	return took.reduce(func(sum, record): return sum + (int(record.get("count", 0)) if is_home(record) else 0), 0)


static func is_food(item: String) -> bool:
	return LIVES.has(item) or by_nights(item)


# Where something is kept, for its life: a fridge, a freezer, a hotbox, or anywhere else.
static func place_of(what: String) -> String:
	if what == "fridge":
		return "fridge"
	if what == "hotbox":
		return "hotbox"
	if what == "freezer":
		return "freezer"
	return "shelf"


static func day_of(slot: Dictionary) -> int:
	return int(slot.get("day", today))


# What food just made or picked gets.
static func stamp(item: String, at: String, day := -1) -> Dictionary:
	var made := today if day < 0 else day
	if by_nights(item):
		return {"day": made}
	if not LIVES.has(item):
		return {}
	return {"day": made, "off": now + life(item, at), "at": at}


# The slot's stamp, rated for a new place: the share of its life left stays the same.
static func moved(slot: Dictionary, to: String) -> Dictionary:
	var item: String = slot.get("item", "")
	if by_nights(item):
		return {"day": day_of(slot)}
	if not LIVES.has(item):
		return {}
	if not slot.has("off"):
		return stamp(item, to, day_of(slot))
	var at: String = slot.get("at", "shelf")
	# Food already past its off stays past it (no clamp); the host's Ageing pass turns it rotten on its next run.
	var share_left: float = (float(slot.off) - now) / life(item, at)
	return {"day": day_of(slot), "off": now + share_left * life(item, to), "at": to}


# Whether food as old as a goes off before as much of it as old as b.
static func goes_before(item: String, a: Dictionary, b: Dictionary) -> bool:
	if Dishes.is_hot(item):
		return a.get("hot", 0.0) < b.get("hot", 0.0)
	return day_of(a) < day_of(b) if by_nights(item) else share_left(item, a) < share_left(item, b)


# How far apart two ages are: nights for what's kept by the night, and otherwise a share of its time.
static func gap(item: String, a: Dictionary, b: Dictionary) -> float:
	return absf(day_of(a) - day_of(b)) if by_nights(item) else absf(share_left(item, a) - share_left(item, b))


# Whether two ages are as good as the same, for choosing between them: hot food drying within the hour of each other, and otherwise
# as near as Bag puts together.
static func as_fresh(item: String, a: Dictionary, b: Dictionary) -> bool:
	return absf(a.get("hot", 0.0) - b.get("hot", 0.0)) < 1.0 if Dishes.is_hot(item) else gap(item, a, b) <= Bag.NEAR


# How much of its time food that keeps by the hour has left, which is the same wherever it's put next.
static func share_left(item: String, stamp_is: Dictionary) -> float:
	return (float(stamp_is.off) - now) / life(item, stamp_is.get("at", "shelf")) if stamp_is.has("off") and LIVES.has(item) else 1.0


# Of two stamps, the worse: the earlier day, the earlier time it goes off and the earlier time it dries out (no hot is cold).
# The place stays the first's.
static func older(a: Dictionary, b: Dictionary) -> Dictionary:
	var got := {"day": mini(day_of(a), day_of(b))}
	if a.has("off") and b.has("off"):
		got["off"] = minf(a.off, b.off)
	elif a.has("off") or b.has("off"):
		got["off"] = a.off if a.has("off") else b.off
	if a.has("at"):
		got["at"] = a.at
	elif b.has("at"):
		got["at"] = b.at
	if a.has("hot") or b.has("hot"):
		got["hot"] = minf(a.get("hot", 0.0), b.get("hot", 0.0))
	# Made here only if both were.
	if is_home(a) and is_home(b):
		got[HOME] = true
	# Whose it is only if they're the same one's.
	if a.has("by") and a.by == b.get("by"):
		got["by"] = a.by
		var grade := mini(Trades.grade_of(a), Trades.grade_of(b))
		if grade > 0:
			got["grade"] = grade
	Trades.join_parts(got, a, b)
	return got


static func hours_left(slot: Dictionary) -> float:
	if slot.has("off"):
		return float(slot.off) - now
	var item: String = slot.get("item", "")
	if LIVES.has(item):
		return life(item, "shelf")
	return INF


# 0 fresh, 1 use it today, 2 on the turn, 3 rotten. A dish made today in a fridge is fresh; any other dish is to be used today.
# A hot dish is fresh while it's hot, and gone cold it's dull.
static func stage(slot: Dictionary, in_fridge := false) -> int:
	var item: String = slot.get("item", "")
	if is_waste(item):
		return 3
	if Dishes.is_hot(item):
		return 0 if Hot.slot_is_hot(slot) else 1
	if by_nights(item):
		return 0 if in_fridge and day_of(slot) >= today else 1
	if not LIVES.has(item):
		return 0
	var left := hours_left(slot)
	if left <= TURN_HOURS:
		return 2
	if left <= TODAY_HOURS:
		return 1
	return 0


# Where food lasts longest: "hotbox" for a hot dish, "fridge" for any other food kept by nights, the place with the longest life for an item that has lives, and "" when
# places tie or it isn't food that keeps.
static func best_place(item: String) -> String:
	if Dishes.is_hot(item):
		return "hotbox"
	if by_nights(item):
		return "fridge"
	if not LIVES.has(item):
		return ""
	var best := ""
	var longest := -1.0
	var tied := false
	for at in LIVES[item]:
		var hours: float = LIVES[item][at]
		if hours > longest:
			longest = hours
			best = at
			tied = false
		elif hours == longest:
			tied = true
	return "" if tied else best


# The words for food kept at a place ("" for hands and the like). Food that keeps better elsewhere is told so first, unless
# it's in a shop's storage, as nothing's sold out of a fridge; a dish's own time words already name the fridge. Hot food
# says how long it keeps hot in its hotbox (Hot.slot_words).
static func words(slot: Dictionary, place := "", in_shop := false) -> String:
	var item: String = slot.get("item", "")
	if item == ROTTEN:
		return "Rotten. Throw it in a bin."
	if item == BURNT:
		return "Burnt. Throw it in a bin."
	if Dishes.is_hot(item):
		return Hot.slot_words(slot)
	var in_fridge := place == "fridge"
	var best := best_place(item)
	if place != "" and not in_shop and best != "" and place != best and not by_nights(item):
		return "Keep it in a %s. " % best + _time_words(slot, in_fridge)
	return _time_words(slot, in_fridge)


static func _time_words(slot: Dictionary, in_fridge: bool) -> String:
	var item: String = slot.get("item", "")
	if by_nights(item):
		if in_fridge and day_of(slot) >= today:
			return "Keep it in a fridge. Good till tomorrow night."
		if in_fridge:
			return "Made yesterday. Goes off tonight."
		return "Goes off tonight unless it's in a fridge."
	if not LIVES.has(item):
		return ""
	var left := hours_left(slot)
	if left > 48.0:
		return "Good for about %d more days." % int(left / 24.0)
	if left > TODAY_HOURS:
		return "Good for about a day."
	if left > TURN_HOURS:
		return "Use it today."
	return "On the turn. Use it soon."


# How much of its time food has left, for the bar in FoodTip: {share, stage, words, advice}, or {} for what has no time to show
# (see words for those). share is 0 to 1 and stage is as stage's. A dish's is out of the two days a fridge gives it, so one left
# out starts at half.
static func left(slot: Dictionary, place := "", in_shop := false) -> Dictionary:
	var item: String = slot.get("item", "")
	var in_fridge := place == "fridge"
	if Dishes.is_hot(item):
		return Hot.slot_left(slot)
	if by_nights(item):
		var till_six := fposmod(6.0 - now, 24.0)
		var is_new := in_fridge and day_of(slot) >= today
		return {"share": clampf((till_six + (24.0 if is_new else 0.0)) / 48.0, 0.0, 1.0), "stage": stage(slot, in_fridge),
			"words": "Till tomorrow night" if is_new else "Till tonight", "advice": "" if in_fridge or day_of(slot) < today else "It keeps a day longer in a fridge."}
	if not LIVES.has(item):
		return {}
	var hours := hours_left(slot)
	var best := best_place(item)
	var words := "Use it soon"
	if hours > 48.0:
		words = "%d days" % int(hours / 24.0)
	elif hours > TODAY_HOURS:
		words = "About a day"
	elif hours > TURN_HOURS:
		words = "Use it today"
	return {"share": clampf(hours / life(item, slot.get("at", "shelf")), 0.0, 1.0), "stage": mini(stage(slot, in_fridge), 2), "words": words,
		"advice": "Keep it in a %s." % best if place != "" and not in_shop and best != "" and place != best else ""}


# How many in these slots won't last till 6:00 tomorrow, kept at this place. Produce counts when its hours left run out before the
# next 6:00; a dish counts unless it's in a fridge and was made today. Rotten food isn't counted: see rotten_in.
static func goes_off_soon(slots: Array, place: String) -> int:
	var hour := fmod(now, 24.0)
	var until := 6.0 - hour if hour < 6.0 else 30.0 - hour
	var total := 0
	for slot in slots:
		if slot == null:
			continue
		var item: String = slot.item
		if not is_food(item):
			continue
		for lot: Dictionary in Bag.lots_of(slot):
			if by_nights(item):
				if not (place == "fridge" and day_of(lot) >= today):
					total += lot.count
			elif hours_left(lot.merged({"item": item})) < until:
				total += lot.count
	return total


# How much rotten or burnt food is in these slots.
static func rotten_in(slots: Array) -> int:
	var total := 0
	for slot in slots:
		if slot != null and is_waste(slot.item):
			total += slot.count
	return total
