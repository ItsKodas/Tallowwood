class_name Carry
extends RefCounted

# What someone carries: their hotbar, then the backpack they're wearing. Everything that gives someone goods, takes them or
# counts them goes through here, so the two always work the same way. person is someone, or a working copy with bar, pack and
# back. What changes goods changes person.bar and person.pack in place. Nothing here ever loses or makes goods.


static func slots_of(back: String) -> int:
	return Things.ITEMS.get(back, {}).get("slots", 0)


# For someone from an older save, or new. A backpack longer than it should be is kept as it is, so nothing in it is lost.
static func fill_in(person: Dictionary) -> void:
	if not person.get("back") is String or not person.back in Things.PACKS:
		person.back = Things.STARTING_PACK
	if not person.get("pack") is Array:
		person.pack = []
	while person.pack.size() < slots_of(person.back):
		person.pack.append(null)


# The backpack slots that can be filled. Any past them can only be emptied.
static func room_in(person: Dictionary) -> int:
	return mini(slots_of(person.back), person.pack.size())


# The slot of one list where some of this would go first, or -1 if there's no room: a stack of the same thing, then an empty slot.
static func landing(person: Dictionary, list: String, item: String, like: Dictionary = {}) -> int:
	var slots: Array = person[list]
	var end: int = slots.size() if list == "bar" else room_in(person)
	for i in end:
		if Bag.same_stack(slots[i], item, like) and slots[i].count < Bag.stack_of(item):
			return i
	for i in end:
		if slots[i] == null:
			return i
	return -1


# How many more of something would go in.
static func room_for(person: Dictionary, item: String, like: Dictionary = {}) -> int:
	return Bag.room_for(person.bar, item, like) + Bag.room_for(person.pack.slice(0, room_in(person)), item, like)


static func everything(person: Dictionary) -> Array:
	return person.bar + person.get("pack", [])


static func count(person: Dictionary, item: String) -> int:
	return Bag.count(everything(person), item)


# Whether they've a tool of this kind on them, copper or bronze.
static func has_tool(person: Dictionary, kind: String) -> bool:
	return Things.of_kind(kind).any(func(item): return count(person, item) > 0)


# First onto stacks of the same thing, in the hotbar and then the backpack. Then into empty hotbar slots, then empty backpack
# slots. Gives back how many didn't fit.
static func put(person: Dictionary, item: String, many: int, like: Dictionary = {}) -> int:
	return _put_in_rows([person.bar, person.pack], [person.bar.size(), room_in(person)], item, many, like)


# Only into one of them: "bar" or "pack".
static func put_in(person: Dictionary, list: String, item: String, many: int, like: Dictionary = {}) -> int:
	return _put_in_rows([person[list]], [person.bar.size() if list == "bar" else room_in(person)], item, many, like)


# ends is how many slots of each row can be filled. Stacks of the same day first; a stack that takes goods keeps the older stamp.
static func _put_in_rows(rows: Array, ends: Array, item: String, many: int, like: Dictionary = {}) -> int:
	var food := Ages.is_food(item)
	for wants_started in [true, false]:
		for r in rows.size():
			var slots: Array = rows[r]
			for i in ends[r]:
				if many <= 0:
					return 0
				if wants_started:
					if not Bag.same_stack(slots[i], item, like):
						continue
				elif slots[i] != null:
					continue
				var already: int = slots[i].count if wants_started else 0
				var moved := mini(Bag.stack_of(item) - already, many)
				if moved > 0:
					if wants_started:
						slots[i] = Bag.with_count(slots[i], already + moved, like)
					else:
						var fresh := {"item": item, "count": moved}
						if food:
							fresh.merge(Bag.stamp_of(like))
						slots[i] = fresh
					many -= moved
	return many


# True if all of goods, {item: count}, fits at once.
static func fits(person: Dictionary, goods: Dictionary) -> bool:
	var trial := copy(person)
	for item in goods:
		if put(trial, item, goods[item]) > 0:
			return false
	return true


# From the backpack first, so what's in hand goes last. Food goes oldest first across both, a tie going the same way. Says how
# many it got. Adds a record to took for each stack, as Bag.take does.
static func take(person: Dictionary, item: String, many: int, took: Array = []) -> int:
	if not Ages.is_food(item):
		var taken := Bag.take(person.pack, item, many, took)
		return taken + Bag.take(person.bar, item, many - taken, took)
	# [row, slot], in the order Bag.take goes for each row: the last slots first.
	var order := []
	for row: Array in [person.pack, person.bar]:
		for i in range(row.size() - 1, -1, -1):
			if row[i] != null and row[i].item == item:
				order.append([row, i, order.size()])
	order.sort_custom(func(a, b):
		var one: Dictionary = a[0][a[1]]
		var other: Dictionary = b[0][b[1]]
		var da := Ages.day_of(one)
		var db := Ages.day_of(other)
		if da != db:
			return da < db
		var oa: float = one.get("off", INF)
		var ob: float = other.get("off", INF)
		if oa != ob:
			return oa < ob
		return a[2] < b[2])
	var got := 0
	for one in order:
		if got >= many:
			break
		var row: Array = one[0]
		var record := Bag.stamp_of(row[one[1]])
		var off := Bag.take_from(row, one[1], many - got)
		record["count"] = off
		took.append(record)
		got += off
	return got


# Moves up to this many from a slot of storage into what someone carries, and says how many went.
static func pour_in(from: Array, slot: int, person: Dictionary, many: int) -> int:
	var wanted := mini(from[slot].count, many)
	var moved := wanted - put(person, from[slot].item, wanted, Bag.stamp_of(from[slot]))
	if moved > 0:
		Bag.take_from(from, slot, moved)
	return moved


# The same, then from other stacks of the same thing until there are enough.
static func pour_like_in(from: Array, slot: int, person: Dictionary, many: int) -> int:
	var item: String = from[slot].item
	var out := pour_in(from, slot, person, many)
	for i in from.size():
		if out < many and from[i] != null and from[i].item == item:
			out += pour_in(from, i, person, many - out)
	return out


# A copy that's safe to change, for working out a request before it's kept. Without a backpack, nothing goes in one.
static func copy(person: Dictionary) -> Dictionary:
	return {"bar": person.bar.duplicate(true), "pack": person.get("pack", []).duplicate(true), "back": person.get("back", "")}
