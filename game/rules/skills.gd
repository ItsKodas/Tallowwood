class_name Skills
extends RefCounted

# What staff have learnt. Everyone on staff has hours in four AREAS, on their entry in state.staff as skill, {area: hours}, and the hours
# get them from one of STEPS to the next. They learn where they get something done (Staff.did), and are quicker at it for it. An Old hand in
# the kitchen also makes Good food (Trades) of any dish one of us has made Good.
# state.showed is {dish: [the ids of the players who've made a Good one, each once, the first in front]}.

const COUNTER := "counter"
const KITCHEN := "kitchen"
const STOCK := "stock"
const GARDEN := "garden"
const AREAS := [COUNTER, KITCHEN, STOCK, GARDEN]
const NAMES := {COUNTER: "Counter", KITCHEN: "Kitchen", STOCK: "Stock", GARDEN: "Garden"}
# Where someone with that job does most of it. Whatever's needed is all of them.
const OF_JOB := {"counter": COUNTER, "prep": KITCHEN, "stocker": STOCK, "farmhand": GARDEN}

# What everyone's told as someone gets to a step: their name, the step and one of these, then what it does for them.
const _AT := {COUNTER: "at the counter", KITCHEN: "in the kitchen", STOCK: "with the stock", GARDEN: "in the garden"}
const _DOES := {COUNTER: "They're quicker to serve.", KITCHEN: "They're quicker over each lot.", STOCK: "They're quicker on their feet with it.", GARDEN: "They're quicker on their feet out there."}
const _OLD_COOK := "They can make Good %s."
const _OLD_COOK_YET := "Once one of you makes a dish Good, they can too."
# To whoever's just made a dish Good for the first time, with an Old hand in the kitchen: their name, and the dish.
const SAW := "%s can make Good %s now, thanks to you."

const STEPS := ["New", "Learning", "Handy", "Solid", "Old hand"]
const OLD_HAND := 4
# How many hours in an area get them to each step.
const NEEDS := [0.0, 10.0, 40.0, 90.0, 160.0]

# The most hours that count for getting something done at their own job, with the waits before and after it.
const WAITS := 3.0

# By step, from New: how long they take to see who's at the counter, how long over a lot at a prep table, and how fast they walk with stock or in
# the garden.
const SERVES := [2.5, 2.25, 2.0, 1.75, 1.5]
const MAKES := [45.0, 42.75, 40.5, 38.25, 36.0]
const WALKS := [2.1, 2.2, 2.3, 2.4, 2.5]


static func hours(one: Dictionary, area: String) -> float:
	return one.get("skill", {}).get(area, 0.0)


# Which of STEPS they're on in an area.
static func step(one: Dictionary, area: String) -> int:
	return step_at(hours(one, area))


static func step_at(had: float) -> int:
	var out := 0
	# A hair over, as hours are added up a bit at a time.
	while out < OLD_HAND and had + 0.001 >= NEEDS[out + 1]:
		out += 1
	return out


# How far through that step they are, from 0 to 1.
static func progress(one: Dictionary, area: String) -> float:
	var at := step(one, area)
	return 1.0 if at == OLD_HAND else clampf((hours(one, area) - NEEDS[at]) / (NEEDS[at + 1] - NEEDS[at]), 0.0, 1.0)


# Their area by their job, or for Whatever's needed the one they've the most hours in.
static func area_of(one: Dictionary) -> String:
	if OF_JOB.has(one.get("job", "")):
		return OF_JOB[one.job]
	return AREAS.reduce(func(best, area): return area if hours(one, area) > hours(one, best) else best)


# What everyone's told when someone gets to a new step.
static func up_words(state: Dictionary, name: String, area: String, at: int) -> String:
	var now: String = ["new", "learning the ropes", "pretty handy", "a solid hand", "an old hand"][at]
	var does: String = _DOES[area]
	if area == KITCHEN and at == OLD_HAND:
		var goods := makes(state)
		does = _OLD_COOK_YET if goods.is_empty() else _OLD_COOK % Things.names(goods)
	return "%s's %s %s now. %s" % [Names.first_of(name), now, _AT[area], does]


# "old hand in the kitchen"
static func in_words(one: Dictionary, area: String) -> String:
	return "%s %s" % [STEPS[step(one, area)].to_lower(), _AT[area]]


# What an Old hand in the kitchen makes Good, in words.
static func makes(state: Dictionary) -> Array:
	return Dishes.RECIPES.keys().filter(func(dish): return Dishes.is_dish(dish) and state.get("showed", {}).has(dish)).map(func(dish): return Promotion.said_words(dish))


# How long they've put in altogether.
static func in_all(one: Dictionary) -> float:
	return AREAS.reduce(func(sum, area): return sum + hours(one, area), 0.0)


static func serves_after(one: Dictionary) -> float:
	return SERVES[step(one, COUNTER)]


static func makes_in(one: Dictionary) -> float:
	return MAKES[step(one, KITCHEN)]


static func walks(one: Dictionary, area: String) -> float:
	return WALKS[step(one, area)]


# Where the time goes, of the areas they got something done in: all to their job's if it's one of them, as a quiet moment's restocking doesn't
# make a Counter hand any less of one. Else it's split evenly.
static func learns(one: Dictionary, did: Array) -> Array:
	var own: String = OF_JOB.get(one.get("job", ""), "")
	return [own] if own in did else did


# Whether that's their own job. A Prep hand who helps with the stock has only an hour of it, and what they've waited is still for the kitchen.
static func is_own(one: Dictionary, areas: Array) -> bool:
	return not OF_JOB.has(one.get("job", "")) or OF_JOB[one.job] in areas


# Their skill after this long, split evenly between these areas.
static func worked(skill: Dictionary, did: Array, long: float) -> Dictionary:
	var out := skill.duplicate()
	for area: String in did:
		out[area] = minf(out.get(area, 0.0) + long / did.size(), NEEDS[OLD_HAND])
	return out


# Whether what they make of a dish is Good: they're an Old hand, and one of us has shown how.
static func makes_good(state: Dictionary, one: Dictionary, dish: String) -> bool:
	return Dishes.is_dish(dish) and state.get("showed", {}).has(dish) and step(one, KITCHEN) == OLD_HAND


# The players who've made a Good one of this, who we've still a name for.
static func shown_by(state: Dictionary, dish: String) -> Array:
	var out := []
	for by: String in state.get("showed", {}).get(dish, []):
		var id := Whose.now(state, by)
		if not id in out and Whose.name_of(state, id) != "":
			out.append(id)
	return out


# As a save opens: one from before this has staff who've been at it a while, so they're Learning at their job, or at the counter for Whatever's
# needed. Whatever isn't what it should be in a damaged one goes.
static func drop_bad(state: Dictionary) -> void:
	var staff: Variant = state.get("staff", {})
	for one: Variant in staff.values() if staff is Dictionary else []:
		if not one is Dictionary:
			continue
		if not one.has("skill"):
			one.skill = {OF_JOB.get(one.get("job", ""), COUNTER): NEEDS[1]}
			continue
		var good := {}
		for area: String in AREAS if one.skill is Dictionary else []:
			var had: Variant = one.skill.get(area)
			if (had is float or had is int) and is_finite(had) and had > 0.0:
				good[area] = minf(had, NEEDS[OLD_HAND])
		one.skill = good
	var showed := {}
	var was: Variant = state.get("showed")
	for dish: Variant in was if was is Dictionary else {}:
		if dish is String and Dishes.is_dish(dish) and was[dish] is Array:
			showed[dish] = was[dish].filter(func(by): return by is String and by != "")
	state.showed = showed
