class_name Ageing
extends RefCounted

# Food getting older, on the host only: once a game hour and at the end of the day. Food nobody's stamped yet gets its day
# and the hour it goes off where it's kept; food that's changed place is rated again for where it is now; and produce whose
# hour has come, or a hot dish dried out in a hotbox, turns into rotten food, onto rotten food in the same row where there's
# room, and the rest in its own slot.
# Dishes only get a day: Kitchen.spoil counts their nights. Only builds and people whose slots really changed are sent.
# Every PC reads ages off the stamps and the synced clock (Ages.set_clock), so nothing else is.

var _land: WeakRef
# Real seconds since the last pass, and the game hour it ran at (below 0 until the first step).
var _since := 0.0
var _ran_at := -1.0
# What rotted in the pass going on.
var _rotted := 0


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
	# Goods in the Stocker's arms are only stamped, so they don't count as fresh wherever they're put down. They're the
	# host's own, so nothing's sent.
	for walker in home.staff.walkers:
		for load in walker.get("loads", []):
			if Ages.is_food(load.item) and load.get("like", {}).is_empty():
				load.like = Ages.stamp(load.item, "shelf")
	home.today["rotted"] = home.today.get("rotted", 0) + _rotted
	return _rotted


# The row aged, as a new array, or null when nothing in it changed. Slots that don't change stay the same dictionaries.
func _aged(row: Array, at: String) -> Variant:
	var out: Variant = null
	for i in row.size():
		var slot: Variant = row[i] if out == null else out[i]
		if slot == null:
			continue
		var item: String = slot.item
		var now_slot: Dictionary = slot
		if at == "hotbox" and Dishes.is_hot(item) and not Hot.slot_is_hot(slot):
			if out == null:
				out = row.duplicate()
			_rot(out, i)
			continue
		if Ages.LIVES.has(item):
			if not slot.has("off") or slot.get("at", "") != at:
				now_slot = slot.merged(Ages.moved(slot, at), true)
			if Ages.now >= float(now_slot.off):
				if out == null:
					out = row.duplicate()
				_rot(out, i)
				continue
		elif Ages.by_nights(item) and not slot.has("day"):
			now_slot = slot.merged(Ages.stamp(item, at))
		if not is_same(now_slot, slot):
			if out == null:
				out = row.duplicate()
			out[i] = now_slot
	return out


# The slot turns into rotten food: onto rotten food in the row first, where there's room, and the rest stays in the slot.
func _rot(row: Array, i: int) -> void:
	_rotted += rot(row, i)


# The same for anyone, such as Kitchen.spoil. Gives how many turned rotten.
static func rot(row: Array, i: int) -> int:
	var many: int = row[i].count
	var left := many
	var most := Bag.stack_of(Ages.ROTTEN)
	for j in row.size():
		if left <= 0:
			break
		var other: Variant = row[j]
		if j == i or other == null or other.item != Ages.ROTTEN or other.count >= most:
			continue
		var moved := mini(most - other.count, left)
		var topped: Dictionary = other.duplicate()
		topped.count = other.count + moved
		row[j] = topped
		left -= moved
	row[i] = null if left <= 0 else {"item": Ages.ROTTEN, "count": left}
	return many
