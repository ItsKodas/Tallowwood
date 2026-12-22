class_name Smelting
extends RefCounted

# Melting copper at a furnace and pouring it into bars. Nothing here ticks or writes: see Furnaces for the host's side and
# FurnaceStrip for the work itself. Like an oven's tray, whether a bar's cool is worked out from the cook clock (Ages.cook_now),
# so every PC gets the same and nothing's sent while they cool.
#
# A furnace build carries pot, {} when empty: {"item", "bars", "melted"}, the bars it'll make (BARS, for now), how many
# are still in it, and how many of its QUARTERS have melted. moulds is the cook clock each full mould is cool at, first poured
# first, up to MOST. Both stay as they are for as long as nobody touches them. cools_for is the cook clock the last bar each
# person poured is cool at, {name: when}, so theirs can be said to them wherever they've got to.

const FURNACE := "furnace"
# What goes in, NEEDS of them to a bar in any mix, the first used up first, with WOOD burnt for each bar. Ore goes in as it's dug.
const MELTS: Array[String] = ["copper_bits", "copper_ore"]
const BARS := "copper_bars"
const NEEDS := 3
const WOOD := 1
# The most bars in one pot, and how many moulds there are.
const MOST := 4
const QUARTERS := 4
# The host melts a quarter and fills a mould no sooner than this after the last, in seconds on the cook clock.
const MELT_LEAST := 2.0
const POUR_LEAST := 1.0
# A game hour.
const COOLS := 60.0

const ON_IT := "%s is at the furnace"
const POT_FIRST := "Pour what's in the pot first."
const YOURS_ARE_COOL := "Your copper bars are cool."
const BARS_FIRST := "Take the bars out first."


static func is_furnace(build: Variant) -> bool:
	return build is Dictionary and build.what == FURNACE and build.get("left", 0) <= 0


static func pot(build: Dictionary) -> Dictionary:
	return build.get("pot", {})


static func moulds(build: Dictionary) -> Array:
	return build.get("moulds", [])


# A copy of cools_for, to change.
static func whose(build: Dictionary) -> Dictionary:
	return build.get("cools_for", {}).duplicate()


static func cool_ones(build: Dictionary, now: float) -> int:
	return moulds(build).filter(func(at): return at <= now).size()


# How far a mould's cooled, from 0 as it's poured to 1.
static func cooled(cool_at: float, now: float) -> float:
	return clampf(1.0 - (cool_at - now) / COOLS, 0.0, 1.0)


# How many bars there's enough for. has is how many of an item there are to hand.
static func can_load(has: Callable) -> int:
	return clampi(mini(_copper(has) / NEEDS, has.call("wood") / WOOD), 0, MOST)


static func _copper(has: Callable) -> int:
	return MELTS.reduce(func(sum, item): return sum + has.call(item), 0)


# What this many bars use up, from what there is. Short of enough, the rest is asked for as the first of MELTS.
static func takes(bars: int, has: Callable) -> Dictionary:
	var out := {}
	var left := bars * NEEDS
	for item in MELTS:
		var some := mini(left, has.call(item))
		if some > 0:
			out[item] = some
			left -= some
	if left > 0:
		out[MELTS[0]] = out.get(MELTS[0], 0) + left
	out["wood"] = bars * WOOD
	return out


# Which part of the work is next, leaving out bars to take: "load", "melt", "pour", or "wait" while every mould's full.
static func next(build: Dictionary) -> String:
	var in_pot := pot(build)
	if in_pot.is_empty():
		return "load"
	if in_pot.melted < QUARTERS:
		return "melt"
	return "pour" if moulds(build).size() < MOST else "wait"


# Game minutes till the next bar's cool, or 0 with none cooling.
static func minutes(build: Dictionary, now: float) -> int:
	var hot := moulds(build).filter(func(at): return at > now)
	return 0 if hot.is_empty() else maxi(ceili((hot.min() - now) / Day.SECONDS_AN_HOUR * 60.0), 1)


# What the hint says a click does. has is how many of an item I have to hand.
static func words(build: Dictionary, has: Callable, now: float) -> String:
	var cool := cool_ones(build, now)
	if cool > 0:
		return "Click to take out %s" % Things.some(BARS, cool)
	var to_go := minutes(build, now)
	match next(build):
		"melt":
			return "Click to work the bellows"
		"pour":
			return "Click to pour %s" % Things.some(BARS, pot(build).bars)
		"wait":
			return "Bars cooling. About %d minutes to go" % to_go
	var short := why_not_load(has)
	if short == "":
		return "Click to load the furnace"
	return "Bars cooling. About %d minutes to go" % to_go if to_go > 0 else short


# What's missing for even one bar, or "".
static func why_not_load(has: Callable) -> String:
	return "" if can_load(has) > 0 else "Needs %s or ore, and %s, to make a bar" % [Things.some(MELTS[0], NEEDS), Things.some("wood", WOOD)]


# Why it can't be moved or taken down, or "".
static func why_not_lift(build: Dictionary) -> String:
	if build.what != FURNACE:
		return ""
	return POT_FIRST if not pot(build).is_empty() else BARS_FIRST if not moulds(build).is_empty() else ""


# The furnaces of these ids whose last bar went cool between was and now, so each PC can say so once.
static func just_cooled(state: Dictionary, furnaces: Array, was: float, now: float) -> Array:
	return furnaces.filter(func(id):
		var build: Variant = state.builds.get(id)
		return is_furnace(build) and not moulds(build).is_empty() and moulds(build).max() > was and moulds(build).max() <= now)


# Whether the last bar someone poured went cool between was and now, at any of the furnaces of these ids.
static func is_theirs_cool(state: Dictionary, furnaces: Array, name: String, was: float, now: float) -> bool:
	return furnaces.any(func(id):
		var at: float = state.builds.get(id, {}).get("cools_for", {}).get(name, INF)
		return at > was and at <= now)


# As a save opens: a pot or moulds that make no sense go, and so do any on something that isn't a furnace.
static func drop_bad(state: Dictionary) -> void:
	# Nothing takes longer to cool than it would have if it had only just been poured.
	var longest: float = state.get("cook_clock", 0.0) + COOLS
	for build: Dictionary in state.builds.values():
		if build.has("cools_for"):
			var whose: Variant = build.cools_for
			if build.what != FURNACE or not whose is Dictionary or not whose.keys().all(func(who): return who is String and (whose[who] is float or whose[who] is int) and whose[who] <= longest):
				build.erase("cools_for")
		if build.has("pot"):
			var one: Variant = build.pot
			if build.what != FURNACE or not one is Dictionary or one.get("item") != BARS or not one.get("bars") is int \
					or not one.get("melted") is int or one.bars < 1 or one.bars > MOST or one.melted < 0 or one.melted > QUARTERS:
				build.erase("pot")
		if build.has("moulds"):
			if build.what != FURNACE or not build.moulds is Array:
				build.erase("moulds")
			else:
				build.moulds = build.moulds.filter(func(at): return at is float or at is int).slice(0, MOST).map(func(at): return minf(at, longest))
				build.moulds.sort()
