class_name Kitchen
extends RefCounted

# Making food, carrying plates and serving it, on the host. Customers are in Traffic.
#
# state.prepping is {name: {id, dish, left, of}}: who's at a prep table, making what, with how many seconds to go out of how
# many. That's staff, who wait out a bar. Players make a lot by hand on their own PC instead: {id, dish, by_hand, took, lot},
# with how long it's taken so far and which lot in a row it is, and done and again once they've said it's packed. A person's plates are what's in their hands, and old_plates which of those are from yesterday. A counter's ticket
# is {id, dish}: who's at the front and what they want, or for a goods buyer {id, item, many}.
#
# A fridge keeps what's made one night. Its yesterdays is {dish: how many}: how many of its plates were made yesterday,
# and go off tonight. They're taken first. A fridge without one, as in saves from before, has nothing from yesterday.

const SOMEONE_THERE := "Someone's using it."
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
	if not Dishes.is_dish(dish) or not state.builds.has(id) or state.builds[id].what != "prep_table" or state.builds[id].left > 0:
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
	if not pockets.take(recipe.takes):
		_stop(name, Dishes.RAN_OUT)
		return
	if fridge_room(home.state, table, job.dish) < recipe.gives:
		_stop(name, Dishes.NO_FRIDGE)
		return
	pockets.keep()
	var left: int = recipe.gives
	for id in Storing.wanting_first(home.state, fridges(home.state, table), job.dish):
		var slots: Array = home.state.builds[id].slots.duplicate(true)
		left = Bag.put(slots, job.dish, left)
		home.set_build(id, {"slots": slots})
		if left == 0:
			break
	home.change({"do": "prepping", "name": name, "job": {}, "why": ""})
	home.change({"do": "made_dish", "by": name, "id": job.id, "dish": job.dish, "many": recipe.gives, "at": Plot.middle_of(table)})


# The fridges a table puts what it makes in. In a zone with a counter or bell, the zone's, nearest first, then the back
# store's near the table that a counter or bell of the zone can fetch from. Otherwise those near the table, nearest first.
static func fridges(state: Dictionary, table: Dictionary) -> Array:
	var middle := Plot.middle_of(table)
	var near: Array = Homestead.storage_for(state, middle, true).filter(func(id): return state.builds[id].what == "fridge")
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
# Homestead.storage_near.
static func cooks_from(state: Dictionary, table: Dictionary, among: Variant = null) -> Array:
	var middle := Plot.middle_of(table)
	var near := Homestead.storage_for(state, middle, true, among)
	var zone := Zones.kitchen_zone(state, table)
	if zone == 0:
		return near
	var own := Zones.storage_in(state, zone).filter(func(id): return Plot.middle_of(state.builds[id]).distance_to(middle) <= COOKS_WITHIN)
	return _nearest_first(state, middle, own) + _back_store(state, near)


# The fridges a counter or bell's staff fetch from: those in its zone, and the back store's within 14. Outside every zone,
# any within 14. Not one with no slots yet, which holds nothing.
static func fridges_for_counter(state: Dictionary, counter: Dictionary) -> Array:
	var middle := Plot.middle_of(counter)
	var all: Array = state.builds.keys().filter(func(id): return state.builds[id].what == "fridge" and state.builds[id].has("slots"))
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


# A plate from the fridge into my hands.
func take_plate(name: String, id: int, dish: String) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or state.builds[id].what != "fridge" or not Dishes.is_dish(dish):
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, state.builds[id])
	if off != "":
		return off
	var plates: Array = state.people[name].get("plates", [])
	if plates.size() >= Dishes.PLATES:
		return Dishes.HANDS_FULL
	# Plates go in the Off hand, so a flashlight there goes in the bag.
	var in_off: Variant = state.people[name].get("off_hand")
	var carry: Dictionary = home.carried(name)
	if in_off != null and Carry.put(carry, in_off.item, in_off.count) > 0:
		return Dishes.NO_ROOM_FOR_LIGHT
	var out := plate_out(state.builds[id], dish)
	if out.is_empty():
		return Homestead.GONE
	home.set_build(id, {"slots": out.slots, "yesterdays": out.yesterdays})
	if in_off != null:
		home.set_carried(name, carry)
		home.set_person(name, {"off_hand": null, "light_on": false})
	var old: Array = state.people[name].get("old_plates", [])
	home.set_person(name, {"plates": plates + [dish], "old_plates": old + [dish] if out.is_old else old})
	return ""


# A plate of this out of a fridge, yesterday's first: {slots, yesterdays} for the fridge after, and is_old. Empty when
# there's none.
static func plate_out(fridge: Dictionary, dish: String) -> Dictionary:
	var slots: Array = fridge.slots.duplicate(true)
	if Bag.take(slots, dish, 1) == 0:
		return {}
	var yesterdays: Dictionary = fridge.get("yesterdays", {}).duplicate()
	var is_old: bool = yesterdays.get(dish, 0) > 0
	_add_yesterdays(yesterdays, dish, -1)
	return {"slots": slots, "yesterdays": yesterdays, "is_old": is_old}


# A plate back in a fridge, as old as it was: {slots, yesterdays} for the fridge after. Empty when there's no room.
static func plate_in(fridge: Dictionary, dish: String, is_old: bool) -> Dictionary:
	var slots: Array = fridge.slots.duplicate(true)
	if Bag.put(slots, dish, 1) > 0:
		return {}
	var yesterdays: Dictionary = fridge.get("yesterdays", {}).duplicate()
	if is_old:
		_add_yesterdays(yesterdays, dish, 1)
	return {"slots": slots, "yesterdays": yesterdays}


static func _add_yesterdays(yesterdays: Dictionary, dish: String, many: int) -> void:
	var now: int = yesterdays.get(dish, 0) + many
	if now > 0:
		yesterdays[dish] = now
	else:
		yesterdays.erase(dish)


# Whatever's in my hands back in the fridge.
func put_plates(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or state.builds[id].what != "fridge":
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, state.builds[id])
	if off != "":
		return off
	var fridge: Dictionary = state.builds[id].duplicate()
	var old: Array = state.people[name].get("old_plates", []).duplicate()
	var still := []
	var refused := false
	var went_in := false
	var was_full := false
	for dish in state.people[name].get("plates", []):
		if not Storing.wants(fridge, dish):
			still.append(dish)
			refused = true
			continue
		var into := plate_in(fridge, dish, dish in old)
		if into.is_empty():
			still.append(dish)
			was_full = true
			continue
		went_in = true
		old.erase(dish)
		fridge.merge(into, true)
	home.set_build(id, {"slots": fridge.slots, "yesterdays": fridge.get("yesterdays", {})})
	home.set_person(name, {"plates": still, "old_plates": old})
	return Homestead.WONT_TAKE if refused and not went_in and not was_full else ""


# Handing over what the one at the front ordered.
func serve(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or not Dishes.is_serving_spot(state, state.builds[id]):
		return Homestead.NONSENSE
	var counter: Dictionary = state.builds[id]
	if not Dishes.is_behind(state, counter, home.spot_of(name)):
		return Dishes.NOT_BEHIND_BELL if counter.what == "bell" else Dishes.NOT_BEHIND
	if counter.get("ticket") == null:
		var by: String = counter.get("served_by", "")
		return Dishes.BEATEN % by if by != "" and by != name else Dishes.NOTHING_WAITING
	# Goods come off the shelf: no plate needed.
	if counter.ticket.has("item"):
		hand_over_goods(name, id)
		return ""
	var dish: String = counter.ticket.dish
	var plates: Array = state.people[name].get("plates", []).duplicate()
	if not dish in plates:
		return Dishes.NO_PLATE
	plates.erase(dish)
	# Yesterday's goes first.
	var old: Array = state.people[name].get("old_plates", []).duplicate()
	old.erase(dish)
	home.set_person(name, {"plates": plates, "old_plates": old})
	hand_over(name, id, dish)
	return ""


# Paid for and on its way to a seat. Staff come here straight from the fridge.
func hand_over(name: String, id: int, dish: String) -> void:
	var home := _home()
	var state := home.state
	var counter: Dictionary = state.builds[id]
	var paid := Dishes.price(dish)
	var line: Dictionary = home.today.sold.get_or_add(dish, {"many": 0, "paid": 0})
	line.many += 1
	line.paid += paid
	var who: int = counter.ticket.id
	home.set_build(id, {"ticket": null, "served_by": name})
	home.change({"do": "money", "money": state.money + paid})
	home.change({"do": "sale", "item": dish, "many": 1, "paid": paid, "at": Plot.middle_of(counter), "by": name})
	home.traffic.served(who)


# Goods handed over at a counter or bell to the goods buyer at the front, paid in full into the wallet: what they picked
# up, and maybe one more of something else (Traffic.basket_for). With none of what they picked up left, they say so and go,
# not giving up, and it's Traffic.OUT. Otherwise "". Staff come here from behind the counter.
func hand_over_goods(name: String, id: int) -> String:
	var home := _home()
	var ticket: Dictionary = home.state.builds[id].ticket
	var basket := home.traffic.basket_for(ticket.id)
	var got := home.sell_goods(ticket.item, ticket.many, id, name)
	if got == 0:
		home.set_build(id, {"ticket": null, "served_by": ""})
		home.traffic.sold_out(ticket.id)
		return Traffic.OUT
	for item in basket:
		if item != ticket.item:
			home.sell_goods(item, basket[item], id, name)
	home.set_build(id, {"ticket": null, "served_by": name})
	home.traffic.served(ticket.id)
	return ""


# A menu board's dishes, and whether it's open.
func set_menu(name: String, id: int, menu: Array, is_open: bool) -> String:
	var home := _home()
	if not home.state.builds.has(id) or home.state.builds[id].what != "menu_board":
		return Homestead.NONSENSE
	if not menu.all(func(dish): return dish is String and Dishes.is_dish(dish)):
		return Homestead.NONSENSE
	home.set_build(id, {"menu": menu, "is_open": is_open})
	home.change({"do": "menu", "by": name, "id": id})
	return ""


# Overnight, what's made goes off: everything outside a fridge, and in one, what was made yesterday. What's left there is
# yesterday's in the morning. Gives how many went.
func spoil() -> int:
	var home := _home()
	var thrown := 0
	for id in home.state.builds:
		var build: Dictionary = home.state.builds[id]
		var is_fridge: bool = build.what == "fridge"
		var has_dishes: bool = build.has("slots") and build.slots.any(func(slot): return slot != null and Dishes.is_dish(slot.item))
		if has_dishes or not build.get("yesterdays", {}).is_empty():
			var slots: Array = build.slots.duplicate(true)
			var yesterdays := {}
			for dish in Dishes.ALL:
				var here := Bag.count(slots, dish)
				var going := mini(build.get("yesterdays", {}).get(dish, 0), here) if is_fridge else here
				thrown += Bag.take(slots, dish, going)
				if is_fridge and here > going:
					yesterdays[dish] = here - going
			home.set_build(id, {"slots": slots, "yesterdays": yesterdays} if is_fridge else {"slots": slots})
		if build.get("ticket") != null:
			home.set_build(id, {"ticket": null})
	for name in home.state.people:
		var plates: Array = home.state.people[name].get("plates", [])
		if not plates.is_empty():
			thrown += plates.size()
			home.set_person(name, {"plates": [], "old_plates": []})
	if not home.state.get("prepping", {}).is_empty():
		for name in home.state.prepping.keys():
			_stop(name, "")
	return thrown
