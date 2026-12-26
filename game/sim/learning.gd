class_name Learning
extends RefCounted

# How friends get better at their trades (Trades), on the host. Each customer who has something somebody made teaches them a bit, more
# the better it was, whether they're here or not. They also learn from their friends' customers: my third today goes with the third of
# everyone in the same trade, so two sharing the work both learn as much as one doing all of it. Miners are the exception (digs_for). It's here that what's good is tipped for.

# What a customer teaches, by how good it was, to go with Trades.to_reach. With nothing to say how good, it's as if it were GOOD.
const TEACHES := {Trades.PLAIN: 2.0, Trades.GOOD: 3.0, Trades.RIPPER: 4.0}
# Far more people buy crops off the shelf than sit down to a meal. So a meal with a crop in it, or a pastry for lunch, counts for this many times as much to the
# Grower, or whoever only grows for the kitchen would take months. And past the stop's first MANY of them in a day each counts for half, or
# a big garden would have everyone at the top long before the Cook.
const GREW_IN := 2.0
const MANY := 15
# Learning from someone this many levels ahead, or more, counts for this much.
const AHEAD := 2
const FROM_AHEAD := 2.0

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# As a save's opened: what today's customers taught (_teach) starts again if any of it isn't what it should be.
static func drop_bad(today: Dictionary) -> void:
	var learnt: Variant = today.get("learnt", {})
	var is_good: bool = learnt is Dictionary and learnt.keys().all(func(trade): return Trades.NAMES.has(trade) and learnt[trade] is Dictionary \
		and learnt[trade].keys().all(func(player): return player is String and learnt[trade][player] is Array \
			and learnt[trade][player].all(func(worth): return worth is float and is_finite(worth))))
	if not is_good:
		today.erase("learnt")


# What this customer adds as they pay for these, Bag.take's records or a plate: a share of the price by how good each is. The shares of
# everything they have in a visit are added up (shopper.worth, with worth_baked for bakes and worth_grown for crops) before they're rounded, and tipped is what they've left so far.
func tip_for(who: int, item: String, took: Array) -> int:
	var shopper := _home().traffic.shopper(who)
	if shopper.is_empty():
		return 0
	var kept: String = {Trades.BAKER: "worth_baked", Trades.GROWER: "worth_grown"}.get(Trades.of_item(item), "worth")
	for record: Dictionary in took:
		shopper[kept] = shopper.get(kept, 0.0) + Trades.share(Trades.grade_of(record)) * int(record.get("count", 1)) * int(Dishes.price(item))
	var worth: float = shopper.get("worth", 0.0)
	for shelf: String in Trades.MOST_SHELF_TIPS:
		worth += minf(shopper.get(shelf, 0.0), Trades.MOST_SHELF_TIPS[shelf])
	var tip := maxi(Trades.tip(worth) - int(shopper.get("tipped", 0)), 0)
	shopper.tipped = shopper.get("tipped", 0) + tip
	return tip


# They've paid for these (Thanks.sold). Each trade learns from a customer once, the first time they have something a player did in it. And
# one thing sold teaches a player in one trade: whichever was nearest the plate, so the Cook's, the Baker's and then the Grower's. That's
# even if this customer's taught that trade already. Whoever's at the top of one learns in the next. wheat is whose was in it
# (Ingredients.sheaves_sold).
func sold(who: int, item: String, took: Array, wheat := {}) -> void:
	var home := _home()
	var shopper := home.traffic.shopper(who)
	if shopper.is_empty():
		return
	# More of the hungry come with more of us here, so each teaches less. As many shoppers do however many we are.
	var is_hungry: bool = Dishes.is_dish(item) or shopper.get("lunch", false)
	# [[trade, by, grade, how many times as much]], nearest the plate first.
	var done := []
	if Trades.of_item(item) != "":
		done = took.map(func(record): return [Trades.of_item(item), record.get("by", ""), Trades.grade_of(record), 1.0])
	for part: String in Trades.PARTS:
		for record: Dictionary in took:
			var one := Trades.part_of(record, part)
			if not one.is_empty():
				done.append([Trades.PARTS[part], one.by, one.grade, GREW_IN if part == "grew" else 1.0])
	if not wheat.is_empty():
		done.append([Trades.GROWER, wheat.by, wheat.grade, GREW_IN if is_hungry else 1.0])
	var each: float = 1.0 / home.more_hands() if is_hungry else 1.0
	var had := {}
	# All of them before anyone's taught, as this could be what gets somebody to the top.
	var lessons := []
	for one: Array in done:
		var trade: String = one[0]
		var by := Whose.now(home.state, one[1])
		if by == "" or Whose.is_staff(by) or had.get(by, trade) != trade:
			continue
		if Trades.level(home.state, by, trade) < Trades.MOST:
			had[by] = trade
		if not shopper.get_or_add("taught", {}).has(trade):
			shopper.taught[trade] = true
			lessons.append([by, trade, TEACHES[one[2] if TEACHES.has(one[2]) else Trades.GOOD] * each * one[3] * _counts(trade)])
	for lesson: Array in lessons:
		_teach(lesson[0], lesson[1], lesson[2])


# How much of a lesson one more customer today is.
func _counts(trade: String) -> float:
	var today: int = _home().today.get("learnt", {}).get(trade, {}).values().reduce(func(sum, row): return sum + row.size(), 0)
	return 0.5 if trade == Trades.GROWER and today >= MANY else 1.0


# today.learnt is {trade: {player's id: what each of their customers today taught, in order}}.
func _teach(by: String, trade: String, worth: float) -> void:
	var state := _home().state
	var rows: Dictionary = _home().today.get_or_add("learnt", {}).get_or_add(trade, {})
	# Somebody who goes by a new id since this morning has all their customers under it. Any a friend was still to be paired with by then
	# are missed.
	for old: String in rows.keys():
		var id := Whose.now(state, old)
		if id != old:
			rows[id] = rows.get(id, []) + rows[old]
			rows.erase(old)
	rows.get_or_add(by, []).append(worth)
	var mine: int = rows[by].size()
	var level := Trades.level(state, by, trade)
	var gets := {by: worth}
	for friend: String in rows:
		if friend == by or rows[friend].size() < mine:
			continue
		var theirs := Trades.level(state, friend, trade)
		gets[by] += rows[friend][mine - 1] * (FROM_AHEAD if theirs - level >= AHEAD else 1.0)
		gets[friend] = worth * (FROM_AHEAD if level - theirs >= AHEAD else 1.0)
	for player: String in gets:
		_learn(player, trade, gets[player])


# How many times as much what they dig now will teach them: more with a friend on who's well ahead. It's settled as they dig, or it'd pay to
# leave ore unpoured till that friend was next on.
func digs_for(player: String) -> int:
	var home := _home()
	var level := Trades.level(home.state, player, Trades.MINER)
	var is_shown: bool = home.comers.connected().any(func(friend): return friend != player and Trades.level(home.state, friend, Trades.MINER) - level >= AHEAD)
	return int(FROM_AHEAD) if is_shown else 1


# Something they dug has been used (Miners). They learn from only their own.
func mined(player: String, worth: float) -> void:
	_learn(player, Trades.MINER, worth)


func _learn(player: String, trade: String, more: float) -> void:
	var home := _home()
	var order := Trades.further(home.state, player)
	var was := Trades.learnt(home.state, player, trade)
	var now := minf(was + more, Trades.most_learnt(order, trade))
	if now <= was:
		return
	var change := {"do": "trade", "player": player, "trade": trade, "learnt": now}
	var level := Trades.level_of(now, order, trade)
	if level > Trades.level(home.state, player, trade):
		change.up = level
		home.comers.note_level(player, trade, level)
	home.change(change)


# They're taking a trade past Trades.FREE_TO. Anything they've learnt since they got there counts now.
func further(name: String, trade: String) -> String:
	var state := _home().state
	var player := Whose.id_of(state, name)
	if player == "" or not trade in Trades.asks(state, player):
		return Homestead.NONSENSE
	_take(player, Trades.further(state, player) + [trade], trade)
	return ""


# They make one they're taking further their first, and the one that was takes its place. Each stays as far through the same level.
func first(name: String, trade: String) -> String:
	var state := _home().state
	var player := Whose.id_of(state, name)
	if player == "" or not Trades.can_be_first(state, player, trade):
		return Homestead.NONSENSE
	var was := Trades.further(state, player)
	var now := was.duplicate()
	now[was.find(trade)] = was[0]
	now[0] = trade
	_take(player, now, trade, true)
	return ""


# The trades they're taking further are these now, in this order. trade is the one they asked about: if it's gone up, they're told.
func _take(player: String, now: Array, trade: String, is_swap := false) -> void:
	var home := _home()
	var was := Trades.further(home.state, player)
	var learnt := {}
	for one: String in now:
		if one in was:
			learnt[one] = Trades.rescaled(Trades.learnt(home.state, player, one), one, Trades.times_at(was, one), Trades.times_at(now, one))
	var level := Trades.level_of(learnt.get(trade, Trades.learnt(home.state, player, trade)), now, trade)
	var change := {"do": "further", "player": player, "trades": now, "learnt": learnt}
	if level > Trades.level(home.state, player, trade):
		change.merge({"up": level, "trade": trade})
	if is_swap:
		change.swapped = true
	home.change(change)


# They pick a perk (Perks), or why they can't.
func pick(name: String, trade: String, perk: String) -> String:
	var state := _home().state
	var player := Whose.id_of(state, name)
	var why := Perks.why_not(state, player, trade, perk)
	if why != "":
		return why
	_change_perks(player, trade, {"has": Perks.all(state, player, trade) + [perk]})
	return ""


# They put their name to a dish, or to none with "".
func sign(name: String, trade: String, dish: String) -> String:
	var state := _home().state
	var player := Whose.id_of(state, name)
	if not Perks.has(state, player, trade, Perks.SIGNATURE) or dish != "" and not Perks.can_sign(state, trade, dish):
		return Homestead.NONSENSE
	if Perks.signs(state, player, trade) != dish:
		_change_perks(player, trade, {"signs": dish})
		_home().traffic.work_out_lit()
	return ""


func _change_perks(player: String, trade: String, more: Dictionary) -> void:
	var now: Dictionary = _home().state.get("perks", {}).get(player, {}).get(trade, {"has": []}).merged(more, true)
	if now.get("signs", "") == "":
		now.erase("signs")
	_home().change({"do": "perks", "player": player, "trade": trade, "perks": now})
