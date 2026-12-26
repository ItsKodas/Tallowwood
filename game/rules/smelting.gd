class_name Smelting
extends RefCounted

# Melting copper or iron at a furnace and pouring it into bars, or into one of Bert's moulds for a bronze or iron tool. Nothing here ticks or writes: see Furnaces for the host's side and
# FurnaceStrip for the work itself. Like an oven's tray, whether a bar's cool is worked out from the cook clock (Ages.cook_now),
# so every PC gets the same and nothing's sent while they cool.
#
# A furnace build carries pot, {} when empty: {"item", "bars", "melted", "ore"}, what it'll make (one of MAKES, or one of Things.ROUGH), how many
# are still in it, and how many of its QUARTERS have melted. bars_of is the last metal loaded for bars, copper's if it isn't there: every mould that's full is that, as another's never loaded while any are. One for a tool has "by" too, whoever put its mould in. ore is
# how many lumps of it in there came out of the mine, {item: many}, and not there for none: it goes on the count of whoever dug it as it's poured (Miners). moulds is the cook clock each full mould is cool at, first poured
# first, up to MOST. Both stay as they are for as long as nobody touches them. cools_for is the cook clock the last bar each
# person poured is cool at, {name: when}, so theirs can be said to them wherever they've got to.
# casting is the tool in Bert's mould, one at a time, {} for none: {"item", "by", "at"}, which rough tool, whose it is, as by the pot,
# and the cook clock it's cool at. Bars can be made while one cools.

const FURNACE := "furnace"
# What goes in, NEEDS of them to a bar in any mix, with WOOD burnt for each bar. Ore goes in as it's dug.
# Copper ore's used up before bits, so nobody's waits behind a pile of them to teach them anything (Miners). Iron bits go before ore, as only ore
# makes a pickaxe (Bronze.IRON_NEEDS).
const MELTS: Array[String] = ["copper_bits", "copper_ore"]
const BARS := "copper_bars"
const NEEDS := 3
const WOOD := 1
# The bars there are, and what melts into each.
const MAKES := {BARS: MELTS, "iron_bars": ["iron_bits", "iron_ore"]}
# Coal burns longer than wood: a lump does for a whole pot, and goes in first where there's any.
const COAL := "coal"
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
const YOURS_ARE_COOL := "Your bars are cool."
const BARS_FIRST := "Take the bars out first."
const CAST_FIRST := "Take the tool out of its mould first."
const YOURS_IS_COOL := "Your %s is cool. Take it out of the furnace."
const LEAVE_IT := "Leave it to cool, then break it out"
const LEAVE_THEIRS := "Leave it to cool. It's %s's"
const BREAK_IT := "It's cool. Break it out"
const IS_THEIRS := "That's %s's %s. Take it anyway?"


static func is_furnace(build: Variant) -> bool:
	return build is Dictionary and build.what == FURNACE and build.get("left", 0) <= 0


static func pot(build: Dictionary) -> Dictionary:
	return build.get("pot", {})


static func moulds(build: Dictionary) -> Array:
	return build.get("moulds", [])


static func casting(build: Dictionary) -> Dictionary:
	return build.get("casting", {})


static func is_cast_cool(build: Dictionary, now: float) -> bool:
	return not casting(build).is_empty() and casting(build).at <= now


# Whether what's in the pot is for a tool and not bars.
static func is_for_tool(build: Dictionary) -> bool:
	return pot(build).get("item", "") in Things.ROUGH


# "pickaxe" for a rough one, or its mould.
static func tool_word(item: String) -> String:
	return Bronze.kind_of(item)


# A copy of cools_for, to change.
static func whose(build: Dictionary) -> Dictionary:
	return build.get("cools_for", {}).duplicate()


static func cool_ones(build: Dictionary, now: float) -> int:
	return moulds(build).filter(func(at): return at <= now).size()


# How far a mould's cooled, from 0 as it's poured to 1.
static func cooled(cool_at: float, now: float) -> float:
	return clampf(1.0 - (cool_at - now) / COOLS, 0.0, 1.0)


# Which bars are in the moulds, or were last.
static func bars_of(build: Dictionary) -> String:
	return build.get("bars_of", BARS)


# How many bars there's enough for. has is how many of an item there are to hand.
static func can_load(has: Callable, item := BARS) -> int:
	return clampi(mini(_any(MAKES[item], has) / NEEDS, MOST if has.call(COAL) > 0 else has.call("wood") / WOOD), 0, MOST)


static func _any(items: Array, has: Callable) -> int:
	return items.reduce(func(sum, item): return sum + has.call(item), 0)


# What this many bars use up, from what there is. Short of enough, the rest is asked for as the first of what melts into them.
static func takes(bars: int, has: Callable, item := BARS) -> Dictionary:
	var out := _some_of(MAKES[item], bars * NEEDS, has)
	if has.call(COAL) > 0:
		out[COAL] = 1
	else:
		out["wood"] = bars * WOOD
	return out


# Why bars of this can't go in with what's in the moulds, or "".
static func why_not_bars(build: Dictionary, item: String) -> String:
	return BARS_FIRST if not moulds(build).is_empty() and bars_of(build) != item else ""


# The same for a tool, with this mould.
static func cast_takes(mould: String, has: Callable) -> Dictionary:
	var out := {mould: 1}
	for one: Array in Bronze.needs(mould):
		out.merge(_some_of(one[0], one[1], has))
	return out


static func _some_of(items: Array, left: int, has: Callable) -> Dictionary:
	var out := {}
	var in_order := items.duplicate()
	if items == MELTS:
		in_order.reverse()
	for item: String in in_order:
		var some := mini(left, has.call(item))
		if some > 0:
			out[item] = some
			left -= some
	if left > 0:
		out[items[0]] = out.get(items[0], 0) + left
	return out


# Bert's moulds that are to hand, the pickaxe's first.
static func moulds_to_hand(has: Callable) -> Array:
	return Things.MOULDS.filter(func(mould): return has.call(mould) > 0)


# Why a tool can't go in with this mould just now, or "".
static func why_not_cast(build: Dictionary, mould: String, has: Callable) -> String:
	if not casting(build).is_empty():
		return CAST_FIRST
	if Bronze.metal_of(mould) == "iron":
		if has.call(Metals.ORE) < Bronze.IRON_NEEDS:
			return "Needs %s from the mine to make %s" % [Things.some(Metals.ORE, Bronze.IRON_NEEDS), Bronze.a_called(mould)]
	elif _any(MELTS, has) < Bronze.COPPER_NEEDS or has.call(Bronze.TIN) < Bronze.TIN_NEEDS:
		return "Needs %s or ore, and %s, to make a bronze %s" % [Things.some(MELTS[0], Bronze.COPPER_NEEDS), Things.some(Bronze.TIN, Bronze.TIN_NEEDS), tool_word(mould)]
	return "" if has.call(mould) > 0 else "You need the mould for it"


# Which part of the work is next, leaving out bars to take: "load", "melt", "pour", or "wait" while every mould's full.
static func next(build: Dictionary) -> String:
	var in_pot := pot(build)
	if in_pot.is_empty():
		return "load"
	if in_pot.melted < QUARTERS:
		return "melt"
	var is_full := not casting(build).is_empty() if is_for_tool(build) else moulds(build).size() >= MOST
	return "wait" if is_full else "pour"


# Game minutes till the next bar's cool, or 0 with none cooling.
static func minutes(build: Dictionary, now: float) -> int:
	var hot := moulds(build).filter(func(at): return at > now)
	return 0 if hot.is_empty() else _minutes_to(hot.min(), now)


static func _minutes_to(at: float, now: float) -> int:
	return maxi(ceili((at - now) / Day.SECONDS_AN_HOUR * 60.0), 1)


# "Your pickaxe", or "Jo's pickaxe", for what's in Bert's mould.
static func whose_cast(build: Dictionary, me: String) -> String:
	var it := casting(build)
	return ("Your %s" if it.by == me else it.by + "'s %s") % tool_word(it.item)


# How the tool in the mould's getting on, for me, or "" for none.
static func cast_words(build: Dictionary, me: String, now: float) -> String:
	if casting(build).is_empty():
		return ""
	if is_cast_cool(build, now):
		return "%s is cool" % whose_cast(build, me)
	return "%s is cooling. About %d minutes to go" % [whose_cast(build, me), _minutes_to(casting(build).at, now)]


# What the hint says a click does. has is how many of an item I have to hand.
static func words(build: Dictionary, has: Callable, now: float, me := "") -> String:
	var cool := cool_ones(build, now)
	if cool > 0:
		return "Click to take out %s" % Things.some(bars_of(build), cool)
	if is_cast_cool(build, now) and casting(build).by == me:
		return "Click to break out %s" % whose_cast(build, me).replace("Your", "your")
	var to_go := minutes(build, now)
	match next(build):
		"melt":
			return "Click to work the bellows"
		"pour":
			return "Click to pour the %s" % Bronze.called(pot(build).item) if is_for_tool(build) else "Click to pour %s" % Things.some(pot(build).item, pot(build).bars)
		"wait":
			if is_for_tool(build):
				return cast_words(build, me, now)
			return "Bars cooling. About %d minutes to go" % to_go
	var short := why_not_start(build, has)
	if short == "":
		return "Click to load the furnace"
	if to_go > 0:
		return "Bars cooling. About %d minutes to go" % to_go
	return cast_words(build, me, now) if not casting(build).is_empty() else short


# What's missing for anything at all to go in, bars or a tool, or "". With a mould to hand it's what the tool needs that's said.
static func why_not_start(build: Dictionary, has: Callable) -> String:
	var short := why_not_load(has)
	if short == "":
		return ""
	for mould in moulds_to_hand(has):
		var why := why_not_cast(build, mould, has)
		if why == "":
			return ""
		short = why
	return short


# What's missing for even one bar, or "".
static func why_not_load(has: Callable) -> String:
	return "" if MAKES.keys().any(func(item): return can_load(has, item) > 0) else "Needs %s or ore, and %s, to make a bar" % [Things.some(MELTS[0], NEEDS), Things.some("wood", WOOD)]


# Why it can't be moved or taken down, or "".
static func why_not_lift(build: Dictionary) -> String:
	if build.what != FURNACE:
		return ""
	if not pot(build).is_empty():
		return POT_FIRST
	return BARS_FIRST if not moulds(build).is_empty() else CAST_FIRST if not casting(build).is_empty() else ""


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


# The same furnaces for the tools in Bert's moulds: those whose casting went cool between was and now.
static func casts_cooled(state: Dictionary, furnaces: Array, was: float, now: float) -> Array:
	return furnaces.filter(func(id):
		var build: Variant = state.builds.get(id)
		return is_furnace(build) and is_cast_cool(build, now) and casting(build).at > was)


# As a save opens: a pot, a casting or moulds that make no sense go, and so do any on something that isn't a furnace.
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
			if build.what != FURNACE or not one is Dictionary or not (MAKES.has(one.get("item")) or _is_someones_tool(one) and one.get("bars") == 1) or not one.get("bars") is int \
					or not one.get("melted") is int or one.bars < 1 or one.bars > MOST or one.melted < 0 or one.melted > QUARTERS:
				build.erase("pot")
			elif one.has("ore"):
				_mend_ore(one)
		if build.has("bars_of") and (build.what != FURNACE or not MAKES.has(build.bars_of)):
			build.erase("bars_of")
		if build.has("casting"):
			var one: Variant = build.casting
			if build.what != FURNACE or not one is Dictionary or not _is_someones_tool(one) or not (one.get("at") is float or one.get("at") is int):
				build.erase("casting")
			else:
				one.at = minf(one.at, longest)
		if build.has("moulds"):
			if build.what != FURNACE or not build.moulds is Array:
				build.erase("moulds")
			else:
				build.moulds = build.moulds.filter(func(at): return at is float or at is int).slice(0, MOST).map(func(at): return minf(at, longest))
				build.moulds.sort()


# No more ore in a pot than it takes, and only what's ore.
static func _mend_ore(in_pot: Dictionary) -> void:
	var room: int = in_pot.bars * NEEDS if MAKES.has(in_pot.item) else maxi(Bronze.COPPER_NEEDS, Bronze.IRON_NEEDS)
	var ore := {}
	for item in in_pot.ore if in_pot.ore is Dictionary else {}:
		if item in Deposits.ORES.values() and in_pot.ore[item] is int and in_pot.ore[item] > 0 and room > 0:
			ore[item] = mini(in_pot.ore[item], room)
			room -= ore[item]
	if ore.is_empty():
		in_pot.erase("ore")
	else:
		in_pot.ore = ore


# The ore in what a pot takes, as pot.ore has it: {"ore": {item: many}}, or {} for none.
static func ore_in(takes: Dictionary) -> Dictionary:
	var ore := {}
	for item: String in takes:
		if item in Deposits.ORES.values() and takes[item] > 0:
			ore[item] = takes[item]
	return {"ore": ore} if not ore.is_empty() else {}


# What a bar takes of the ore in a pot, and what's left there, as [{item: many}, the same]. Ore's what goes into the first ones.
static func ore_out(in_pot: Dictionary) -> Array:
	var out := {}
	var left: Dictionary = in_pot.get("ore", {}).duplicate()
	var wants := NEEDS
	for item: String in left.keys():
		var some := mini(left[item], wants)
		if some > 0:
			out[item] = some
			wants -= some
			left[item] -= some
		if left[item] <= 0:
			left.erase(item)
	return [out, left]


static func _is_someones_tool(one: Dictionary) -> bool:
	return one.get("item") is String and one.item in Things.ROUGH and one.get("by") is String
