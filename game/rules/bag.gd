class_name Bag
extends RefCounted

# Rows of slots, for hotbars and storage alike. A slot is null or {item, count}, and food has its age too: see stamp_of. Nothing
# here ever loses or makes goods.

# What says how old food is, whose (see Whose), how good, and whose bread and crops are in it (see Trades).
const STAMP := ["day", "off", "at", "hot", Ages.HOME, "by", "grade", "baked", "grew"]
# Lots in a stack with less of their time than this between them, as a share of it, are as old as each other.
const NEAR := 0.02
const MOST_LOTS := 8
# With too many lots, two of one maker's this near go together before anyone's name is lost. Any further and their fresh food would
# go off well early, as it goes by the older.
const JOINS := 0.05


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


# The slot's STAMP, and nothing else, but for its lots: food of different ages stacks together, and each
# lot in a stack keeps its own age. A slot's own stamp is the lot that goes off first, and more is the rest of them,
# [{count, ...stamp}], soonest first. A stamp of more than one lot has lots, all of them like that, in the order they go.
static func stamp_of(slot: Dictionary) -> Dictionary:
	var out := _own_stamp(slot)
	if slot.has("more"):
		out["lots"] = lots_of(slot)
	return out


static func _own_stamp(slot: Dictionary) -> Dictionary:
	var out := {}
	for key in STAMP:
		if slot.has(key):
			out[key] = slot[key]
	return out


# A slot's lots, [{count, ...stamp}], soonest to go off first.
static func lots_of(slot: Dictionary) -> Array:
	var more: Array = slot.get("more", [])
	var first := _own_stamp(slot)
	first["count"] = slot.count - _sum(more)
	return [first] + more


static func _sum(lots: Array) -> int:
	return lots.reduce(func(sum, lot): return sum + lot.count, 0)


# The first of these lots, up to this many. Past the end of them, the last one's age goes for the rest.
static func first_lots(like: Dictionary, many: int) -> Array:
	if not like.has("lots"):
		return [_own_stamp(like).merged({"count": many})]
	var out := []
	var left := many
	for lot: Dictionary in like.lots:
		if left <= 0:
			break
		out.append(lot.merged({"count": mini(lot.count, left)}, true))
		left -= lot.count
	if left > 0 and not out.is_empty():
		out[-1].count += left
	return out


# The stamp of all these lots, in this order.
static func like_of(lots: Array) -> Dictionary:
	if lots.is_empty():
		return {}
	var out := _own_stamp(lots[0])
	if lots.size() > 1:
		out["lots"] = lots
	return out


# What's left of a stamp once the first many it's for have gone.
static func past(like: Dictionary, many: int) -> Dictionary:
	if not like.has("lots"):
		return like
	var gone := many
	var left := []
	for lot: Dictionary in like.lots:
		if lot.count > gone:
			left.append(lot.merged({"count": lot.count - gone}, true))
		gone = maxi(0, gone - lot.count)
	return like_of(left if not left.is_empty() else like.lots.slice(-1))


# A slot like this one but holding these lots, or null with none. One maker's lots as good and about as old as each other are put
# together, going by the older, and nobody's with someone else's. There are never more than MOST_LOTS: past that the nearest two go
# together, two of one maker's if any are near enough (JOINS), which are only as good as the worse. Two makers' is nobody's, never the wrong one's.
# Of any as near as each other, a grower's name goes before a baker's, and a baker's before how good it is.
static func with_lots(slot: Dictionary, lots: Array) -> Variant:
	var count := _sum(lots)
	if count <= 0:
		return null
	var item: String = slot.item
	var sorted := lots.duplicate()
	sorted.sort_custom(func(a, b): return Ages.goes_before(item, a, b))
	var kept: Array[Dictionary] = []
	for lot: Dictionary in sorted:
		var same := -1
		for i in range(kept.size() - 1, -1, -1):
			if kept[i].get("by", "") == lot.get("by", "") and Trades.grade_of(kept[i]) == Trades.grade_of(lot) and Trades.has_same_parts(kept[i], lot):
				same = i
				break
		if same >= 0 and (Dishes.is_hot(item) or Ages.gap(item, kept[same], lot) <= NEAR):
			kept[same] = _together(kept[same], lot)
		else:
			kept.append(lot)
	while kept.size() > MOST_LOTS:
		var two := _nearest_two(item, kept, true)
		if two.is_empty():
			two = _nearest_two(item, kept, false)
		kept[two[0]] = _together(kept[two[0]], kept[two[1]])
		kept.remove_at(two[1])
	var out: Dictionary = slot.duplicate()
	for key in STAMP + ["more"]:
		out.erase(key)
	out.count = count
	out.merge(_own_stamp(kept[0]))
	if kept.size() > 1:
		out["more"] = kept.slice(1)
	return out


# Which two of these lots, soonest first, are nearest in age, and of those the ones that lose least (_loses): [the sooner, the later].
# With is_ones, only two of one maker's within JOINS, no name being a maker too, or [].
static func _nearest_two(item: String, lots: Array, is_ones: bool) -> Array:
	var out := []
	var least := JOINS if is_ones else INF
	var apart := INF
	for a in lots.size() - 1:
		for b in range(a + 1, lots.size()) if is_ones else [a + 1]:
			if is_ones and lots[a].get("by", "") != lots[b].get("by", ""):
				continue
			var gap := Ages.gap(item, lots[a], lots[b])
			var loses := _loses(lots[a], lots[b])
			if gap <= least and (out.is_empty() or gap < least or loses < apart):
				least = gap
				apart = loses
				out = [a, b]
	return out


# How much is lost with these as one: how good they are most of all, then whose bread's in them, then who grew what is.
static func _loses(a: Dictionary, b: Dictionary) -> float:
	return absf(Trades.grade_of(a) - Trades.grade_of(b)) * 4.0 + (2.0 if not Trades.is_same_part(a, b, "baked") else 0.0) + (1.0 if not Trades.is_same_part(a, b, "grew") else 0.0)


# Two lots as one, a being the sooner to go off. It goes by a's time and the place that's for: b's could be for somewhere else.
# Two makers' together is nobody's, and nobody can say how good.
static func _together(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := (_own_stamp(b) if b.has("off") and not a.has("off") else _own_stamp(a)).merged({"count": a.count + b.count})
	if a.has("day") or b.has("day"):
		out["day"] = mini(Ages.day_of(a), Ages.day_of(b))
	if a.get("by", "") != b.get("by", ""):
		out.erase("by")
		out.erase("grade")
	elif Trades.grade_of(a) != Trades.grade_of(b):
		out["grade"] = mini(Trades.grade_of(a), Trades.grade_of(b))
		if out.grade == 0:
			out.erase("grade")
	Trades.join_parts(out, a, b)
	return out


# Whether this slot holds the item and more of it, as old as like (a stamp; {} is fresh today), would go in with it. Food
# made here never goes in with bought food. Hot food also went in on the same day and within the same game hour, and is hot
# or dried out alike, so nothing put back goes cold at once on a dried stack.
static func same_stack(slot: Variant, item: String, like: Dictionary) -> bool:
	if slot == null or slot.item != item:
		return false
	if not Ages.is_food(item):
		return true
	if Ages.is_home(slot) != Ages.is_home(like):
		return false
	if not Dishes.is_hot(item):
		return true
	return Ages.day_of(slot) == Ages.day_of(like) and floori(slot.get("hot", 0.0)) == floori(like.get("hot", 0.0)) and Hot.slot_is_hot(slot) == Hot.slot_is_hot(like)


# The slot with the first many of like in it as well.
static func with_more(slot: Dictionary, many: int, like: Dictionary) -> Dictionary:
	if not Ages.is_food(slot.item):
		return slot.merged({"count": slot.count + many}, true)
	return with_lots(slot, lots_of(slot) + first_lots(like, many))


# The oldest stamp of all these slots or records, or {} for none. It has no lots.
static func oldest(took: Array) -> Dictionary:
	var out := {}
	var any := false
	var stamped := false
	for record in took:
		var stamp := _own_stamp(record)
		stamped = stamped or not stamp.is_empty()
		if stamp.is_empty():
			stamp = {"day": Ages.today}
		out = stamp if not any else Ages.older(out, stamp)
		any = true
	return out if stamped else {}


# Puts in what fits, onto started stacks first, and gives back how many didn't. like is the stamp of what goes in: its lots go
# in in order, up to the first with no room.
static func put(slots: Array, item: String, many: int, like: Dictionary = {}) -> int:
	return put_in_rows([slots], [slots.size()], item, many, like)


# The same for a few rows, as one long one. ends is how many slots of each can be filled.
static func put_in_rows(rows: Array, ends: Array, item: String, many: int, like: Dictionary = {}) -> int:
	if many <= 0:
		return 0
	var left := many
	for lot: Dictionary in first_lots(like, many) if Ages.is_food(item) else [{"count": many}]:
		var over := _put_lot(rows, ends, item, lot.count, _own_stamp(lot))
		left -= lot.count - over
		if over > 0:
			break
	return left


static func _put_lot(rows: Array, ends: Array, item: String, many: int, like: Dictionary) -> int:
	for wants_started in [true, false]:
		for r in rows.size():
			var slots: Array = rows[r]
			for i: int in ends[r]:
				if many <= 0:
					return 0
				if wants_started and not same_stack(slots[i], item, like) or not wants_started and slots[i] != null:
					continue
				var moved := mini(stack_of(item) - (slots[i].count if wants_started else 0), many)
				if moved > 0:
					slots[i] = with_more(slots[i], moved, like) if wants_started else {"item": item, "count": moved}.merged(like)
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


# Takes up to this many and says how many it got. Food goes soonest to go off first, whichever stacks that's in, and the stacks
# go down from the last slots, as they do for anything else. Hot food comes only from stacks still hot, the one that dries
# soonest first. Adds a {count, ...stamp} record to took for each lot it took from.
static func take(slots: Array, item: String, many: int, took: Array = []) -> int:
	var taken := 0
	while taken < many:
		var first := soonest(slots, item)
		if first < 0:
			break
		var from := first
		var wanted := many - taken
		if Ages.is_food(item) and not Dishes.is_hot(item):
			var like := _own_stamp(slots[first])
			from = range(slots.size() - 1, -1, -1).filter(func(i): return same_stack(slots[i], item, like))[0]
			wanted = mini(wanted, lots_of(slots[first])[0].count)
		var got := draw(slots, from, wanted)
		took.append_array(got)
		taken += _sum(got)
	return taken


# The same, but only what would stack with the soonest to go off, or with like if it's given: bought or our own, never both.
static func take_alike(slots: Array, item: String, many: int, took: Array, like: Variant = null) -> int:
	var first := soonest(slots, item)
	if first < 0:
		return 0
	if like == null:
		like = _own_stamp(slots[first])
	var taken := 0
	while taken < many:
		var from: Array = range(slots.size() - 1, -1, -1).filter(func(i): return same_stack(slots[i], item, like))
		if from.is_empty():
			break
		var got := draw(slots, from[0], many - taken)
		took.append_array(got)
		taken += _sum(got)
	return taken


# Whose food could go next: each maker of what's as fresh as the soonest to go, "" being nobody known, the soonest first.
static func makers(slots: Array, item: String) -> Array:
	return _makers_of(_going_next(slots, item))


static func _makers_of(lots: Array) -> Array:
	var out := []
	for lot: Dictionary in lots:
		var by: String = lot.get("by", "")
		if not by in out:
			out.append(by)
	return out


# As take, but only this maker's, and only of what makers counts.
static func take_by(slots: Array, item: String, by: String, many: int, took: Array) -> int:
	var taken := 0
	var next := _going_next(slots, item)
	# The last slots go down first, as in take.
	next.sort_custom(func(a, b): return a.slot > b.slot or a.slot == b.slot and a.lot > b.lot)
	for one: Dictionary in next:
		if taken >= many or one.get("by", "") != by:
			continue
		var lots := lots_of(slots[one.slot])
		var got := mini(many - taken, one.count)
		took.append(lots[one.lot].merged({"count": got}, true))
		lots[one.lot] = lots[one.lot].merged({"count": one.count - got}, true)
		slots[one.slot] = with_lots(slots[one.slot], lots.filter(func(lot): return lot.count > 0))
		taken += got
	return taken


# As take, but with more than one maker's as fresh as each other, first is given all of theirs (as makers has them) and says whose
# goes. With no first, or one maker, it's take. Only these slots are looked at, so it's fair in one crate or fridge, not between two.
static func take_fairly(slots: Array, item: String, many: int, took: Array, first := Callable()) -> int:
	var taken := 0
	while taken < many and Ages.is_food(item) and first.is_valid():
		var next := _going_next(slots, item)
		var all := _makers_of(next)
		if all.is_empty():
			break
		var got := take(slots, item, mini(many - taken, _sum(next)), took) if all.size() == 1 else take_by(slots, item, first.call(all), many - taken, took)
		if got == 0:
			break
		taken += got
	return taken + take(slots, item, many - taken, took)


# The lots as fresh as the soonest to go, soonest first, as {slot, lot, ...lot}: which slot, and which of its lots. Of hot food,
# only from stacks still hot. Food made here and bought food don't pay the same, so they never take turns, and nothing goes ahead of
# one of the other kind that take would have sold first. So with sandwiches on home-made and on bought bread from the same day,
# only the first lot can go.
static func _going_next(slots: Array, item: String) -> Array:
	var best := soonest(slots, item)
	if best < 0:
		return []
	var out := []
	# The soonest of the other kind.
	var other := {}
	for i in slots.size():
		if slots[i] == null or slots[i].item != item or Dishes.is_hot(item) and not Hot.slot_is_hot(slots[i]):
			continue
		var lots := lots_of(slots[i])
		for n in lots.size():
			if Ages.is_home(lots[n]) != Ages.is_home(slots[best]):
				if other.is_empty() or Ages.goes_before(item, lots[n], other):
					other = lots[n]
			elif Ages.as_fresh(item, slots[best], lots[n]):
				out.append(lots[n].merged({"slot": i, "lot": n}))
	if not other.is_empty():
		out = out.filter(func(one): return one.slot == best and one.lot == 0 or Ages.goes_before(item, one, other))
	out.sort_custom(func(a, b): return Ages.goes_before(item, a, b))
	return out


# The slot with the item that goes off soonest, the last of any alike, or -1. Of hot food, only a stack that's still hot.
static func soonest(slots: Array, item: String) -> int:
	var best := -1
	for i in range(slots.size() - 1, -1, -1):
		if slots[i] == null or slots[i].item != item or Dishes.is_hot(item) and not Hot.slot_is_hot(slots[i]):
			continue
		if best < 0 or Ages.is_food(item) and Ages.goes_before(item, slots[i], slots[best]):
			best = i
	return best


# Up to this many out of a slot, as lots. Food comes out soonest to go off first across every stack in the row it could go in
# with: this slot goes down by that many, and what's left is dealt back out with the soonest in the first stack.
static func draw(slots: Array, slot: int, many: int) -> Array:
	var item: String = slots[slot].item
	var wanted := mini(slots[slot].count, many)
	var like := _own_stamp(slots[slot])
	var among := [slot]
	if Ages.is_food(item) and not Dishes.is_hot(item):
		among = range(slots.size()).filter(func(i): return same_stack(slots[i], item, like))
	if among.size() == 1:
		var out := first_lots(stamp_of(slots[slot]), wanted)
		take_from(slots, slot, wanted)
		return out
	var lots := []
	for i: int in among:
		lots.append_array(lots_of(slots[i]))
	lots.sort_custom(func(a, b): return Ages.goes_before(item, a, b))
	var left := like_of(lots)
	var drawn := first_lots(left, wanted)
	left = past(left, wanted)
	for i: int in among:
		var stays: int = slots[i].count - (wanted if i == slot else 0)
		slots[i] = with_lots(slots[i], first_lots(left, stays)) if stays > 0 else null
		left = past(left, stays)
	return drawn


# Up to this many out of this one slot, soonest to go off first, and says how many came.
static func take_from(slots: Array, slot: int, many: int) -> int:
	var one: Dictionary = slots[slot]
	var taken := mini(one.count, many)
	if taken == one.count:
		slots[slot] = null
	elif one.has("more"):
		slots[slot] = with_lots(one, first_lots(past(stamp_of(one), taken), one.count - taken))
	else:
		slots[slot] = one.merged({"count": one.count - taken}, true)
	return taken


# Moves up to this many from one row's slot to anywhere they fit in another, and says how many went. See draw for which go.
static func pour(from: Array, slot: int, to: Array, many: int) -> int:
	return pour_by(from, slot, many, func(item, wanted, like): return put(to, item, wanted, like))


# The same, with put_in(item, many, like) doing the putting and giving back how many didn't fit.
static func pour_by(from: Array, slot: int, many: int, put_in: Callable) -> int:
	var item: String = from[slot].item
	var wanted := mini(from[slot].count, many)
	if wanted <= 0:
		return 0
	var over: int = put_in.call(item, wanted, like_of(draw(from.duplicate(), slot, wanted)))
	if over < wanted:
		draw(from, slot, wanted - over)
	return wanted - over


# The same as pour, then from other stacks of the same thing until there are enough.
static func pour_like(from: Array, slot: int, to: Array, many: int) -> int:
	var item: String = from[slot].item
	var out := pour(from, slot, to, many)
	for i in from.size():
		if out < many and from[i] != null and from[i].item == item:
			out += pour(from, i, to, many - out)
	return out


# Swaps two slots of a row, or tops up the second if they'd stack.
static func shift(slots: Array, from: int, to: int) -> void:
	if from == to or slots[from] == null:
		return
	var like := stamp_of(slots[from])
	if same_stack(slots[to], slots[from].item, like):
		var moved := mini(stack_of(slots[to].item) - slots[to].count, slots[from].count)
		if moved > 0:
			slots[to] = with_more(slots[to], moved, like)
			take_from(slots, from, moved)
		return
	var other: Variant = slots[to]
	slots[to] = slots[from]
	slots[from] = other


# Food from before different ages stacked, put together where it would be now.
static func gather(slots: Array) -> void:
	for i in range(1, slots.size()):
		for j in i:
			if slots[i] != null and Ages.is_food(slots[i].item) and same_stack(slots[j], slots[i].item, stamp_of(slots[i])):
				shift(slots, i, j)
