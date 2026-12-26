class_name Miners
extends RefCounted

# Who dug what, on the host. Ore can't carry a name, so state.miners counts how much of what each player's brought up hasn't been used yet,
# and how good each split was. Bars and tools use it up as they're poured (Furnaces), and a thunder egg as it sells (Thanks): players take
# turns, a lump each, and everyone's oldest goes first. Whoever's it was gets better at mining, and only them. A friend's teaches nobody else.
#
# state.miners is {player's id (Whose): {left: {item: [[grade, how many, how many times as much each teaches (Learning.digs_for)], ...], oldest first}, all: {item: every one since they started},
# best: their best split, {what, many, care}, sent: the day they last sent ore up (send_up)}}. A build can carry mark too, the id of the player
# whose metal it is (put_mark), which goes where it goes.

# Some's built with or given away before it's poured, and never comes off the count, so no more of anything than this is kept for anyone.
# Any over isn't counted.
const MOST_LEFT := 240

const SENDS := ["copper_ore", "iron_ore", Smelting.COAL]
const NOTHING_TO_SEND := "You've no ore or coal on you."
const NO_FURNACE := "There's no furnace at the stop to send it to."
const NO_ROOM := "There's no room by the furnace. Put a crate next to it."
const SENT := "%s sent up %s. It's by the furnace."
const MARKED := "%s's %s"
const SHORT := "Plans want %s. "
const ENOUGH := "There's enough here to pour them."
const SOME_ORE := "What's here would pour %d."
const NO_ORE := "There's nothing here to pour."

# {player's id: how much of theirs has been used today}, and which turn they last had, from any day.
var _used := {}
var _last := {}

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func new_day() -> void:
	_used.clear()


static func of(state: Dictionary, player: String) -> Dictionary:
	return state.get("miners", {}).get(player, {})


# Someone's share of a split goes on their count, whether it's in their bag yet or not. care is how evenly the wedges went in
# (Splitting.evenness). Gives how good it is for them, or 0 for somebody nobody knows.
func dug(name: String, item: String, many: int, care: float) -> int:
	var state := _home().state
	var player := Whose.id_of(state, name)
	if player == "" or Whose.is_staff(player) or many <= 0:
		return 0
	var grade := Trades.grade(Trades.level(state, player, Trades.MINER), care, Trades.MINER)
	var now := of(state, player).duplicate(true)
	var lots: Array = now.get_or_add("left", {}).get_or_add(item, [])
	var room: int = MOST_LEFT - lots.reduce(func(sum, lot): return sum + lot[1], 0)
	if room > 0:
		_add(lots, grade, mini(many, room), _home().learning.digs_for(player))
	var all: Dictionary = now.get_or_add("all", {})
	all[item] = all.get(item, 0) + many
	var best: Dictionary = now.get("best", {})
	if best.is_empty() or [care, many] > [best.care, best.many]:
		now.best = {"what": item, "many": many, "care": care}
	_put(player, now)
	return grade


static func _add(lots: Array, grade: int, many: int, times: int) -> void:
	if not lots.is_empty() and lots[-1][0] == grade and lots[-1][2] == times:
		lots[-1][1] += many
	else:
		lots.append([grade, many, times])


# This many have been used, so they come off the count, one at a time from whoever's next. Gives {player's id: [[grade, times], for each of theirs]}.
func use(item: String, many: int) -> Dictionary:
	var out := {}
	var changed_ones := {}
	for i in many:
		var by := _next(item, changed_ones)
		if by == "":
			break
		var now: Dictionary = changed_ones.get_or_add(by, of(_home().state, by).duplicate(true))
		var lots: Array = now.left[item]
		out.get_or_add(by, []).append([lots[0][0], lots[0][2]])
		lots[0][1] -= 1
		if lots[0][1] <= 0:
			lots.pop_front()
		if lots.is_empty():
			now.left.erase(item)
		_used[by] = _used.get(by, 0) + 1
		_last[by] = _last.values().reduce(func(most, one): return maxi(most, one), 0) + 1
	for player: String in changed_ones:
		_put(player, changed_ones[player])
	return out


# Whoever has some of it left and has had the fewest used today, or whose turn was longest ago when that's the same.
func _next(item: String, now: Dictionary) -> String:
	var out := ""
	var all: Dictionary = _home().state.get("miners", {})
	for player: String in all:
		if not now.get(player, all[player]).get("left", {}).has(item):
			continue
		var fewer: int = _used.get(player, 0) - _used.get(out, 0)
		if out == "" or fewer < 0 or fewer == 0 and _last.get(player, 0) < _last.get(out, 0):
			out = player
	return out


# Ore's gone into a bar or a tool: {item: how many lumps}. Gives the ids of whoever dug it.
func melted(ore: Dictionary) -> Array:
	var worth := {}
	for item: String in ore:
		var used := use(item, ore[item])
		for player: String in used:
			worth[player] = worth.get(player, 0.0) + _worth(used[player]) / Smelting.NEEDS
	for player: String in worth:
		_home().learning.mined(player, worth[player])
	return worth.keys()


# A thunder egg's sold, and it teaches as much as a bar. Gives whose it was, as {by, what, grade}, or {} for nobody's.
func egg_sold(item: String) -> Dictionary:
	var used := use(item, 1)
	for player: String in used:
		_home().learning.mined(player, _worth(used[player]))
		return {"by": player, "what": item, "grade": used[player][0][0]}
	return {}


static func _worth(used: Array) -> float:
	return used.reduce(func(sum, one): return sum + Learning.TEACHES[one[0]] * one[1], 0.0)


func _put(player: String, now: Dictionary) -> void:
	_home().change({"do": "miner", "player": player, "now": now})


# Perks.SEND_UP: what they carry of SENDS goes up in the ore cart from a landing, to the crates the furnace uses, so a friend can pour it while
# they're still down there. What doesn't fit stays with them, and it's only their go for the day if something went.
func send_up(name: String, from: Vector2i) -> String:
	var home := _home()
	if not can_send(home.state, name, from):
		return Homestead.NONSENSE
	var bag := home.carried(name)
	var goods := to_send(bag)
	if goods.is_empty():
		return NOTHING_TO_SEND
	var furnaces: Array = home.state.builds.keys().filter(func(id): return Smelting.is_furnace(home.state.builds[id]))
	if furnaces.is_empty():
		return NO_FURNACE
	# All of it at once, so a crate that isn't for ore is only used once the rest are full.
	var by_them := []
	for id: int in furnaces:
		for crate: int in Homestead.storage_for(home.state, Plot.middle_of(home.state.builds[id]), true):
			if not crate in by_them:
				by_them.append(crate)
	var crates := Pockets.new(home, "", 0, null, by_them)
	var over := crates.give_what_fits(goods)
	crates.keep()
	var went := {}
	for item: String in goods:
		var many: int = goods[item] - over.get(item, 0)
		if many > 0:
			went[item] = many
			Carry.take(bag, item, many)
	if went.is_empty():
		return NO_ROOM
	home.set_carried(name, bag)
	var player := Whose.id_of(home.state, name)
	home.change({"do": "miner", "player": player, "now": of(home.state, player).merged({"sent": int(home.state.day)}, true), "went": went, "by": name})
	return ""


# Whether they've the perk, haven't used it today and are at a landing (from) and not the mouth.
static func can_send(state: Dictionary, name: String, from: Vector2i) -> bool:
	var player := Whose.id_of(state, name)
	return from != Mine.NOWHERE and from != Landings.MOUTH and Perks.has(state, player, Trades.MINER, Perks.SEND_UP) and of(state, player).get("sent", 0) != int(state.day)


# What they've got on them to send, {item: many}.
static func to_send(person: Dictionary) -> Dictionary:
	var out := {}
	for item: String in SENDS:
		var many := Carry.count(person, item)
		if many > 0:
			out[item] = many
	return out


# Perks.YOUR_MARK: the nearest build of this kind says it's their metal, and no other does. "" takes it off.
func put_mark(name: String, what: String) -> String:
	var home := _home()
	var state := home.state
	var player := Whose.id_of(state, name)
	if not Perks.has(state, player, Trades.MINER, Perks.YOUR_MARK) or what != "" and not what in can_mark(state, player):
		return Homestead.NONSENSE
	var on := 0
	if what != "":
		var spot := home.spot_of(name) if Homestead.where_of(state, name) == Town.STOP else Plot.START_SPOTS[0]
		var free: Array = state.builds.keys().filter(func(id): return state.builds[id].what == what and is_free(state, state.builds[id], player))
		free.sort_custom(func(a, b): return Plot.far_from(spot, Plot.area(state.builds[a])) < Plot.far_from(spot, Plot.area(state.builds[b])))
		on = free[0]
		if Whose.now(state, state.builds[on].get("mark", "")) != player:
			home.set_build(on, {"mark": player})
	# All of them, as an id that's changed can have left more than one.
	for id: int in state.builds.keys():
		if id != on and state.builds[id].has("mark") and Whose.now(state, state.builds[id].mark) == player:
			var build: Dictionary = state.builds[id].duplicate(true)
			build.erase("mark")
			home.change({"do": "build", "id": id, "build": build})
	return ""


# The metal something's made with, "copper" or "iron", or "" for none.
static func metal_in(what: String) -> String:
	for bars: String in Smelting.MAKES:
		if Things.BUILDS[what].get("cost", {}).has(bars):
			return bars.trim_suffix("_bars")
	return ""


# A finished build that nobody else has their mark on.
static func is_free(state: Dictionary, build: Dictionary, player: String) -> bool:
	var by := Whose.now(state, build.get("mark", ""))
	return build.get("left", 0) <= 0 and (by in ["", player] or Whose.name_of(state, by) == "")


# The kinds of build at the stop that a player could mark: made with a metal they've brought up themselves.
static func can_mark(state: Dictionary, player: String) -> Array:
	var out := []
	for build: Dictionary in state.builds.values():
		var metal := metal_in(build.what)
		if metal != "" and not build.what in out and of(state, player).get("all", {}).get(metal + "_ore", 0) > 0 and is_free(state, build, player):
			out.append(build.what)
	out.sort()
	return out


# The build with their mark on it, or 0.
static func marked_by(state: Dictionary, player: String) -> int:
	for id: int in state.builds:
		if state.builds[id].has("mark") and Whose.now(state, state.builds[id].mark) == player:
			return id
	return 0


# How many lumps of theirs haven't been poured yet.
static func waiting(state: Dictionary, player: String) -> int:
	var left: Dictionary = of(state, player).get("left", {})
	return Deposits.ORES.values().reduce(func(sum, ore): return sum + left.get(ore, []).reduce(func(all, lot): return all + lot[1], 0), 0)


# "Kit's copper", for what somebody else has just poured, or "" when it's all their own.
static func poured_words(state: Dictionary, change: Dictionary) -> String:
	var others: Array = change.get("from", []).map(func(player): return Whose.name_of(state, player)).filter(func(name): return not name in ["", change.by])
	return "" if others.is_empty() else MARKED % [Things.names(others), change.item.trim_suffix("_bars")]


# "Kit's copper", for a build with somebody's mark on it, or "".
static func mark_words(state: Dictionary, build: Dictionary) -> String:
	var by := Whose.name_of(state, build.mark) if build.has("mark") else ""
	return MARKED % [by, metal_in(build.what)] if by != "" else ""


# Perks.SHORT: a line for the morning card on each metal anyone's plans are short of. Never one the stop hasn't come across.
static func short_lines(state: Dictionary) -> Array:
	var needs := {}
	for want: Dictionary in state.get("wanted", {}).values():
		_add_up(needs, Things.BUILDS[want.what].get("cost", {}))
	for building: Dictionary in Carpentry.still_needed(state):
		_add_up(needs, building.needs)
	var out := []
	for bars: String in Smelting.MAKES:
		var wants: int = needs.get(bars, 0)
		if bars == Smelting.BARS:
			var each: int = Things.RECIPES[Roofs.COPPER].gives
			wants += ceili(maxi(needs.get(Roofs.COPPER, 0) - Tutorial.have(state, Roofs.COPPER), 0) / float(each))
		var short := wants - Tutorial.have(state, bars) - _at_furnaces(state, bars)
		var melts: Array = Smelting.MAKES[bars]
		if short <= 0 or not ([bars] + melts).any(func(item): return Discovered.knows(state, item)):
			continue
		var makes: int = melts.reduce(func(sum, item): return sum + Tutorial.have(state, item), 0) / Smelting.NEEDS
		out.append(SHORT % Things.some(bars, short, "more ") + (ENOUGH if makes >= short else NO_ORE if makes == 0 else SOME_ORE % makes))
	return out


# How many bars of it are cooling, or still to be poured.
static func _at_furnaces(state: Dictionary, bars: String) -> int:
	var out := 0
	for build: Dictionary in state.builds.values():
		if Smelting.is_furnace(build):
			out += Smelting.moulds(build).size() if Smelting.bars_of(build) == bars else 0
			out += Smelting.pot(build).bars if Smelting.pot(build).get("item", "") == bars else 0
	return out


static func _add_up(needs: Dictionary, cost: Dictionary) -> void:
	for item: String in cost:
		needs[item] = needs.get(item, 0) + cost[item]


# On every PC.
static func apply(to: Dictionary, change: Dictionary) -> void:
	to.get_or_add("miners", {})[change.player] = change.now


# A player goes by a new id (Whose.changed). Everything they'd dug under both is theirs.
static func changed(to: Dictionary, from: String, player: String) -> void:
	var everyone: Dictionary = to.get("miners", {})
	if from == player or not everyone.has(from):
		return
	var was: Dictionary = everyone[from]
	var now: Dictionary = everyone.get(player, {}).duplicate(true)
	for item: String in was.get("left", {}):
		# Theirs from before is the older.
		var lots: Array = was.left[item].duplicate(true)
		for lot: Array in now.get("left", {}).get(item, []):
			_add(lots, lot[0], lot[1], lot[2])
		now.get_or_add("left", {})[item] = lots
	for item: String in was.get("all", {}):
		now.get_or_add("all", {})[item] = now.all.get(item, 0) + was.all[item]
	if was.has("best") and (not now.has("best") or [was.best.care, was.best.many] > [now.best.care, now.best.many]):
		now.best = was.best
	if was.has("sent"):
		now.sent = maxi(was.sent, now.get("sent", 0))
	everyone.erase(from)
	everyone[player] = now


# What anyone can have dug that's counted.
static func counts(item: Variant) -> bool:
	return item is String and (item in Deposits.ORES.values() or item in ThunderEggs.items())


# As a save's opened: whatever isn't what it should be goes.
static func drop_bad(state: Dictionary) -> void:
	for build: Variant in state.get("builds", {}).values():
		if build is Dictionary and build.has("mark") and not (build.mark is String and build.mark != "" and Things.BUILDS.has(build.get("what")) and metal_in(build.what) != ""):
			build.erase("mark")
	var out := {}
	var everyone: Variant = state.get("miners")
	for player in everyone if everyone is Dictionary else {}:
		var one: Variant = everyone[player]
		if not player is String or player == "" or not one is Dictionary:
			continue
		var now := {}
		var left: Variant = one.get("left")
		for item in left if left is Dictionary else {}:
			var lots := []
			var room := MOST_LEFT
			for lot: Variant in left[item] if counts(item) and left[item] is Array else []:
				if lot is Array and lot.size() == 3 and lot[0] is int and Trades.WORDS.has(lot[0]) and lot[1] is int and lot[1] > 0 and lot[2] is int and lot[2] in [1, int(Learning.FROM_AHEAD)] and room > 0:
					_add(lots, lot[0], mini(lot[1], room), lot[2])
					room -= mini(lot[1], room)
			if not lots.is_empty():
				now.get_or_add("left", {})[item] = lots
		var all: Variant = one.get("all")
		for item in all if all is Dictionary else {}:
			if counts(item) and all[item] is int and all[item] > 0:
				now.get_or_add("all", {})[item] = all[item]
		var best: Variant = one.get("best")
		if best is Dictionary and counts(best.get("what")) and best.get("many") is int and best.many > 0 and best.get("care") is float and is_finite(best.care):
			now.best = {"what": best.what, "many": best.many, "care": clampf(best.care, 0.0, 1.0)}
		if one.get("sent") is int:
			now.sent = mini(one.sent, int(state.get("day", 1)))
		if not now.is_empty():
			out[player] = now
	state.miners = out
