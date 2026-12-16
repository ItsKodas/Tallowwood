class_name Bag
extends RefCounted

# Rows of slots, for hotbars and storage alike. A slot is null or {item, count}. Nothing here ever loses or makes goods.


static func empty(slots: int) -> Array:
	var out := []
	out.resize(slots)
	return out


static func starting_bar() -> Array:
	var out := empty(Things.BAR)
	for i in Things.TOOLS.size():
		out[i] = {"item": Things.TOOLS[i], "count": 1}
	return out


static func stack_of(item: String) -> int:
	if Things.is_a_tool(item):
		return 1
	var about: Dictionary = Things.ITEMS.get(item, {})
	var most: int = about.get("stack", Things.STACK)
	return most


static func count(slots: Array, item: String) -> int:
	return slots.reduce(func(sum, slot): return sum + (slot.count if slot != null and slot.item == item else 0), 0)


static func is_empty(slots: Array) -> bool:
	return slots.all(func(slot): return slot == null)


# Puts in what fits, onto started stacks first, and gives back how many didn't.
static func put(slots: Array, item: String, many: int) -> int:
	for wants_started in [true, false]:
		for i in slots.size():
			if many <= 0:
				return 0
			if (slots[i] != null) != wants_started or (wants_started and slots[i].item != item):
				continue
			var already: int = slots[i].count if wants_started else 0
			var moved := mini(stack_of(item) - already, many)
			if moved > 0:
				slots[i] = {"item": item, "count": already + moved}
				many -= moved
	return many


# True if all of goods, {item: count}, fits at once.
# How many more of something would go in.
static func room_for(slots: Array, item: String) -> int:
	return slots.reduce(func(sum, slot): return sum + (stack_of(item) if slot == null else stack_of(item) - slot.count if slot.item == item else 0), 0)


static func fits(slots: Array, goods: Dictionary) -> bool:
	var trial := slots.duplicate(true)
	for item in goods:
		if put(trial, item, goods[item]) > 0:
			return false
	return true


# Takes up to this many, from the last slots first, and says how many it got.
static func take(slots: Array, item: String, many: int) -> int:
	var taken := 0
	for i in range(slots.size() - 1, -1, -1):
		if slots[i] != null and slots[i].item == item and taken < many:
			taken += take_from(slots, i, many - taken)
	return taken


static func take_from(slots: Array, slot: int, many: int) -> int:
	var taken := mini(slots[slot].count, many)
	slots[slot] = null if taken == slots[slot].count else {"item": slots[slot].item, "count": slots[slot].count - taken}
	return taken


# Moves up to this many from one row's slot to anywhere they fit in another, and says how many went.
static func pour(from: Array, slot: int, to: Array, many: int) -> int:
	var item: String = from[slot].item
	var wanted := mini(from[slot].count, many)
	var moved := wanted - put(to, item, wanted)
	if moved > 0:
		take_from(from, slot, moved)
	return moved


# The same, then from other stacks of the same thing until there are enough.
static func pour_like(from: Array, slot: int, to: Array, many: int) -> int:
	var item: String = from[slot].item
	var out := pour(from, slot, to, many)
	for i in from.size():
		if out < many and from[i] != null and from[i].item == item:
			out += pour(from, i, to, many - out)
	return out


# Swaps two slots of a row, or tops up the second if they hold the same thing.
static func shift(slots: Array, from: int, to: int) -> void:
	if from == to or slots[from] == null:
		return
	if slots[to] != null and slots[to].item == slots[from].item:
		var moved := mini(stack_of(slots[to].item) - slots[to].count, slots[from].count)
		if moved > 0:
			slots[to] = {"item": slots[to].item, "count": slots[to].count + moved}
			take_from(slots, from, moved)
		return
	var other: Variant = slots[to]
	slots[to] = slots[from]
	slots[from] = other
