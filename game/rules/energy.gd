class_name Energy
extends RefCounted

# How worn out hard work leaves someone, and what puts it right: a sit-down, something to eat, and in the end only sleep. The host counts it (see
# Resting), and state.energy is {name: {now, top, woke, boost, left, had, drinks, is_fed}}, which is saved:
#
# now is what they've left, up to top, out of FULL. top comes down through the day, food puts some of it back, and it never goes past woke, what the
# night left them with. boost is how many times as fast they're resting, for left more seconds, and had what did it: a "meal",
# a "snack" or a "drink". drinks is how many drinks they've had today, and is_fed whether today's first bite or drink has cleared their head.
#
# It only ever makes them slower: see slowness. Being groggy, for a bit after they get up, does the same, and is person.sore_until with how strong it
# is in person.groggy. It can all be turned off for a land (state.tiring), and then people are only sore, as they were before any of this.
#
# All its seconds are the clock's, 60 to an hour, so a nap rests them for as long as the clock says.

const FULL := 100.0
# What a second of swinging takes, chopping or mining and building or digging. Everything else is free.
const HEAVY := 0.40
const MEDIUM := 0.25

# What comes back a second with a full top, by what they're doing. A lower top slows it as much.
const STANDING := 0.15
const SITTING := 1.2
const LYING := 1.2
const IN_BED := 1.6
# And how many times as fast after food, for how long, in seconds.
const MEAL := 2.5
const MEAL_LASTS := 240.0
const MEAL_WITH_FRIEND := 360.0
const SNACK := 1.5
const SNACK_LASTS := 60.0
# How near a friend has to be sitting to be eating with them, in tiles.
const TOGETHER := 4.0

# What the top loses in an hour awake, by day and from LATE, and for this much used.
const TOP_AN_HOUR := 2.5
const TOP_AN_HOUR_LATE := 8.0
const TOP_FOR_USED := 20.0
const TOP_LEAST := 20.0
# What food gives it back. From EVENING it does half as much, and from LATE a tenth.
const LIFTS := {"meal": 15.0, "snack": 4.0, "drink": 3.0}
const DRINKS := 3
const EVENING := 18.0
const LATE := 22.0

# Worn out from here down, and how much of their pace is left at the worst of it.
const WORN_FROM := 40.0
const SLOWEST := 0.7

# How each night leaves someone: their top, when they stop being groggy, and how strong it is. Anyone let off it wakes up as FRESH.
const NIGHTS := {
	"bed": {"top": 100.0, "until": 6.5, "groggy": 0.5},
	"swag": {"top": 90.0, "until": Day.SORE_AFTER_SWAG, "groggy": 1.0},
	"ground": {"top": 80.0, "until": 10.0, "groggy": 1.0},
	"out": {"top": 75.0, "until": 12.0, "groggy": 1.0},
	"fresh": {"top": 100.0, "until": 0.0, "groggy": 1.0},
}
# How long each leaves them sore instead, with it all turned off.
const SORE := {"swag": Day.SORE_AFTER_SWAG, "ground": Day.SORE_AFTER_GROUND, "out": Day.SORE_ALL_DAY}
# The least anyone joining part way through a day starts with.
const JOINS_WITH := 75.0

# What can be eaten as it is. Meals are every dish, and everything that's been baked with a filling. Nothing raw that shouldn't be is here.
const SNACKS := ["strawberries", "tomatoes", "radishes", "lettuces", "pineapples", "loaves", "watermelons"]

const FIRST_TIME := "You're knackered. Have a sit-down or something to eat."
const OFF := "Nobody gets tired here."
const NOT_FOOD := "You can't eat that."
const NOTHING_TO_EAT := "Pick some food on your hotbar to eat it, or stand by your water tank for a drink."
const TIP := "How much energy you've got left. The dark end comes back with sleep, and some of it with food."
const EAT := "Eat it to rest faster for %s"
const EAT_LIFTS := "Eat it: room for %d more energy, and rest faster for %s"
const DRINK := "Have a drink"
const ATE_THEIRS := "You ate %s's %s."
const ATE_YOURS := "%s ate your %s."
const TOGETHER_WORDS := "Eating with %s. It'll keep you going longer."


static func is_on(state: Dictionary) -> bool:
	return state.get("tiring", true) != false


# How someone starts a day, or a land that's never counted it, by a row of NIGHTS.
static func fresh(top := FULL) -> Dictionary:
	return {"now": top, "top": top, "woke": top, "boost": 1.0, "left": 0.0, "had": "", "drinks": 0, "is_fed": false}


# The same for someone who joins at this hour: as if they'd been up since dawn doing nothing much.
static func joining(hour: float) -> Dictionary:
	var top := maxf(FULL - _fades(Day.STARTS, hour), JOINS_WITH)
	return fresh(FULL).merged({"now": top, "top": top}, true)


static func of(state: Dictionary, name: String) -> Dictionary:
	var one: Variant = state.get("energy", {}).get(name)
	return one if one is Dictionary else fresh()


# What it is, "meal" or "snack", or "" for what can't be eaten.
static func kind_of(item: String) -> String:
	return "meal" if Dishes.is_dish(item) or Pastries.is_baked(item) else "snack" if item in SNACKS else ""


# How groggy they are, from 0 to 1.
static func groggy(state: Dictionary, name: String) -> float:
	var person: Dictionary = state.get("people", {}).get(name, {})
	if state.get("hour", 0.0) >= person.get("sore_until", 0.0):
		return 0.0
	var how: float = clampf(person.get("groggy", 1.0), 0.0, 1.0)
	# With it turned off, a bed never did it.
	return how if is_on(state) or how >= 1.0 else 0.0


# How worn out this much left is, from 0 before there's anything to feel, to 1.
static func worn(now: float) -> float:
	return clampf(inverse_lerp(WORN_FROM, 0.0, now), 0.0, 1.0)


# How much slower they are for all of it, from 0 to 1: the worst of the two, never both.
static func slowness(state: Dictionary, name: String) -> float:
	return maxf(groggy(state, name), worn(of(state, name).now) if is_on(state) else 0.0)


# How much of their walking pace they've left. With it turned off, sore only ever slowed a swing.
static func pace(state: Dictionary, name: String) -> float:
	return lerpf(1.0, SLOWEST, slowness(state, name)) if is_on(state) else 1.0


# What the top loses being up from one hour to another.
static func _fades(from: float, to: float) -> float:
	return maxf(minf(to, LATE) - from, 0.0) * TOP_AN_HOUR + maxf(to - maxf(from, LATE), 0.0) * TOP_AN_HOUR_LATE


# How they are after some time: from one hour to another, resting at rests (one of STANDING and the rest).
static func after(one: Dictionary, from: float, to: float, rests: float, is_asleep: bool) -> Dictionary:
	var out := one.duplicate()
	if not is_asleep:
		out.top = maxf(out.top - _fades(from, to), minf(out.top, TOP_LEAST))
	var seconds := (to - from) * Day.SECONDS_AN_HOUR
	var quick := minf(out.left, seconds)
	out.now = minf(out.now + rests * out.top / FULL * (quick * out.boost + seconds - quick), out.top)
	out.left -= quick
	if out.left <= 0.0:
		out.merge({"boost": 1.0, "left": 0.0, "had": ""}, true)
	return out


# The same after work that takes this much out of them.
static func used(one: Dictionary, much: float) -> Dictionary:
	var out := one.duplicate()
	var takes := minf(much, out.now)
	out.now -= takes
	out.top = maxf(out.top - takes / TOP_FOR_USED, minf(out.top, TOP_LEAST))
	out.now = minf(out.now, out.top)
	return out


# The same after a "meal", a "snack" or a "drink".
static func fed(one: Dictionary, kind: String, hour: float) -> Dictionary:
	var out := one.duplicate()
	if kind == "drink":
		out.drinks += 1
	if kind != "drink" or out.drinks <= DRINKS:
		out.top = maxf(minf(out.top + lifts(kind, hour), out.woke), out.top)
	var boost := MEAL if kind == "meal" else SNACK
	# The best one counts: a drink on top of lunch doesn't end lunch.
	if boost >= out.boost:
		# Washing something down isn't the end of eating it.
		var had := kind if kind != "drink" or out.had == "" else out.had as String
		out.merge({"boost": boost, "left": MEAL_LASTS if kind == "meal" else SNACK_LASTS, "had": had}, true)
	out.is_fed = true
	return out


# What one of those puts back on the top at this hour.
static func lifts(kind: String, hour: float) -> float:
	return LIFTS[kind] * (0.1 if hour >= LATE else 0.5 if hour >= EVENING else 1.0)


# What eating one of these would do for someone now, for the hint, or "" if it can't be eaten.
static func words(state: Dictionary, name: String, item: String) -> String:
	var kind := kind_of(item)
	if kind == "" or not is_on(state):
		return ""
	var one := of(state, name)
	var time := "4 minutes" if kind == "meal" else "a minute"
	var much := roundi(fed(one, kind, state.hour).top - one.top)
	return EAT_LIFTS % [much, time] if much > 0 else EAT % time


# Opening a save. One from before any of this starts everyone off fresh.
static func fill_in(state: Dictionary) -> void:
	var all: Variant = state.get("energy")
	var good := {}
	for name: String in state.people:
		if not all is Dictionary:
			good[name] = fresh()
		elif all.get(name) is Dictionary:
			good[name] = _mended(all[name])
	state.energy = good


static func _mended(one: Dictionary) -> Dictionary:
	var out := fresh()
	for field: String in out:
		var had: Variant = one.get(field)
		if typeof(had) == typeof(out[field]) and (not had is float or is_finite(had)):
			out[field] = had
	out.woke = clampf(out.woke, TOP_LEAST, FULL)
	out.top = clampf(out.top, TOP_LEAST, out.woke)
	out.now = clampf(out.now, 0.0, out.top)
	out.boost = clampf(out.boost, 1.0, MEAL)
	out.left = clampf(out.left, 0.0, MEAL_WITH_FRIEND)
	return out
