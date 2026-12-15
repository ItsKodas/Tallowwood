class_name Kitchen
extends RefCounted

# Making food, carrying plates and serving it, on the host. Customers are in Traffic.
#
# state.prepping is {name: {id, dish, left, of}}: who's at a prep table, making what, with how many seconds to go out of how
# many. A person's plates are what's in their hands. A counter's ticket is {id, dish}: who's at the front and what they want.

const SOMEONE_THERE := "Someone's using it."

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
		if table.is_empty() or not home.state.people.get(name, {}).get("here", false) or Plot.far_from(home.spot_of(name), Plot.area(table)) > Dishes.STAYS_WITHIN:
			_stop(name, Dishes.MOVED_AWAY)
			continue
		job.left -= seconds
		if job.left <= 0.0:
			_finish(name, job)


# Start making a lot of something at a prep table.
func prep(name: String, id: int, dish: String) -> String:
	var home := _home()
	var state := home.state
	if not Dishes.is_dish(dish) or not state.builds.has(id) or state.builds[id].what != "prep_table" or state.builds[id].left > 0:
		return Homestead.NONSENSE
	var table: Dictionary = state.builds[id]
	var off := home.why_not_reach(name, table)
	if off != "":
		return off
	if state.get("prepping", {}).values().any(func(job): return job.id == id) and not state.get("prepping", {}).get(name, {}).get("id", 0) == id:
		return SOMEONE_THERE
	var recipe: Dictionary = Dishes.RECIPES[dish]
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(table))
	if not recipe.takes.keys().all(func(item): return pockets.count(item) >= recipe.takes[item]):
		return Carpentry.still_needs(recipe.takes, pockets.count)
	if fridge_room(state, table, dish) < recipe.gives:
		return Dishes.NO_FRIDGE
	var seconds := Dishes.PREP_SECONDS * (Dishes.STAFF_SLOWER if state.get("staff", {}).has(name) else 1.0)
	home.change({"do": "prepping", "name": name, "job": {"id": id, "dish": dish, "left": seconds, "of": seconds}})
	return ""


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
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(table))
	if not pockets.take(recipe.takes) or fridge_room(home.state, table, job.dish) < recipe.gives:
		_stop(name, Dishes.NO_FRIDGE)
		return
	for id in _fridges(home.state, table):
		var slots: Array = home.state.builds[id].slots.duplicate(true)
		var left := Bag.put(slots, job.dish, recipe.gives)
		pockets.keep()
		home.set_build(id, {"slots": slots})
		if left == 0:
			break
	home.change({"do": "prepping", "name": name, "job": {}, "why": ""})
	home.change({"do": "made_dish", "by": name, "id": job.id, "dish": job.dish, "many": recipe.gives})


# The fridges a table puts what it makes in, nearest first.
static func _fridges(state: Dictionary, table: Dictionary) -> Array:
	return Homestead.storage_for(state, Plot.middle_of(table), true).filter(func(id): return state.builds[id].what == "fridge")


static func fridge_room(state: Dictionary, table: Dictionary, dish: String) -> int:
	return _fridges(state, table).reduce(func(sum, id): return sum + Bag.room_for(state.builds[id].slots, dish), 0)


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
	var slots: Array = state.builds[id].slots.duplicate(true)
	if Bag.take(slots, dish, 1) == 0:
		return Homestead.GONE
	home.set_build(id, {"slots": slots})
	home.set_person(name, {"plates": plates + [dish]})
	return ""


# Whatever's in my hands back in the fridge.
func put_plates(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or state.builds[id].what != "fridge":
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, state.builds[id])
	if off != "":
		return off
	var slots: Array = state.builds[id].slots.duplicate(true)
	var kept := []
	for dish in state.people[name].get("plates", []):
		if Bag.put(slots, dish, 1) > 0:
			kept.append(dish)
	home.set_build(id, {"slots": slots})
	home.set_person(name, {"plates": kept})
	return ""


# Handing over what the one at the front ordered.
func serve(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.builds.has(id) or state.builds[id].what != "counter":
		return Homestead.NONSENSE
	var counter: Dictionary = state.builds[id]
	if not Dishes.is_behind(counter, home.spot_of(name)):
		return Dishes.NOT_BEHIND
	if counter.get("ticket") == null:
		var by: String = counter.get("served_by", "")
		return Dishes.BEATEN % by if by != "" and by != name else Dishes.NOTHING_WAITING
	var dish: String = counter.ticket.dish
	var plates: Array = state.people[name].get("plates", []).duplicate()
	if not dish in plates:
		return Dishes.NO_PLATE
	plates.erase(dish)
	home.set_person(name, {"plates": plates})
	var paid := Dishes.price(dish)
	var line: Dictionary = home.today.sold.get_or_add(dish, {"many": 0, "paid": 0})
	line.many += 1
	line.paid += paid
	var who: int = counter.ticket.id
	home.set_build(id, {"ticket": null, "served_by": name})
	home.change({"do": "money", "money": state.money + paid})
	home.change({"do": "sale", "item": dish, "many": 1, "paid": paid, "at": Plot.middle_of(counter), "by": name})
	home.traffic.served(who)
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


# Overnight everything made goes off. Gives how many.
func spoil() -> int:
	var home := _home()
	var thrown := 0
	for id in home.state.builds:
		var build: Dictionary = home.state.builds[id]
		if build.has("slots") and build.slots.any(func(slot): return slot != null and Dishes.is_dish(slot.item)):
			var slots: Array = build.slots.duplicate(true)
			for dish in Dishes.ALL:
				thrown += Bag.take(slots, dish, Things.STACK * slots.size())
			home.set_build(id, {"slots": slots})
		if build.get("ticket") != null:
			home.set_build(id, {"ticket": null})
	for name in home.state.people:
		var plates: Array = home.state.people[name].get("plates", [])
		if not plates.is_empty():
			thrown += plates.size()
			home.set_person(name, {"plates": []})
	if not home.state.get("prepping", {}).is_empty():
		for name in home.state.prepping.keys():
			_stop(name, "")
	return thrown
