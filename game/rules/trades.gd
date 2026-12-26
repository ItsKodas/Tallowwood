class_name Trades
extends RefCounted

# Friends' trades. Whoever makes something is better at it the more people have bought theirs (Learning), and how good it is goes by that
# and by how careful they were. The Cook's work is every dish, the Baker's is whatever comes out of our own oven, and the Grower's is every
# crop that's food: wheat can't carry a name. The Miner's is what they bring up, and that can't carry one either, so it's counted (Miners).
# state.trades is {player's id (Whose): {trade: how much they've learnt}}.
# Anybody can get to FREE_TO in every trade. Past it they've to say they're taking it further, and each one after their first costs more to
# (TIMES): state.further is {player's id: [the trades they are, their first in front]}. Till they've said, they stay at FREE_TO and what they
# learn is kept for them. state.swapped is {player's id: true} for whoever's made another their first since, which is only once: it keeps
# both levels, so doing it over and over would get them for less.
# What a player makes in a trade carries grade, next to by: PLAIN, GOOD or RIPPER, settled as it's made. Anything else has none.
# A dish can carry baked and grew too, for whose bread and crops are in it: {by, what, grade}, what being the crop (Ingredients).

const COOK := "cook"
const BAKER := "baker"
const GROWER := "grower"
const MINER := "miner"
const NAMES := {COOK: "Cook", BAKER: "Baker", GROWER: "Grower", MINER: "Miner"}
const MOST := 10
# Going up from a level takes this many times the level. The Baker's is for a stop with a kitchen as well: with only a bakery it goes faster. The Miner's
# goes by how much ore there is for anyone in a day (MineState.A_DAY), and a bar of it is one lesson.
const EACH := {COOK: 100.0, BAKER: 130.0, GROWER: 250.0, MINER: 60.0}
const FREE_TO := 5
# Whose work is in a dish, besides whoever made it, and the trade it was.
const PARTS := {"baked": BAKER, "grew": GROWER}
# How many times as much levels past FREE_TO take, in the first trade taken further, the second and so on.
const TIMES := [1.0, 1.5, 2.0, 2.5, 3.0]
# Once their first gets to this level, it stays their first.
const SETTLED := 7

const PLAIN := 1
const GOOD := 2
const RIPPER := 3
const WORDS := {PLAIN: "Plain", GOOD: "Good", RIPPER: "Ripper"}
# How careful it has to be, from 0 to 1, by level from the first. Nobody makes a Ripper before RIPPER_FROM. A crop's marks are few and far
# apart (Garden.care), so the Grower has its own. So does the Miner: a Ripper's every wedge gold, and at the top one can be bent.
const _GOOD_NEEDS := [0.8, 0.8, 0.75, 0.7, 0.7, 0.65, 0.65, 0.65, 0.65, 0.65]
const _MARKS_GOOD := [0.75, 0.75, 0.75, 0.75, 0.75, 0.75, 0.75, 0.75, 0.75, 0.75]
const _RIPPER_NEEDS := [2.0, 2.0, 2.0, 0.95, 0.95, 0.9, 0.9, 0.8, 0.8, 0.75]
const GOOD_NEEDS := {COOK: _GOOD_NEEDS, BAKER: _GOOD_NEEDS, GROWER: _MARKS_GOOD, MINER: _MARKS_GOOD}
const RIPPER_NEEDS := {COOK: _RIPPER_NEEDS, BAKER: _RIPPER_NEEDS, GROWER: [2.0, 2.0, 2.0, 0.95, 0.95, 0.9, 0.9, 0.9, 0.9, 0.85],
	MINER: [2.0, 2.0, 2.0, 0.99, 0.99, 0.99, 0.99, 0.99, 0.99, 0.81]}
const RIPPER_FROM := 4
# When a friend finishes yours in time it's at least this careful, and Good even for somebody new, so helping can't hurt.
const HELPED_WELL := 0.7
# What a tip is of the price, and the most one customer leaves, and leaves for bakes or for crops. Those go off the shelf, a few at a time, so
# without that they'd bring in more than meals do, crops most of all.
const SHARES := {GOOD: 0.1, RIPPER: 0.25}
const MOST_TIP := 10
const MOST_SHELF_TIPS := {"worth_baked": 3.0, "worth_grown": 2.0}


# The trade something's the work of, or "". Never the Miner's: nothing dug says whose it was.
static func of_item(item: String) -> String:
	return COOK if Dishes.is_dish(item) else BAKER if Baking.is_home(item) else GROWER if Things.CROPS.has(item) and Ages.is_food(item) else ""


# How good some food is, or 0 with nothing to say so.
static func grade_of(food: Dictionary) -> int:
	var grade: Variant = food.get("grade")
	return grade if grade is int and WORDS.has(grade) else 0


# Whose bread ("baked") or crops ("grew") are in some food, {by, what, grade}, or {} for nobody's, or if it isn't what it should be.
static func part_of(food: Dictionary, part: String) -> Dictionary:
	var one: Variant = food.get(part)
	return one if one is Dictionary and one.get("by") is String and one.by != "" and one.get("what") is String and Things.ITEMS.has(one.what) and one.get("grade") is int else {}


static func is_same_part(a: Dictionary, b: Dictionary, part: String) -> bool:
	return part_of(a, part).get("by", "") == part_of(b, part).get("by", "")


static func has_same_parts(a: Dictionary, b: Dictionary) -> bool:
	return PARTS.keys().all(func(part): return part_of(a, part) == part_of(b, part))


# Puts right the parts of out, which is a and b as one: only what's the same one's in both stays, as good as the worse.
static func join_parts(out: Dictionary, a: Dictionary, b: Dictionary) -> void:
	for part: String in PARTS:
		out.erase(part)
		var one := part_of(a, part)
		if not one.is_empty() and is_same_part(a, b, part):
			out[part] = one.merged({"grade": mini(one.grade, part_of(b, part).grade)}, true)


# How much it takes to get to a level, from nothing. Past FREE_TO each level takes this many times as much.
static func to_reach(level: int, trade: String, times := 1.0) -> float:
	var free: float = EACH[trade] * mini(level, FREE_TO) * (mini(level, FREE_TO) - 1) / 2.0
	return free if level <= FREE_TO else free + (EACH[trade] * level * (level - 1) / 2.0 - free) * times


static func level_at(learnt_so_far: float, trade: String, times := 1.0) -> int:
	var level := 1
	# A hair over, as what's been rescaled (rescaled) can come out one under.
	while level < MOST and learnt_so_far + 0.001 >= to_reach(level + 1, trade, times):
		level += 1
	return level


static func learnt(state: Dictionary, player: String, trade: String) -> float:
	return state.get("trades", {}).get(player, {}).get(trade, 0.0)


# The trades they're taking past FREE_TO, their first in front.
static func further(state: Dictionary, player: String) -> Array:
	return state.get("further", {}).get(player, [])


# How many times as much levels past FREE_TO take them in this trade, or would if they took it further now.
static func times(state: Dictionary, player: String, trade: String) -> float:
	return times_at(further(state, player), trade)


static func times_at(order: Array, trade: String) -> float:
	var at := order.find(trade)
	return TIMES[mini(at if at >= 0 else order.size(), TIMES.size() - 1)]


static func level(state: Dictionary, player: String, trade: String) -> int:
	return level_of(learnt(state, player, trade), further(state, player), trade)


# The level for this much learnt, by which trades they're taking further.
static func level_of(learnt_so_far: float, order: Array, trade: String) -> int:
	var at := level_at(learnt_so_far, trade, times_at(order, trade))
	return at if trade in order else mini(at, FREE_TO)


# How far they are, as {level, so_far, need}: how much of what the next level needs. need is 0 at the top, and while it waits for them to say
# they're taking it further.
static func progress(state: Dictionary, player: String, trade: String) -> Dictionary:
	var at := level(state, player, trade)
	if at == MOST or trade in asks(state, player):
		return {"level": at, "so_far": 0.0, "need": 0.0}
	var by := times(state, player, trade)
	var from := to_reach(at, trade, by)
	return {"level": at, "so_far": learnt(state, player, trade) - from, "need": to_reach(at + 1, trade, by) - from}


# The trades that wait for them to say.
static func asks(state: Dictionary, player: String) -> Array:
	return NAMES.keys().filter(func(trade): return not trade in further(state, player) and level(state, player, trade) >= FREE_TO)


# Whether they can make this their first instead of the one that is. The two change places.
static func can_be_first(state: Dictionary, player: String, trade: String) -> bool:
	var order := further(state, player)
	return order.find(trade) > 0 and level(state, player, order[0]) < SETTLED and not state.get("swapped", {}).has(player)


# What's been learnt when levels past FREE_TO take another number of times as much, so they're as far through the same level.
static func rescaled(learnt_so_far: float, trade: String, was: float, now: float) -> float:
	var free := to_reach(FREE_TO, trade)
	return learnt_so_far if learnt_so_far <= free else free + (learnt_so_far - free) * now / was


# What comes of being this careful, at this level.
static func grade(at_level: int, care: float, trade := COOK) -> int:
	var i := clampi(at_level, 1, MOST) - 1
	# Four out of five is a hair under 0.8.
	if care + 0.0001 >= RIPPER_NEEDS[trade][i]:
		return RIPPER
	return GOOD if care + 0.0001 >= GOOD_NEEDS[trade][i] else PLAIN


# The stamp for what whoever goes by this name made: whose it is, and how good. No care (under 0) is when nobody judged it, and staff
# aren't judged. is_helped is when a friend finished it.
static func mark(state: Dictionary, name: String, trade: String, care: float, is_helped := false) -> Dictionary:
	var out := Whose.mark(state, name)
	if care >= 0.0 and out.has("by") and not Whose.is_staff(out.by):
		out.grade = maxi(grade(level(state, out.by, trade), care, trade), GOOD if is_helped and care >= HELPED_WELL else PLAIN)
	return out


# How good something is, to go after how many there are: " Good", or nothing for plain. Nobody's told theirs is only plain.
static func after(of_grade: int) -> String:
	return " " + WORDS[of_grade] if of_grade > PLAIN else ""


# What a stack's called, for how good what's in it is: "Ripper garden salads". More than one kind of good is said by how_many instead.
static func named(name: String, lots: Array) -> String:
	var grade := grade_of(lots[0])
	if grade <= PLAIN or lots.any(func(lot): return grade_of(lot) != grade):
		return name
	return "%s %s" % [WORDS[grade], name.left(1).to_lower() + name.substr(1)]


# How many of a stack are better than plain, best first, "3 Ripper, 2 Good.", or "" when its name says it (named) or none are.
static func how_many(lots: Array) -> String:
	if lots.all(func(lot): return grade_of(lot) == grade_of(lots[0])):
		return ""
	var out := []
	for grade in [RIPPER, GOOD]:
		var many: int = lots.reduce(func(sum, lot): return sum + (int(lot.get("count", 1)) if grade_of(lot) == grade else 0), 0)
		if many > 0:
			out.append("%d %s" % [many, WORDS[grade]])
	return ", ".join(out) + "." if not out.is_empty() else ""


# What to tell somebody who's just got to a level.
static func up_words(trade: String, at_level: int) -> String:
	var i := at_level - 1
	var is_good_easier: bool = GOOD_NEEDS[trade][i] < GOOD_NEEDS[trade][i - 1]
	var is_ripper_easier: bool = RIPPER_NEEDS[trade][i] < RIPPER_NEEDS[trade][i - 1]
	var then := ""
	if at_level == 2:
		then = " From level %d your best can be Ripper." % RIPPER_FROM
	elif at_level == RIPPER_FROM:
		then = " Take real care and it can come out Ripper."
	elif is_good_easier and is_ripper_easier:
		then = " Good and Ripper come a bit easier."
	elif is_good_easier or is_ripper_easier:
		then = " %s comes a bit easier." % WORDS[GOOD if is_good_easier else RIPPER]
	if at_level == FREE_TO:
		then += " You can take it further now, if you like."
	return "You're a level %d %s now.%s" % [at_level, NAMES[trade], then]


# How much of its price something this good is tipped.
static func share(of_grade: int) -> float:
	return SHARES.get(of_grade, 0.0)


# What a customer tips in all, for shares of prices that add up to this.
static func tip(worth: float) -> int:
	return mini(roundi(worth), MOST_TIP)


# A player goes by a new id (Whose.changed). Of what they'd learnt under each, the most stays, and they're taking further what they were
# under either: what they were under the id they go by now first.
static func changed(to: Dictionary, from: String, player: String) -> void:
	var all: Dictionary = to.get("trades", {})
	var orders: Dictionary = to.get("further", {})
	if from == player or not all.has(from) and not orders.has(from):
		return
	var was: Array = orders.get(from, [])
	var mine: Array = orders.get(player, [])
	var order: Array = mine + was.filter(func(trade): return not trade in mine)
	var out := {}
	for one: Array in [[all.get(from, {}), was], [all.get(player, {}), mine]]:
		for trade: String in one[0]:
			# What waited for them to say counts for as much as if they'd said there and then.
			var is_theirs: bool = trade in one[1]
			var had: float = rescaled(one[0][trade], trade, times_at(one[1], trade), times_at(order, trade)) if is_theirs else float(one[0][trade])
			out[trade] = maxf(had, out.get(trade, 0.0))
	all.erase(from)
	orders.erase(from)
	if to.get("swapped", {}).erase(from):
		to.swapped[player] = true
	if not out.is_empty():
		all[player] = out
	if not order.is_empty():
		to.get_or_add("further", {})[player] = order


# As a save's opened: whatever isn't what it should be goes. One from before trades were taken further took them all.
static func drop_bad(state: Dictionary) -> void:
	var is_old := not state.has("further")
	var orders := {}
	var said: Variant = state.get("further")
	for player in said if said is Dictionary else {}:
		if player is String and said[player] is Array:
			var order := []
			for trade: Variant in said[player]:
				if trade is String and NAMES.has(trade) and not trade in order:
					order.append(trade)
			if not order.is_empty():
				orders[player] = order
	var out := {}
	var all: Variant = state.get("trades")
	for player in all if all is Dictionary else {}:
		if not player is String or not all[player] is Dictionary:
			continue
		for trade in all[player]:
			var had: Variant = all[player][trade]
			if not (trade is String and NAMES.has(trade) and (had is float or had is int) and is_finite(had)):
				continue
			if is_old and had >= to_reach(FREE_TO + 1, trade):
				orders.get_or_add(player, []).append(trade)
			out.get_or_add(player, {})[trade] = clampf(had, 0.0, most_learnt(orders.get(player, []), trade))
	state.trades = out
	state.further = orders
	var swapped := {}
	var had_swapped: Variant = state.get("swapped")
	for player in had_swapped if had_swapped is Dictionary else {}:
		if player is String:
			swapped[player] = true
	state.swapped = swapped


# The most there is to learn in a trade.
static func most_learnt(order: Array, trade: String) -> float:
	return to_reach(MOST, trade, times_at(order, trade))
