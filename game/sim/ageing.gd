class_name Ageing
extends RefCounted

# Food getting older, on the host only: once a game hour and at the end of the day. Food nobody's stamped yet gets its day
# and the hour it goes off where it's kept; food that's changed place is rated again for where it is now; and produce whose
# hour has come, or a hot dish dried out in a hotbox, turns into rotten food (see rot). Each lot in a stack ages by itself
# (see Bag.stamp_of).
# Dishes only get a day: Kitchen.spoil counts their nights. Only builds and people whose slots really changed are sent.
# Every PC reads ages off the stamps and the synced clock (Ages.set_clock), so nothing else is.

var _land: WeakRef
# Real seconds since the last pass, and the game hour it ran at (below 0 until the first step).
var _since := 0.0
var _ran_at := -1.0
# What rotted in the pass going on, and how many of each thing, for the books.
var _rotted := 0
var _off := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Once every game hour of play, or of game time when it goes by fast.
func step(seconds: float) -> void:
	var state := _home().state
	var now := Pages.now(state)
	if _ran_at < 0.0:
		_ran_at = now
	_since += seconds
	if _since < Day.SECONDS_AN_HOUR and now - _ran_at < 1.0:
		return
	Ages.set_clock(state)
	run()


# Ages everything on the land by the clock in Ages. Gives how many turned rotten, and adds them to today's.
func run() -> int:
	var home := _home()
	var state := home.state
	_since = 0.0
	_ran_at = Ages.now
	_rotted = 0
	_off = {}
	var builds := {}
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if not build.has("slots"):
			continue
		var slots: Variant = _aged(build.slots, Ages.place_of(build.what))
		if slots != null:
			builds[id] = slots
	var people := {}
	for name in state.people:
		var person: Dictionary = state.people[name]
		var fields := {}
		for list in ["bar", "pack"]:
			var row: Variant = _aged(person.get(list, []), "shelf")
			if row != null:
				fields[list] = row
		if not fields.is_empty():
			people[name] = fields
	# Sent once the looking's done, so nothing changes under it.
	for id in builds:
		home.set_build(id, {"slots": builds[id]})
	for name in people:
		home.set_person(name, people[name])
	home.costs.wasted(_off)
	# Goods in the Stocker's arms are only stamped, so they don't count as fresh wherever they're put down. They're the
	# host's own, so nothing's sent.
	for walker in home.staff.walkers:
		for load in walker.get("loads", []):
			if Ages.is_food(load.item):
				load.like = _dated(load)
	home.today["rotted"] = home.today.get("rotted", 0) + _rotted
	return _rotted


# How old a load is, with each lot nobody's dated yet dated now.
static func _dated(load: Dictionary) -> Dictionary:
	var like: Dictionary = load.get("like", {})
	var lots: Array = like.get("lots", [like])
	if lots.all(func(lot): return lot.has("day")):
		return like
	return Bag.like_of(Bag.first_lots(like, load.many).map(func(lot): return lot if lot.has("day") else lot.merged(Ages.stamp(load.item, "shelf"))))


# The row aged, as a new array, or null when nothing in it changed. Slots that don't change stay the same dictionaries.
func _aged(row: Array, at: String) -> Variant:
	var out: Variant = null
	for i in row.size():
		var slot: Variant = row[i] if out == null else out[i]
		if slot == null:
			continue
		var item: String = slot.item
		if not Ages.is_food(item):
			continue
		if at == "hotbox" and Dishes.is_hot(item) and not Hot.slot_is_hot(slot):
			if out == null:
				out = row.duplicate()
			_rot(out, i, slot.count)
			continue
		var lots := Bag.lots_of(slot)
		var gone := 0
		var is_changed := false
		for n in lots.size():
			var lot: Dictionary = lots[n]
			if Ages.LIVES.has(item):
				if not lot.has("off") or lot.get("at", "") != at:
					lots[n] = lot.merged(Ages.moved(lot.merged({"item": item}), at), true)
					is_changed = true
				if Ages.now >= float(lots[n].off):
					gone += lots[n].count
			elif not lot.has("day"):
				lots[n] = lot.merged(Ages.stamp(item, at))
				is_changed = true
		if is_changed or gone > 0:
			if out == null:
				out = row.duplicate()
			out[i] = Bag.with_lots(slot, lots)
			if gone > 0:
				_rot(out, i, gone)
	return out


# This many of the slot, the first to go off, turn into rotten food.
func _rot(row: Array, i: int, many: int) -> void:
	_off[row[i].item] = _off.get(row[i].item, 0) + many
	_rotted += rot(row, i, many)


# The same for anyone, such as Kitchen.spoil. It goes onto rotten food in the row where there's room, then stays in the slot if
# all of it's rotten, and otherwise goes in an empty one. In a full row, what's left of a stack that's only partly rotten is
# lost: it's only rubbish, and there's nowhere to see it. Gives how many turned rotten.
static func rot(row: Array, i: int, many: int) -> int:
	var gone := Bag.take_from(row, i, many)
	var left := gone
	var most := Bag.stack_of(Ages.ROTTEN)
	for j in row.size():
		var other: Variant = row[j]
		if left > 0 and other != null and other.item == Ages.ROTTEN and other.count < most:
			var moved := mini(most - other.count, left)
			row[j] = other.merged({"count": other.count + moved}, true)
			left -= moved
	var empty := i if row[i] == null else row.find(null)
	if left > 0 and empty >= 0:
		row[empty] = {"item": Ages.ROTTEN, "count": left}
	return gone
