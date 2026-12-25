class_name Trades
extends RefCounted

# Friends' trades. Whoever makes something is better at it the more people have bought theirs (Learning), and how good it is goes by that
# and by how careful they were. Only the Cook's here so far, whose work is every dish.
# state.trades is {player's id (Whose): {trade: how much they've learnt}}.
# What a player makes in a trade carries grade, next to by: PLAIN, GOOD or RIPPER, settled as it's made. Anything else has none.

const COOK := "cook"
const NAMES := {COOK: "Cook"}
const MOST := 10
# Going up from a level takes this many times the level.
const EACH := 100.0

const PLAIN := 1
const GOOD := 2
const RIPPER := 3
const WORDS := {PLAIN: "Plain", GOOD: "Good", RIPPER: "Ripper"}
# How careful it has to be, from 0 to 1, by level from the first. Nobody makes a Ripper before RIPPER_FROM.
const GOOD_NEEDS := [0.8, 0.8, 0.75, 0.7, 0.7, 0.65, 0.65, 0.65, 0.65, 0.65]
const RIPPER_NEEDS := [2.0, 2.0, 2.0, 0.95, 0.95, 0.9, 0.9, 0.8, 0.8, 0.75]
const RIPPER_FROM := 4
# What a tip is of the price, and the most one customer leaves.
const SHARES := {GOOD: 0.1, RIPPER: 0.25}
const MOST_TIP := 10


# The trade something's the work of, or "".
static func of_item(item: String) -> String:
	return COOK if Dishes.is_dish(item) else ""


# How good some food is, or 0 with nothing to say so.
static func grade_of(food: Dictionary) -> int:
	var grade: Variant = food.get("grade")
	return grade if grade is int and WORDS.has(grade) else 0


# How much it takes to get to a level, from nothing.
static func to_reach(level: int) -> float:
	return EACH * level * (level - 1) / 2.0


static func level_at(learnt_so_far: float) -> int:
	var level := 1
	while level < MOST and learnt_so_far >= to_reach(level + 1):
		level += 1
	return level


static func learnt(state: Dictionary, player: String, trade: String) -> float:
	return state.get("trades", {}).get(player, {}).get(trade, 0.0)


static func level(state: Dictionary, player: String, trade: String) -> int:
	return level_at(learnt(state, player, trade))


# What comes of being this careful, at this level.
static func grade(at_level: int, care: float) -> int:
	var i := clampi(at_level, 1, MOST) - 1
	# Four out of five is a hair under 0.8.
	if care + 0.0001 >= RIPPER_NEEDS[i]:
		return RIPPER
	return GOOD if care + 0.0001 >= GOOD_NEEDS[i] else PLAIN


# The stamp for what whoever goes by this name made: whose it is, and how good. No care (under 0) is when nobody judged it, and staff
# aren't judged.
static func mark(state: Dictionary, name: String, trade: String, care: float) -> Dictionary:
	var out := Whose.mark(state, name)
	if care >= 0.0 and out.has("by") and not Whose.is_staff(out.by):
		out.grade = grade(level(state, out.by, trade), care)
	return out


# How much of its price something this good is tipped.
static func share(of_grade: int) -> float:
	return SHARES.get(of_grade, 0.0)


# What a customer tips in all, for shares of prices that add up to this.
static func tip(worth: float) -> int:
	return mini(roundi(worth), MOST_TIP)


# A player goes by a new id (Whose.changed). Of what they'd learnt under each, the most stays.
static func changed(to: Dictionary, from: String, player: String) -> void:
	var all: Dictionary = to.get("trades", {})
	if not all.has(from):
		return
	var mine: Dictionary = all.get_or_add(player, {})
	for trade: String in all[from]:
		mine[trade] = maxf(all[from][trade], mine.get(trade, 0.0))
	all.erase(from)


# As a save's opened: whatever isn't what it should be goes.
static func drop_bad(state: Dictionary) -> void:
	var out := {}
	var all: Variant = state.get("trades")
	for player in all if all is Dictionary else {}:
		if not player is String or not all[player] is Dictionary:
			continue
		for trade in all[player]:
			var had: Variant = all[player][trade]
			if NAMES.has(trade) and (had is float or had is int) and is_finite(had):
				out.get_or_add(player, {})[trade] = clampf(had, 0.0, to_reach(MOST))
	state.trades = out
