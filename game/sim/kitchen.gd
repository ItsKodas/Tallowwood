class_name Kitchen
extends RefCounted

# Making food, carrying plates and serving it, on the host. Customers are in Traffic.
#
# state.prepping is {name: {id, dish, left, of}}: who's at a prep table, making what, with how many seconds to go out of how
# many. That's staff, who wait out a bar. Players make a lot by hand on their own PC instead: {id, dish, by_hand, took, lot},
# with how long it's taken so far and which lot in a row it is, and done and again once they've said it's packed. A person's
# plates are what's in their hands, old_plates which of those are from yesterday, and home_plates which were made with food
# made here (Ages.HOME), which drivers tip for. warm has one {dish, cold_at, dries} for
# each hot dish in plates: see Hot.out_of_hotbox. Missing is []. A counter's ticket is {id, dish}: who's at the front and what
# they want, with order at a till that takes orders only, or for a goods buyer {id, item, many}.
#
# A dish counts its nights by the day it was made (Ages.day_of): a fridge keeps it one night, and anywhere else it goes
# rotten the night it's made. The oldest plates are taken first.

const SOMEONE_THERE := "Someone's using it."
const COLD_PLATE := "It's gone cold, so it can't be served."
const DRIED := "It's dried out. Throw it in a bin."
# Where plates are taken from, and put back.
const PLATES_FROM := ["fridge", "hotbox"]
# How far a table reaches into its zone's storage, middle to middle: about corner to corner of a compact zone of 600
# tiles, so a tile painted far away doesn't bring a crate across the land in reach.
const COOKS_WITHIN := 34.0

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func step(seconds: float) -> void:
	var home := _home()
	for name in home.state.get("prepping", {}).keys():
		var job: Dictionary = home.state.prepping[name]
		var table: Dictionary = home.state.builds.get(job.id, {})
		var at: Variant = _where(name)
		if table.is_empty() or at == null or Plot.far_from(at, Plot.area(table)) > Dishes.STAYS_WITHIN:
			_stop(name, Dishes.MOVED_AWAY)
			continue
		if job.get("by_hand", false):
			job.took += seconds
			if job.get("done", false) and job.took >= Dishes.HAND_SECONDS:
				_finish_by_hand(name, job)
			elif job.took > Dishes.HAND_LONGEST:
				_stop(name, "")
			continue
		job.left -= seconds
		if job.left <= 0.0:
			_finish(name, job)


# Where someone is, staff too, or null when they're not here.
func _where(name: String) -> Variant:
	var home := _home()
	if home.state.get("staff", {}).has(name):
		return home.staff.spot_of(name)
	return home.spot_of(name) if home.state.people.get(name, {}).get("here", false) else null


# Start making a lot of something at a prep table.
func prep(name: String, id: int, dish: String) -> String:
	var home := _home()
	var state := home.state
	if not Dishes.RECIPES.has(dish) or not state.builds.has(id) or state.builds[id].what != "prep_table" or state.builds[id].left > 0:
		return Homestead.NONSENSE
	var table: Dictionary = state.builds[id]
	var is_staff: bool = state.get("staff", {}).has(name)
	var off := "" if is_staff else home.why_not_reach(name, table)
	if off != "":
		return off
	# Asking again for what I'm already making changes nothing.
	var mine: Dictionary = state.get("prepping", {}).get(name, {})
	if not is_staff and mine.get("by_hand", false) and mine.id == id and mine.dish == dish:
		return ""
	var in_the_way := ""
	for other in state.get("prepping", {}).keys():
		if other != name and state.prepping[other].id == id:
			if is_staff or not state.get("staff", {}).has(other):
				return SOMEONE_THERE
			in_the_way = other
	var recipe: Dictionary = Dishes.RECIPES[dish]
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(table), cooks_from(state, table))
	if not recipe.takes.keys().all(func(item): return pockets.count(item) >= recipe.takes[item]):
		return Carpentry.still_needs(recipe.takes, pockets.count)
	if fridge_room(state, table, dish) < recipe.gives:
		return Dishes.NO_FRIDGE
	# Staff make way for us, once we can really start.
	if in_the_way != "":
		_stop(in_the_way, "")
	if is_staff:
		var seconds := Dishes.PREP_SECONDS * Dishes.STAFF_SLOWER
		home.change({"do": "prepping", "name": name, "job": {"id": id, "dish": dish, "left": seconds, "of": seconds}})
	else:
		home.change({"do": "prepping", "name": name, "job": {"id": id, "dish": dish, "by_hand": true, "took": 0.0, "lot": 1}})
	return ""


# A player's lot is packed. Never refused for being quick: it's held till the host's floor, then made. With again, the same
# dish starts over straight after, if there's enough, so staff at the table don't step back in between lots.
func prep_done(name: String, id: int, dish: String, again: bool) -> String:
	var home := _home()
	var job: Dictionary = home.state.get("prepping", {}).get(name, {})
	if not job.get("by_hand", false) or job.id != id or job.dish != dish or job.get("done", false):
		return Homestead.NONSENSE
	if job.took < Dishes.HAND_SECONDS:
		home.change({"do": "prepping", "name": name, "job": job.merged({"done": true, "again": again}, true)})
		return ""
	_finish_by_hand(name, job.merged({"again": again}, true))
	return ""


func _finish_by_hand(name: String, job: Dictionary) -> void:
	_finish(name, job)
	if job.get("again", false) and not _home().state.get("prepping", {}).has(name) and prep(name, job.id, job.dish) == "":
		var next: Dictionary = _home().state.prepping[name]
		_home().change({"do": "prepping", "name": name, "job": next.merged({"lot": job.lot + 1}, true)})


func stop(name: String) -> String:
	if _home().state.get("prepping", {}).has(name):
		_stop(name, "")
	return ""


func _stop(name: String, why: String) -> void:
	_home().change({"do": "prepping", "name": name, "job": {}, "why": why})


func _finish(name: String, job: Dictionary) -> void:
	var home := _home()
	var table: Dictionary = home.state.builds[job.id]
	var recipe: Dictionary = Dishes.RECIPES[job.dish]
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(table), cooks_from(home.state, table))
	var took := {}
	if not pockets.take(recipe.takes, took):
		_stop(name, Dishes.RAN_OUT)
		return
	if fridge_room(home.state, table, job.dish) < recipe.gives:
		_stop(name, Dishes.NO_FRIDGE)
		return
	pockets.keep()
	home.staff.worth.turned(recipe.takes, job.dish, recipe.gives)
	home.staff.worth.made(name, job.dish, recipe.gives)
	var left: int = recipe.gives
	var like := Ages.stamp(job.dish, "fridge")
	if is_home_batch(took):
		like[Ages.HOME] = true
	for id in Storing.wanting_first(home.state, fridges(home.state, table), job.dish):
		var slots: Array = home.state.builds[id].slots.duplicate(true)
		left = Bag.put(slots, job.dish, left, like)
		home.set_build(id, {"slots": slots})
		if left == 0:
			break
	home.change({"do": "prepping", "name": name, "job": {}, "why": ""})
	home.change({"do": "made_dish", "by": name, "id": job.id, "dish": job.dish, "many": recipe.gives, "at": Plot.middle_of(table)})


# Whether a lot made from what Pockets.take took ({item: records}) is made here: only if it took something that could be made
# here (our oven makes it, see Baking.is_home), and every one of those it took was.
static func is_home_batch(took: Dictionary) -> bool:
	var markable := took.keys().filter(Baking.is_home)
	if markable.is_empty():
		return false
	return markable.all(func(item):
		var records: Array = took[item]
		var many: int = records.reduce(func(sum, record): return sum + int(record.get("count", 0)), 0)
		return many > 0 and Ages.home_count(records) == many)


# The fridges a table puts what it makes in. In a zone with a counter or bell, the zone's, nearest first, then the back
# store's near the table that a counter or bell of the zone can fetch from. Otherwise those near the table, nearest first.
# near_table: Homestead.storage_for(state, the table's middle, true), when it's already been worked out.
static func fridges(state: Dictionary, table: Dictionary, near_table: Variant = null) -> Array:
	var middle := Plot.middle_of(table)
	var stored: Array = near_table if near_table is Array else Homestead.storage_for(state, middle, true)
	var near: Array = stored.filter(func(id): return state.builds[id].what == "fridge")
	var zone := Zones.kitchen_zone(state, table)
	if zone == 0:
		return near
	var spots: Array = Zones.shops_in(state, zone).filter(func(id): return Dishes.is_serving_spot(state, state.builds[id])).map(func(id): return Plot.middle_of(state.builds[id]))
	var own := _nearest_first(state, middle, Zones.storage_in(state, zone).filter(func(id): return state.builds[id].what == "fridge"))
	return own + _back_store(state, near).filter(func(id):
		var at := Plot.middle_of(state.builds[id])
		return spots.any(func(spot): return at.distance_to(spot) < Staff.LOOKS_WITHIN))


# The storage a table cooks from. In a zone with a counter or bell, the zone's within COOKS_WITHIN, nearest first, then
# the back store's near the table, and never another zone's. Otherwise what's near the table, as anyone's. among: see
# Homestead.storage_near. near_table: Homestead.storage_for(state, the table's middle, true, among), when it's already been worked out.
static func cooks_from(state: Dictionary, table: Dictionary, among: Variant = null, near_table: Variant = null) -> Array:
	var middle := Plot.middle_of(table)
	var near: Array = near_table if near_table is Array else Homestead.storage_for(state, middle, true, among)
	var zone := Zones.kitchen_zone(state, table)
	if zone == 0:
		return near
	var own := Zones.storage_in(state, zone).filter(func(id): return Plot.middle_of(state.builds[id]).distance_to(middle) <= COOKS_WITHIN)
	return _nearest_first(state, middle, own) + _back_store(state, near)


# The fridges a counter or bell's staff fetch from: see stores_for_counter.
static func fridges_for_counter(state: Dictionary, counter: Dictionary) -> Array:
	return stores_for_counter(state, counter, ["fridge"])


# Where a counter or bell's staff fetch a dish's plates from: storage of the kinds Dishes.plates_in names, by
# stores_for_counter's rule. A hotbox only with a stack of the dish still hot.
static func plates_for_counter(state: Dictionary, counter: Dictionary, dish: String) -> Array:
	return stores_for_counter(state, counter, Dishes.plates_in(dish)).filter(func(id):
		return state.builds[id].what != "hotbox" or Hot.hot_count(state.builds[id].slots, dish) > 0)


# Whether staff could take a plate of this out of this fridge or hotbox: from a hotbox, only a hot one.
static func holds_plate(build: Dictionary, dish: String) -> bool:
	if build.what == "hotbox":
		return Hot.hot_count(build.slots, dish) > 0
	return Bag.count(build.slots, dish) > 0


# The storage of these kinds (fridges, hotboxes) a counter or bell's staff fetch from: those in its zone, and the back
# store's within 14. Outside every zone, any within 14. Not one with no slots yet, which holds nothing.
static func stores_for_counter(state: Dictionary, counter: Dictionary, kinds: Array) -> Array:
	var middle := Plot.middle_of(counter)
	var all: Array = state.builds.keys().filter(func(id): return state.builds[id].what in kinds and state.builds[id].has("slots"))
	var near := all.filter(func(id): return Plot.middle_of(state.builds[id]).distance_to(middle) < Staff.LOOKS_WITHIN)
	var zone := Zones.zone_at(state, Zones.cell_of(state, counter))
	if zone == 0:
		return near
	var own := all.filter(func(id): return Zones.zone_of(state, id) == zone) if Zones.serves(state, zone) else []
	return own + _back_store(state, near)


# Storage in no zone, or a fridge or prep table in one with nowhere to serve from, which works as back store.
static func _back_store(state: Dictionary, ids: Array) -> Array:
	# {zone: whether it serves}, so each is only worked out once.
	var serves := {}
	return ids.filter(func(id):
		var build: Dictionary = state.builds[id]
		var zone := Zones.indexed_zone(state, id)
		if zone == -1:
			zone = Zones.zone_of(state, id)
		if zone == 0 or not Zones.is_kitchen(build):
			return zone == 0
		if not serves.has(zone):
			serves[zone] = Zones.serves(state, zone)
		return not serves[zone])


# Storage that has its slots, nearest the spot first, the lower id on a tie.
static func _nearest_first(state: Dictionary, spot: Vector2, ids: Array) -> Array:
	var out := ids.filter(func(id): return state.builds[id].has("slots"))
	out.sort_custom(func(a, b):
		var far_a := Plot.far_from(spot, Plot.area(state.builds[a]))
		var far_b := Plot.far_from(spot, Plot.area(state.builds[b]))
		return far_a < far_b if far_a != far_b else a < b)
	return out


static func fridge_room(state: Dictionary, table: Dictionary, dish: String) -> int:
	return fridges(state, table).reduce(func(sum, id): return sum + Bag.room_for(state.builds[id].slots, dish), 0)


# A plate from a fridge, or a hotbox, into my hands. One from a hotbox is hot for a minute on the cook clock, and no longer
# than its stack would have been.
func take_plate(name: String, id: int, dish: String) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or not state.builds[id].what in PLATES_FROM or not Dishes.is_dish(dish):
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, state.builds[id])
	if off != "":
		return off
	var plates: Array = state.people[name].get("plates", [])
	if plates.size() >= Dishes.PLATES:
		return Dishes.HANDS_FULL
	if not light_fits(name):
		return Dishes.NO_ROOM_FOR_LIGHT
	var out := plate_out(state.builds[id], dish)
	if out.is_empty():
		# Only dried-out food of it left.
		return DRIED if Dishes.is_hot(dish) and Bag.count(state.builds[id].slots, dish) > 0 else Homestead.GONE
	home.set_build(id, {"slots": out.slots})
	free_off_hand(name)
	var old: Array = state.people[name].get("old_plates", [])
	var home_made: Array = state.people[name].get("home_plates", [])
	var change := {"plates": plates + [dish], "old_plates": old + [dish] if out.is_old else old,
		"home_plates": home_made + [dish] if out.is_home else home_made}
	if out.has("hot"):
		change["warm"] = state.people[name].get("warm", []) + [Hot.out_of_hotbox(out.hot, state.get("cook_clock", 0.0)).merged({"dish": dish})]
	home.set_person(name, change)
	home.service.took_plate(name, id, dish)
	return ""


# Plates go in the Off hand, so a flashlight there goes in the bag. Whether there's room in the bag for it, if there's one.
func light_fits(name: String) -> bool:
	var home := _home()
	var in_off: Variant = home.state.people[name].get("off_hand")
	return in_off == null or Carry.put(home.carried(name), in_off.item, in_off.count) == 0


# The flashlight out of the Off hand and into the bag, turned off, so plates can go there. See light_fits first: with no room it
# stays where it is.
func free_off_hand(name: String) -> void:
	var home := _home()
	var in_off: Variant = home.state.people[name].get("off_hand")
	if in_off == null:
		return
	var carry: Dictionary = home.carried(name)
	if Carry.put(carry, in_off.item, in_off.count) > 0:
		return
	home.set_carried(name, carry)
	home.set_person(name, {"off_hand": null, "light_on": false})


# A plate of this out of a fridge or hotbox, the oldest first, and from a hotbox the hot stack that dries soonest: {slots} for it
# after, is_old when it was made before today, and hot, the hour its stack dries, for a hot dish. Empty when there's none.
static func plate_out(fridge: Dictionary, dish: String) -> Dictionary:
	var slots: Array = fridge.slots.duplicate(true)
	var took := []
	if Bag.take(slots, dish, 1, took) == 0:
		return {}
	var out := {"slots": slots, "is_old": Ages.day_of(took[0]) < Ages.today, "is_home": Ages.is_home(took[0])}
	if Dishes.is_hot(dish):
		out["hot"] = float(took[0].get("hot", 0.0))
	return out


# A plate back in a fridge, as old as it was: made yesterday, or today. {slots} for the fridge after, or empty when there's
# no room.
static func plate_in(fridge: Dictionary, dish: String, is_old: bool, is_home := false) -> Dictionary:
	var slots: Array = fridge.slots.duplicate(true)
	var like := {"day": Ages.today - 1 if is_old else Ages.today}
	if is_home:
		like[Ages.HOME] = true
	if Bag.put(slots, dish, 1, like) > 0:
		return {}
	return {"slots": slots}


# Whatever's in my hands back in the fridge, or a hotbox: a hot plate as hot as it was, never hotter, and one that's dried out
# stays in my hands.
func put_plates(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or not state.builds[id].what in PLATES_FROM:
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, state.builds[id])
	if off != "":
		return off
	var fridge: Dictionary = state.builds[id].duplicate()
	var old: Array = state.people[name].get("old_plates", []).duplicate()
	var home_made: Array = state.people[name].get("home_plates", []).duplicate()
	var warm: Array = state.people[name].get("warm", []).duplicate()
	var still := []
	var refused := false
	var went_in := false
	var was_full := false
	var dried := false
	for dish in state.people[name].get("plates", []):
		if not Storing.wants(fridge, dish):
			still.append(dish)
			refused = true
			continue
		var into := {}
		var which := -1
		if Dishes.is_hot(dish):
			which = _goes_back(warm, dish)
			if which == -1:
				still.append(dish)
				dried = true
				continue
			into = hot_in(fridge, dish, warm[which], dish in home_made)
		else:
			into = plate_in(fridge, dish, dish in old, dish in home_made)
		if into.is_empty():
			still.append(dish)
			was_full = true
			continue
		went_in = true
		old.erase(dish)
		home_made.erase(dish)
		if which >= 0:
			warm.remove_at(which)
		fridge.merge(into, true)
	home.set_build(id, {"slots": fridge.slots})
	var change := {"plates": still, "old_plates": old, "home_plates": home_made}
	if state.people[name].has("warm"):
		change["warm"] = warm
	home.set_person(name, change)
	if dried:
		return DRIED
	return Homestead.WONT_TAKE if refused and not went_in and not was_full else ""


# Which of my warm plates of this dish a hotbox takes back: the first that can go back, or -1.
static func _goes_back(warm: Array, dish: String) -> int:
	for i in warm.size():
		if warm[i].get("dish", "") == dish and Hot.can_go_back(warm[i]):
			return i
	return -1


# A hot plate into a hotbox, drying when it would have: {slots} for it after, or empty when there's no room.
static func hot_in(hotbox: Dictionary, dish: String, plate: Dictionary, is_home := false) -> Dictionary:
	var slots: Array = hotbox.slots.duplicate(true)
	var like := {"day": Ages.today, "hot": Hot.into_hotbox(plate)}
	if is_home:
		like[Ages.HOME] = true
	if Bag.put(slots, dish, 1, like) > 0:
		return {}
	return {"slots": slots}


# Handing over what the one at the front ordered.
func serve(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or not Dishes.is_serving_spot(state, state.builds[id]):
		return Homestead.NONSENSE
	var counter: Dictionary = state.builds[id]
	if not Dishes.can_serve_from(state, counter, home.spot_of(name)):
		return Dishes.NOT_BEHIND_BELL if counter.what == "bell" else Dishes.NOT_BEHIND
	if counter.get("ticket") == null:
		var by: String = counter.get("served_by", "")
		return Dishes.BEATEN % by if by != "" and by != name else Dishes.NOTHING_WAITING
	# Goods come off the shelf: no plate needed.
	if counter.ticket.has("item"):
		hand_over_goods(name, id)
		return ""
	# An order's only taken: it's paid for when it's brought.
	if counter.ticket.get("order", false):
		return home.service.at_till(name, id)
	var dish: String = counter.ticket.dish
	var plates: Array = state.people[name].get("plates", []).duplicate()
	if not dish in plates:
		return Dishes.NO_PLATE
	var change := {}
	if Dishes.is_hot(dish):
		# Only a hot one, the one going cold first.
		var warm: Array = state.people[name].get("warm", []).duplicate()
		var which := soonest_cold(warm, dish)
		if which == -1:
			return COLD_PLATE
		warm.remove_at(which)
		change["warm"] = warm
	plates.erase(dish)
	# Yesterday's goes first.
	var old: Array = state.people[name].get("old_plates", []).duplicate()
	old.erase(dish)
	var home_made: Array = state.people[name].get("home_plates", []).duplicate()
	var is_home := home_made.has(dish)
	home_made.erase(dish)
	change.merge({"plates": plates, "old_plates": old, "home_plates": home_made})
	home.set_person(name, change)
	hand_over(name, id, dish, is_home)
	return ""


# Paid for and on its way to a seat. Staff come here straight from the fridge. A plate made here gets a tip on top.
func hand_over(name: String, id: int, dish: String, is_home := false) -> void:
	var home := _home()
	var state := home.state
	var counter: Dictionary = state.builds[id]
	var paid := Dishes.price(dish) + (Ages.HOME_TIP if is_home else 0)
	var line: Dictionary = home.today.sold.get_or_add(dish, {"many": 0, "paid": 0})
	line.many += 1
	line.paid += paid
	var who: int = counter.ticket.id
	home.set_build(id, {"ticket": null, "served_by": name})
	home.change({"do": "money", "money": state.money + paid})
	# Someone who's paid for something already is one customer, not two.
	var again := {"extra": true} if home.traffic.has_bought(who) else {}
	home.change({"do": "sale", "item": dish, "many": 1, "paid": paid, "at": Plot.middle_of(counter), "by": name}.merged(again))
	home.traffic.count_fed(who)
	home.traffic.served(who)


# Goods handed over at a counter or bell to the goods buyer at the front, paid in full into the wallet: what they picked
# up, and maybe one more of something else (Traffic.basket_for), and maybe what the menu board shows (Traffic.adds_meal), which
# can keep them at the front. With none of what they picked up left, they say so and go, not giving up, and it's Traffic.OUT.
# Otherwise "". Staff come here from behind the counter.
func hand_over_goods(name: String, id: int) -> String:
	var home := _home()
	var ticket: Dictionary = home.state.builds[id].ticket
	var basket := home.traffic.basket_for(ticket.id)
	var got := home.sell_goods(ticket.item, ticket.many, id, name, home.traffic.has_bought(ticket.id))
	if got == 0:
		home.set_build(id, {"ticket": null, "served_by": ""})
		home.traffic.sold_out(ticket.id)
		return Traffic.OUT
	for item in basket:
		if item != ticket.item:
			home.sell_goods(item, basket[item], id, name, true)
	if home.traffic.adds_meal(ticket.id, id, name, basket):
		return ""
	home.set_build(id, {"ticket": null, "served_by": name})
	home.traffic.served(ticket.id)
	return ""


# At the end of the day, before it changes: what's made goes rotten where it is. Every dish out of a fridge, and in one,
# what was made before today. What's left in a fridge is stamped today, so it's never fresh for ever. Plates in anyone's
# hands go rotten in their bag, or in a pile at their feet when there's no room. Gives how many went rotten.
func spoil() -> int:
	var home := _home()
	var rotted := 0
	for id in home.state.builds:
		var build: Dictionary = home.state.builds[id]
		if build.has("slots") and build.slots.any(func(slot): return slot != null and Ages.by_nights(slot.item)):
			var is_fridge: bool = build.what == "fridge"
			var slots: Array = build.slots.duplicate()
			var changed := false
			for i in slots.size():
				var slot: Variant = slots[i]
				if slot == null or not Ages.by_nights(slot.item):
					continue
				var gone: int = slot.count
				if is_fridge:
					var lots := Bag.lots_of(slot)
					gone = lots.reduce(func(sum, lot): return sum + (lot.count if Ages.day_of(lot) < Ages.today else 0), 0)
					# Every lot in the stack, not only the first to go off.
					if lots.any(func(lot): return not lot.has("day")):
						slots[i] = Bag.with_lots(slot, lots.map(func(lot): return lot.merged({"day": Ages.today})))
						changed = true
				if gone > 0:
					rotted += Ageing.rot(slots, i, gone)
					changed = true
			if changed:
				home.set_build(id, {"slots": slots})
		if build.get("ticket") != null:
			home.set_build(id, {"ticket": null})
	# Food kept by the night in anyone's bar or pack, out of a fridge, goes the first night.
	for name in home.state.people:
		var carry := home.carried(name)
		var turned := false
		for list in ["bar", "pack"]:
			var row: Array = carry.get(list, [])
			for i in row.size():
				if row[i] != null and Ages.by_nights(row[i].item):
					rotted += Ageing.rot(row, i, row[i].count)
					turned = true
		if turned:
			home.set_carried(name, carry)
	for name in home.state.people:
		var plates: Array = home.state.people[name].get("plates", [])
		if plates.is_empty():
			continue
		rotted += plates.size()
		var carry := home.carried(name)
		var left := Carry.put(carry, Ages.ROTTEN, plates.size())
		home.set_carried(name, carry)
		home.set_person(name, {"plates": [], "old_plates": [], "home_plates": [], "warm": []})
		var spot: Variant = home.spot_of(name) if home.state.people[name].here and home.has_spot(name) else null
		if left > 0 and spot != null:
			for spilled in home.spill(name, {Ages.ROTTEN: left}):
				left -= spilled.many
		# What's still left is counted and lost. That's only somebody away, who has no spot to put it down at, with plates in
		# their hands, a full bag, and no storage on the land with room for rotten food; someone here always finds ground
		# somewhere on the plot.
		if left > 0:
			home.put_down_rotten(left, spot)
	if not home.state.get("prepping", {}).is_empty():
		for name in home.state.prepping.keys():
			_stop(name, "")
	return rotted


# Which of someone's warm plates of this dish is served: the still-hot one that goes cold soonest, or -1 for none. Going cold is
# by the cook clock or when its stack would have dried, whichever comes first, in real seconds from now.
static func soonest_cold(warm: Array, dish: String) -> int:
	var out := -1
	var soonest := INF
	for i in warm.size():
		var plate: Dictionary = warm[i]
		if plate.get("dish", "") != dish or not Hot.plate_is_hot(plate):
			continue
		var left := cold_in(plate)
		if left < soonest:
			soonest = left
			out = i
	return out


# Real seconds till a plate in hand goes cold, at the usual pace of the game clock: less than 0 once it has.
static func cold_in(plate: Dictionary) -> float:
	var left := float(plate.get("cold_at", 0.0)) - Ages.cook_now
	if plate.has("dries"):
		left = minf(left, (float(plate.dries) - Ages.now) * Day.SECONDS_AN_HOUR)
	return left
