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


# The slot's day, off, at, hot and home, and nothing else.
static func stamp_of(slot: Dictionary) -> Dictionary:
	var out := {}
	for key in ["day", "off", "at", "hot", Ages.HOME]:
		if slot.has(key):
			out[key] = slot[key]
	return out


# True if this slot holds the item and, for food, of the same day as like (a stamp; {} is fresh today). Hot food also went in
# within the same game hour, and is hot or dried out alike, so nothing put back goes cold at once on a dried stack.
static func same_stack(slot: Variant, item: String, like: Dictionary) -> bool:
	if slot == null or slot.item != item:
		return false
	if not Ages.is_food(item):
		return true
	if Ages.day_of(slot) != Ages.day_of(like) or Ages.is_home(slot) != Ages.is_home(like):
		return false
	if not Dishes.is_hot(item):
		return true
	return floori(slot.get("hot", 0.0)) == floori(like.get("hot", 0.0)) and Hot.slot_is_hot(slot) == Hot.slot_is_hot(like)


# The slot with this many in it, keeping its other fields. A stack that takes goods keeps the older stamp: an empty like is
# fresh today, so it never makes the stack older.
static func with_count(slot: Dictionary, count: int, like: Dictionary) -> Dictionary:
	var out: Dictionary = slot.duplicate()
	out.count = count
	if Ages.is_food(slot.item) and not like.is_empty():
		var worse := Ages.older(stamp_of(slot), like)
		for key in worse:
			out[key] = worse[key]
	return out


# The worst stamp of all the records Bag.take gave, or {} for none.
static func oldest(took: Array) -> Dictionary:
	var out := {}
	var any := false
	var stamped := false
	for record in took:
		var stamp := stamp_of(record)
		stamped = stamped or not stamp.is_empty()
		if stamp.is_empty():
			stamp = {"day": Ages.today}
		out = stamp if not any else Ages.older(out, stamp)
		any = true
	return out if stamped else {}


# Puts in what fits, onto started stacks of the same day first, and gives back how many didn't. like is the stamp of what goes in.
static func put(slots: Array, item: String, many: int, like: Dictionary = {}) -> int:
	var food := Ages.is_food(item)
	for wants_started in [true, false]:
		for i in slots.size():
			if many <= 0:
				return 0
			if wants_started:
				if not same_stack(slots[i], item, like):
					continue
			elif slots[i] != null:
				continue
			var already: int = slots[i].count if wants_started else 0
			var moved := mini(stack_of(item) - already, many)
			if moved > 0:
				if wants_started:
					slots[i] = with_count(slots[i], already + moved, like)
				else:
					var fresh := {"item": item, "count": moved}
					if food:
						fresh.merge(stamp_of(like))
					slots[i] = fresh
				many -= moved
	return many


# How many more of something would go in.
static func room_for(slots: Array, item: String, like: Dictionary = {}) -> int:
	return slots.reduce(func(sum, slot): return sum + (stack_of(item) if slot == null else stack_of(item) - slot.count if same_stack(slot, item, like) else 0), 0)


static func fits(slots: Array, goods: Dictionary) -> bool:
	var trial := slots.duplicate(true)
	for item in goods:
		if put(trial, item, goods[item]) > 0:
			return false
	return true


# Takes up to this many and says how many it got. Food goes oldest first, then from the last slots; anything else from the last
# slots. Hot food comes only from stacks still hot, the one that dries soonest first. Adds a {count, ...stamp} record to took
# for each stack it took from.
static func take(slots: Array, item: String, many: int, took: Array = []) -> int:
	var order := []
	var is_hot := Dishes.is_hot(item)
	for i in range(slots.size() - 1, -1, -1):
		if slots[i] != null and slots[i].item == item and (not is_hot or Hot.slot_is_hot(slots[i])):
			order.append(i)
	if is_hot:
		order.sort_custom(func(a, b):
			var ha: float = slots[a].hot
			var hb: float = slots[b].hot
			if ha != hb:
				return ha < hb
			return a > b)
	elif Ages.is_food(item):
		order.sort_custom(func(a, b):
			var da := Ages.day_of(slots[a])
			var db := Ages.day_of(slots[b])
			if da != db:
				return da < db
			var oa: float = slots[a].get("off", INF)
			var ob: float = slots[b].get("off", INF)
			if oa != ob:
				return oa < ob
			return a > b)
	var taken := 0
	for i in order:
		if taken >= many:
			break
		var record := stamp_of(slots[i])
		var got := take_from(slots, i, many - taken)
		record["count"] = got
		took.append(record)
		taken += got
	return taken


static func take_from(slots: Array, slot: int, many: int) -> int:
	var taken := mini(slots[slot].count, many)
	slots[slot] = null if taken == slots[slot].count else with_count(slots[slot], slots[slot].count - taken, {})
	return taken


# Moves up to this many from one row's slot to anywhere they fit in another, and says how many went.
static func pour(from: Array, slot: int, to: Array, many: int) -> int:
	var item: String = from[slot].item
	var wanted := mini(from[slot].count, many)
	var moved := wanted - put(to, item, wanted, stamp_of(from[slot]))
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


# Swaps two slots of a row, or tops up the second if they hold the same thing from the same day.
static func shift(slots: Array, from: int, to: int) -> void:
	if from == to or slots[from] == null:
		return
	if same_stack(slots[to], slots[from].item, stamp_of(slots[from])):
		var moved := mini(stack_of(slots[to].item) - slots[to].count, slots[from].count)
		if moved > 0:
			slots[to] = with_count(slots[to], slots[to].count + moved, stamp_of(slots[from]))
			take_from(slots, from, moved)
		return
	var other: Variant = slots[to]
	slots[to] = slots[from]
	slots[from] = other
