class_name People
extends RefCounted

# Players by name. A player's name is kept all over state, as a key or a value, so renaming one goes field by field, and only
# where the field means a player: a staff member can have a player's name in an old save.
#
# Anything new that keeps a player's name goes in rename too. test_rename's whole-game sweep looks for any that doesn't.

# In state, keyed by a player's name. Players and staff share prepping.
const KEYED := ["contacts", "heard", "work", "heading", "carrying", "hands_on", "gloom", "energy"]
const KEYED_IN_PHONE := ["swapped", "rang"]
const KEYED_IN_REPORT := ["drew", "built", "praised"]
const LISTS_IN_REPORT := ["has_paid", "passed_out", "stored_for"]
# In state, each holding things with a player's name as their by.
const BY := ["plans", "wanted", "roofs", "builds", "strings", "soil", "orders", "zones", "moves", "fields"]
const PIECES := ["floors", "walls"]


# Moves everything in state that holds the player from over to to, on every PC. Does nothing unless from is a player and to
# isn't, so having it twice does no harm.
static func rename(state: Dictionary, from: String, to: String) -> void:
	var people: Variant = state.get("people")
	if from == to or not people is Dictionary or not people.has(from) or people.has(to):
		return
	# Players go by where they are in the list, so the list stays in the same order.
	rekey(people, from, to)
	var person: Variant = people[to]
	if person is Dictionary and person.get("look") is Dictionary:
		people[to] = person.merged({"look": person.look.merged({"name": to}, true)}, true)
	# Someone on staff with the same name is in these too, and it can't be told which is which. Only from an old save, and
	# both are cleared whenever it's opened.
	var is_staff: bool = state.get("staff", {}).has(from)
	for field in KEYED + ([] if is_staff else ["prepping"]):
		rekey(state.get(field), from, to)
	Christmas.rename(state, from, to)
	var phone: Variant = state.get("phone")
	if phone is Dictionary:
		for field in KEYED_IN_PHONE:
			rekey(phone.get(field), from, to)
		_swap_values(phone.get("callers"), from, to)
	var report: Variant = state.get("report")
	if report is Dictionary:
		for field in KEYED_IN_REPORT:
			rekey(report.get(field), from, to)
		for field in LISTS_IN_REPORT:
			if report.get(field) is Array:
				report[field] = swapped(report[field], from, to)
		for one: Dictionary in report.get("found", []):
			one.who = swapped(one.who, from, to)
	# Every job at a workbench, or by hand, knows who asked for it: what's made goes to them.
	var work: Variant = state.get("work")
	if work is Dictionary:
		for who in work:
			var jobs: Variant = work[who].get("jobs") if work[who] is Dictionary else null
			if jobs is Array and jobs.any(func(job): return job is Dictionary and job.get("by") == from):
				work[who] = work[who].merged({"jobs": jobs.map(func(job): return _with(job, "by", from, to))}, true)
	for field in BY:
		var all: Variant = state.get(field)
		if all is Dictionary:
			for key in all:
				all[key] = _with(all[key], "by", from, to)
	var builds: Variant = state.get("builds")
	if builds is Dictionary:
		for id in builds:
			var build: Variant = builds[id]
			if not build is Dictionary:
				continue
			build = _with(build, "tuned_by", from, to)
			if not is_staff:
				build = _with(build, "served_by", from, to)
			if build.get("takes") is Dictionary and build.takes.get("by") == from:
				build = build.merged({"takes": _with(build.takes, "by", from, to)}, true)
			# A fryer knows who last did something to it, and who put the food in, lowered and shook it.
			build = _with(build, "last_by", from, to)
			if build.get("basket") is Dictionary and not build.basket.is_empty():
				var basket: Dictionary = _with(_with(build.basket, "down_by", from, to), "shaken_by", from, to)
				if basket.get("in_by") is Array and basket.in_by.has(from):
					basket = basket.merged({"in_by": swapped(basket.in_by, from, to)}, true)
				build = build.merged({"basket": basket}, true)
			# A furnace knows when each person's bars are cool.
			if build.get("cools_for") is Dictionary and build.cools_for.has(from):
				var cools: Dictionary = build.cools_for.duplicate()
				rekey(cools, from, to)
				build = build.merged({"cools_for": cools}, true)
			# And whose tool is in its pot, and in its mould.
			for field in ["pot", "casting"]:
				if build.get(field) is Dictionary and build[field].has("by"):
					build = build.merged({field: _with(build[field], "by", from, to)}, true)
			# An oven knows who put its tray in.
			if build.get("tray") is Dictionary and not build.tray.is_empty():
				build = build.merged({"tray": _with(build.tray, "in_by", from, to)}, true)
			builds[id] = build
	for field in PIECES:
		var pieces: Variant = state.get(field)
		if pieces is Dictionary:
			for at in pieces:
				pieces[at] = _with(_with(pieces[at], "drew", from, to), "built", from, to)
	_swap_values(state.get("no_parking"), from, to)
	_swap_values(state.get("promoted_by"), from, to)
	_swap_values(state.get("played_as"), from, to)
	Paper.rename(state.get("paper"), from, to)
	_rename_in_town(state, from, to)
	_rename_in_mine(state, from, to)
	var regulars: Variant = state.get("regulars")
	if regulars is Dictionary:
		for id in regulars:
			var regular: Variant = regulars[id]
			if regular is Dictionary and regular.get("heard_by") is Array:
				regulars[id] = regular.merged({"heard_by": swapped(regular.heard_by, from, to)}, true)


# Who's working at which deposit and who's owed ore, and what's been taken today, by name for whoever has no player id. And who's
# helped with each deposit, and set each wedge.
static func _rename_in_mine(state: Dictionary, from: String, to: String) -> void:
	var mine: Variant = state.get("mine")
	if not mine is Dictionary:
		return
	for field in ["took", "owed", "owed_eggs", "on"]:
		rekey(mine.get(field), from, to)
	# Whoever has the pickaxe off the hook, and whose it is.
	if mine.get("hook") is Dictionary:
		mine.hook = _with(_with(mine.hook, "by", from, to), "of", from, to)
	if mine.get("coal") is Dictionary and mine.coal.get("by") is Array:
		mine.coal = mine.coal.merged({"by": swapped(mine.coal.by, from, to)}, true)
	var deposits: Variant = mine.get("deposits")
	if deposits is Dictionary:
		for first in deposits:
			var work: Variant = deposits[first]
			if not work is Dictionary:
				continue
			if work.get("by") is Array:
				work = work.merged({"by": swapped(work.by, from, to)}, true)
			if work.get("wedges") is Array:
				work = work.merged({"wedges": work.wedges.map(func(wedge): return _with(wedge, "by", from, to))}, true)
			deposits[first] = work


# Who found what in town, who's been there today and who the keepers remember, everyone in Wal's cabs, and who bought what's
# coming from town.
static func _rename_in_town(state: Dictionary, from: String, to: String) -> void:
	var town: Variant = state.get("town")
	if town is Dictionary:
		var found: Variant = town.get("found")
		if found is Dictionary:
			for item in found:
				found[item] = _with(found[item], "by", from, to)
		rekey(town.get("trips"), from, to)
		var remembers: Variant = town.get("remembers")
		if remembers is Dictionary:
			for shop in remembers:
				remembers[shop] = _with(remembers[shop], "by", from, to)
	var taxi: Variant = state.get("taxi")
	if taxi is Dictionary:
		for key in taxi:
			var cab: Variant = taxi[key]
			if not cab is Dictionary:
				continue
			cab = _with(cab, "by", from, to)
			if cab.get("riders") is Array:
				cab = cab.merged({"riders": swapped(cab.riders, from, to)}, true)
			rekey(cab.get("holds"), from, to)
			taxi[key] = cab
	var orders: Variant = state.get("orders")
	if orders is Dictionary:
		for id in orders:
			if orders[id] is Dictionary and orders[id].get("buyers") is Array:
				orders[id] = orders[id].merged({"buyers": swapped(orders[id].buyers, from, to)}, true)
	var builds: Variant = state.get("builds")
	if builds is Dictionary:
		for id in builds:
			if builds[id] is Dictionary and builds[id].get("from_town") is Array:
				builds[id] = builds[id].merged({"from_town": swapped(builds[id].from_town, from, to)}, true)


# The name someone who's been here will have when they're back under the name they bring: the same if it's what they're
# called here, or as near to it as nobody else here has. Never a player's, a staff member's or waiting's, the name of someone
# asking for work. A host opening a save has nobody asking yet.
static func name_back(state: Dictionary, here: String, brought: String, waiting := "") -> String:
	if brought == here:
		return here
	var taken: Array = state.get("people", {}).keys().filter(func(name): return name != here) + state.get("staff", {}).keys()
	if waiting != "":
		taken.append(waiting)
	return Looks.unused_name(brought, taken)


# A dictionary's key from changed to to, in the same place among the others. Nothing changes unless from's there and to isn't.
static func rekey(list: Variant, from: Variant, to: Variant) -> void:
	if not list is Dictionary or not list.has(from) or list.has(to):
		return
	var before: Dictionary = list.duplicate()
	list.clear()
	for key in before:
		list[to if typeof(key) == typeof(from) and key == from else key] = before[key]


# A copy of a list of names, with from as to.
static func swapped(names: Array, from: String, to: String) -> Array:
	return names.map(func(name): return to if name is String and name == from else name)


static func _swap_values(list: Variant, from: String, to: String) -> void:
	if list is Dictionary:
		for key in list:
			if list[key] is String and list[key] == from:
				list[key] = to


# A copy of one, with field as to if it was from, or the same one if it wasn't.
static func _with(one: Variant, field: String, from: String, to: String) -> Variant:
	if one is Dictionary and one.get(field) is String and one[field] == from:
		return one.merged({field: to}, true)
	return one
