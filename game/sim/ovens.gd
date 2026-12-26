class_name Ovens
extends RefCounted

# The ovens and hand mills, on the host. An oven works as a fryer does: it changes only on a click and at the end of the day,
# and while a tray bakes nothing is sent, as every PC works out its stage from when it went in (see Baking).
#
# A click names the step the clicker saw and the oven's action count they saw, judged on the cook clock when it was made, as
# far back as Fryers.LATE_SLACK. If the oven has moved on since and the step no longer fits, nothing happens, and the clicker
# hears who got there first.

const STEPS := ["put_in", "take"]

var _land: WeakRef
# {name: cook clock} of each person's last lot milled. Only the host's, so it isn't saved or sent.
var _milled := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# One click (or F) at an oven. slot is the hand's slot of the hotbar, seen the oven's acts the clicker saw, and now the cook
# clock when they clicked.
func bake(name: String, id: int, does: String, slot: int, seen: int, now: float) -> String:
	var home := _home()
	var state := home.state
	var oven: Variant = state.builds.get(id)
	if not oven is Dictionary or oven.what != "oven" or oven.get("left", 0) > 0 or not does in STEPS:
		return Homestead.NONSENSE
	var bar: Array = state.people[name].bar
	if slot < 0 or slot >= bar.size():
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, oven)
	if off != "":
		return off
	var clock: float = state.get("cook_clock", 0.0)
	var at := clock if is_nan(now) else clampf(now, clock - Fryers.LATE_SLACK, clock)
	var held: String = bar[slot].item if bar[slot] != null else ""
	var next := Baking.next(oven, held, Baking.carries(state.people[name]), at)
	if next != does:
		var by: String = oven.get("last_by", "")
		if oven.get("acts", 0) > seen and by != "" and by != name:
			return Dishes.BEATEN % by
		return Baking.words(oven, next, held, Baking.carries(state.people[name]), at) if next == "wait" else ""
	var tray: Dictionary = oven.get("tray", {})
	var item := ""
	var many := 0
	var grade := 0
	var put_in_by := ""
	if does == "put_in":
		var food := Baking.food_to_put(held, Baking.carries(state.people[name]))
		var needs: int = Baking.BAKES[food].needs
		var carry := home.carried(name)
		var got := 0
		if not Ages.is_food(food) and carry.bar[slot] != null and carry.bar[slot].item == food:
			got += Bag.take_from(carry.bar, slot, needs)
		got += Carry.take(carry, food, needs - got)
		if got < needs:
			return Homestead.NONSENSE
		home.set_carried(name, carry)
		# Judged from when they clicked, as a fryer's lowering is.
		tray = {"food": food, "count": Baking.BAKES[food].gives, "in_at": at, "in_by": name}
		if Perks.has(state, Whose.id_of(state, name), Trades.BAKER, Perks.LOW_FLAME):
			tray.low = true
		item = food
		many = needs
		home.staff.worth.turned({food: needs}, Baking.BAKES[food].makes, Baking.BAKES[food].gives)
		home.costs.turned({food: needs}, Baking.BAKES[food].makes, Baking.BAKES[food].gives)
	else:
		item = Baking.comes_out(tray, at)
		var carry := home.carried(name)
		# It's whoever put the tray in's, whoever takes it out, and as good for the last of it as for the first.
		var is_helped: bool = tray.get("helped", tray.get("in_by", "") != name)
		var well := Baking.how_well(tray, at, is_helped)
		var like := {Ages.HOME: true}.merged(Trades.mark(state, tray.get("in_by", ""), Trades.BAKER, well, is_helped)) if Baking.is_home(item) else {}
		put_in_by = tray.get("in_by", "")
		grade = Trades.grade_of(like)
		many = tray.count - Carry.put(carry, item, tray.count, like)
		if many <= 0:
			return home.no_room()
		home.set_carried(name, carry)
		if item == Ages.BURNT:
			home.today.burnt += many
			home.costs.wasted({Baking.BAKES[tray.food].makes: many}, true)
		tray = tray.merged({"count": tray.count - many, "well": well, "helped": is_helped}, true) if tray.count > many else {}
	home.set_build(id, {"tray": tray, "acts": oven.get("acts", 0) + 1, "last_by": name})
	home.change({"do": "oven", "id": id, "did": does, "by": name, "item": item, "many": many, "at": Plot.middle_of(oven), "baker": put_in_by}.merged({"grade": grade, "in_by": put_in_by} if grade > 0 else {}))
	return ""


# At the end of the day: a tray left in bakes overnight and is just done at dawn, with its whole time to burn after.
func end_of_day() -> void:
	var home := _home()
	var clock: float = home.state.get("cook_clock", 0.0)
	for id in home.state.builds.keys():
		var oven: Dictionary = home.state.builds[id]
		if oven.what != "oven" or oven.get("tray", {}).is_empty():
			continue
		var tray := Baking.after_night(oven.tray, clock)
		if tray != oven.tray:
			home.set_build(id, {"tray": tray})


# One lot ground at a hand mill: the wheat from what I carry, then the storage the mill can reach, and the flour into my
# hands, or that storage when they're full. Two people can mill at one mill at once, each from their own.
func mill(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	var mill_build: Variant = state.builds.get(id)
	if not mill_build is Dictionary or mill_build.what != "hand_mill" or mill_build.get("left", 0) > 0:
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, mill_build)
	if off != "":
		return off
	var clock: float = state.get("cook_clock", 0.0)
	if _milled.has(name) and clock - float(_milled[name]) < Baking.LEAST:
		return Baking.TOO_FAST
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(mill_build))
	if not pockets.take(Baking.MILL_TAKES):
		return Baking.NO_WHEAT
	if not pockets.give(Baking.MILL_GIVES):
		return home.no_room()
	pockets.keep()
	var made: Dictionary = home.today.get_or_add("made", {})
	made.flour = made.get("flour", 0) + Baking.MILL_GIVES.flour
	home.staff.worth.turned(Baking.MILL_TAKES, "flour", Baking.MILL_GIVES.flour)
	home.costs.turned(Baking.MILL_TAKES, "flour", Baking.MILL_GIVES.flour)
	_milled[name] = clock
	home.change({"do": "milled", "id": id, "by": name, "at": Plot.middle_of(mill_build)})
	return ""


# A ball of dough at a prep table (see Pastries.DOUGHS): from what I carry, then the storage the table cooks from, and into
# my hands, or that storage when they're full.
func dough(name: String, id: int, kind: String) -> String:
	var table := _table(name, id)
	if table.is_empty() or not Pastries.DOUGHS.has(kind):
		return Homestead.NONSENSE
	var off := _home().why_not_reach(name, table)
	if off != "":
		return off
	return _make(name, table, Pastries.DOUGHS[kind], {kind: 1}, {"do": "shaped", "id": id, "by": name, "item": kind, "many": 1})


# A tray of raw pastries at a prep table: a ball of dough and the fillings, in any order, as many as the shape holds. A
# pairing nobody's made before goes in the land's log, for everyone. is_again makes the dough as well if there's none (Perks.AGAIN).
func shape(name: String, id: int, kind: String, fillings: Array, dough_kind: String, is_again := false) -> String:
	var table := _table(name, id)
	if table.is_empty() or not Pastries.can_hold(kind, fillings) or not Pastries.DOUGHS.has(dough_kind):
		return Homestead.NONSENSE
	var off := _home().why_not_reach(name, table)
	if off != "":
		return off
	var made := Pastries.raw_of(Pastries.id_of(kind, fillings, dough_kind != Pastries.BUTTER))
	var tray: int = Pastries.SHAPES[kind].tray
	var takes := Pastries.takes(kind, fillings, dough_kind)
	if is_again:
		if not Perks.has(_home().state, Whose.id_of(_home().state, name), Trades.BAKER, Perks.AGAIN):
			return Homestead.NONSENSE
		if Pockets.new(_home(), name, 0, Plot.middle_of(table), Kitchen.cooks_from(_home().state, table)).count(dough_kind) == 0:
			takes.erase(dough_kind)
			for item: String in Pastries.DOUGHS[dough_kind]:
				takes[item] = takes.get(item, 0) + Pastries.DOUGHS[dough_kind][item]
	var why := _make(name, table, takes, {made: tray},
		{"do": "shaped", "id": id, "by": name, "item": made, "many": tray})
	if why != "":
		return why
	var found := Pastries.found_id(kind, fillings)
	if Pastries.pairing(kind, fillings) > 0 and not found in _home().state.get("pastries_found", []):
		_home().change({"do": "found_pastry", "item": found, "by": name})
	return ""


# A tray of raw mince pies: a jar of fruit mince and a ball of either dough.
func mince(name: String, id: int, dough_kind: String) -> String:
	var table := _table(name, id)
	if table.is_empty() or not Pastries.DOUGHS.has(dough_kind):
		return Homestead.NONSENSE
	var off := _home().why_not_reach(name, table)
	if off != "":
		return off
	if Pockets.new(_home(), name, 0, Plot.middle_of(table), Kitchen.cooks_from(_home().state, table)).count(Pastries.FRUIT) == 0:
		return Pastries.NO_FRUIT
	return _make(name, table, {dough_kind: 1, Pastries.FRUIT: 1}, {Pastries.RAW_MINCE: Pastries.MINCE_TRAY},
		{"do": "shaped", "id": id, "by": name, "item": Pastries.RAW_MINCE, "many": Pastries.MINCE_TRAY})


func _table(name: String, id: int) -> Dictionary:
	var table: Variant = _home().state.builds.get(id)
	if not table is Dictionary or table.what != "prep_table" or table.get("left", 0) > 0 or not _home().state.people.has(name):
		return {}
	return table


func _make(name: String, table: Dictionary, takes: Dictionary, gives: Dictionary, said: Dictionary) -> String:
	var home := _home()
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(table), Kitchen.cooks_from(home.state, table))
	if not takes.keys().all(func(item): return pockets.count(item) >= takes[item]):
		return Pastries.NO_DOUGH if takes.keys().any(func(item): return Pastries.DOUGHS.has(item) and pockets.count(item) < takes[item]) \
			else Carpentry.still_needs(takes, pockets.count)
	pockets.take(takes)
	if not pockets.give(gives):
		return home.no_room()
	pockets.keep()
	home.staff.worth.turned(takes, said.item, said.many)
	home.costs.turned(takes, said.item, said.many)
	home.change(said.merged({"at": Plot.middle_of(table)}))
	return ""
