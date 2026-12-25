extends "res://tests/stocking_land.gd"

# Staff and the fryer: prep staff cut chips for a fryer near their table when hot chips are on the menu, and counter staff
# fetch hot plates from the hotbox, hand them over only while they're hot, and put them back never hotter. Nobody on staff
# works a fryer.

const CHIPS := "hot_chips"
const CUT := "cut_chips"
# Somewhere out of everyone's way.
const AWAY := Vector2(5.5, 30.5)


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].get("slots", []), item)


func step() -> void:
	drive_quiet(0.05)


func until(is_there: Callable, seconds := 60.0) -> bool:
	for i in int(seconds / 0.05):
		if is_there.call():
			return true
		step()
	return is_there.call()


func _clocks(hour: float, cook: float) -> void:
	land.state.hour = hour
	land.state.cook_clock = cook
	Ages.set_clock(land.state)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0


func chips(count: int, hot: float) -> Dictionary:
	return {"item": CHIPS, "count": count, "day": Ages.today, "hot": hot}


# A hotbox beside the counter, holding these slots, the rest empty.
func hotbox_of(given: Array, cell := Vector2i(24, 10)) -> int:
	var id := put("hotbox", cell)
	var slots: Array = Bag.empty(Things.BUILDS.hotbox.slots)
	for i in given.size():
		slots[i] = given[i]
	land.set_build(id, {"slots": slots})
	return id


# The counter sells just these, listed by name the way a player does it.
func on_menu(dishes: Array) -> void:
	sell(counter, [])
	for dish in dishes:
		land.request(SAM, "till_sells", {"id": counter, "what": dish, "is_on": true})


func wanted() -> String:
	return Staff.wanted_dish(land, "Kim", land.state.builds[table])


# Hot chips on the menu, a fryer 6 tiles from the table, the fridge holding this many cut chips and the crate in the zone
# these potatoes.
func chip_shop(cut: int, potatoes: int, fryer := true) -> void:
	shop()
	# A hot dish is on the menu only with a hotbox in the zone.
	put("hotbox", Vector2i(24, 10))
	on_menu([CHIPS])
	if fryer:
		put("fryer", Vector2i(20, 15))
	fill(fridge, {CUT: cut} if cut > 0 else {})
	fill(crate_in, {"potatoes": potatoes} if potatoes > 0 else {})


func test_prep_staff_cut_chips_for_a_fryer(t):
	chip_shop(1, 4)
	var fryer: int = land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "fryer")[0]
	var far := Plot.middle_of(land.state.builds[fryer]).distance_to(Plot.middle_of(land.state.builds[table]))
	t.ok(far > 5.5 and far < 6.5, "6 tiles away: %.1f" % far)
	t.eq(wanted(), CUT, "")
	# A prep worker makes a lot of them into the fridge.
	worker("prep", table)
	land._spots[SAM] = AWAY
	drive_quiet(Dishes.PREP_SECONDS * Dishes.STAFF_SLOWER + 10.0)
	t.eq([count(fridge, CUT), count(crate_in, "potatoes")], [5, 0], "4 potatoes make 4 portions")
	t.eq(wanted(), "", "enough now")


func test_no_fryer_no_chips(t):
	chip_shop(1, 4, false)
	t.eq(wanted(), "", "no fryer")
	# Too far from the table.
	chip_shop(1, 4, false)
	put("fryer", Vector2i(20, 9 + int(Staff.LOOKS_WITHIN) + 2))
	t.eq(wanted(), "", "a fryer too far away")
	# Not built yet.
	chip_shop(1, 4, false)
	land.set_build(put("fryer", Vector2i(20, 15)), {"left": 1})
	t.eq(wanted(), "", "an unfinished fryer")
	# Hot chips not on the menu.
	chip_shop(1, 4)
	on_menu(["garden_salad"])
	t.eq(wanted(), "", "nobody's selling hot chips")
	# No room in the fridges, or not enough potatoes.
	chip_shop(0, 4)
	fill(fridge, {"tomatoes": 8 * Bag.stack_of("tomatoes")})
	t.eq(wanted(), "", "no fridge room")
	chip_shop(1, 3)
	t.eq(wanted(), "", "not enough potatoes")


func test_four_cut_chips_is_enough(t):
	chip_shop(4, 4)
	t.eq(wanted(), "", "4 is enough")
	chip_shop(3, 4)
	t.eq(wanted(), CUT, "3 isn't")


func test_cut_chips_rank_with_the_menu(t):
	chip_shop(1, 4)
	on_menu(["garden_salad", CHIPS])
	fill(crate_in, {"potatoes": 4, "lettuces": 1, "tomatoes": 1, "radishes": 1})
	fill(fridge, {"garden_salad": 2, CUT: 1})
	t.eq(wanted(), CUT, "fewer cut chips than salads")
	fill(fridge, {CUT: 1})
	t.eq(wanted(), "garden_salad", "fewer salads than cut chips")


func test_counter_staff_sell_hot_chips(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var dries := Ages.now + 8.0
	var box := hotbox_of([chips(3, dries)])
	var at: Dictionary = land.state.builds[counter]
	t.ok(box in Kitchen.plates_for_counter(land.state, at, CHIPS), "the counter's hotbox")
	t.ok(not fridge in Kitchen.plates_for_counter(land.state, at, CHIPS), "never a fridge for hot chips")
	t.ok(land.traffic._has_nearby(at, CHIPS), "")
	var walker := worker("counter", counter)
	var money: int = land.state.money
	land.set_build(counter, {"ticket": {"id": 1, "dish": CHIPS}})
	t.ok(until(func(): return walker.carries == CHIPS, 30.0), "fetched it")
	t.eq(walker.plate, {"dish": CHIPS, "day": Ages.today, "cold_at": 160.0, "dries": dries}, "hot for a minute, and no longer than its stack")
	t.eq(Hot.hot_count(land.state.builds[box].slots, CHIPS), 2, "out of the hotbox")
	t.ok(until(func(): return land.state.builds[counter].ticket == null, 30.0), "handed over")
	t.eq(land.state.money, money + 6, "$6")
	t.eq(land.today.sold.get(CHIPS, {}).get("many", 0), 1, "")
	t.eq([walker.carries, walker.has("plate")], ["", false], "empty hands")
	_reset()


func test_staff_never_serve_a_cold_plate(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var dries := Ages.now + 8.0
	var box := hotbox_of([])
	var walker := worker("counter", counter)
	# Gone cold in their hands, though its stack would still be hot.
	walker.merge({"carries": CHIPS, "plate": {"dish": CHIPS, "day": Ages.today, "cold_at": 90.0, "dries": dries}, "from": box, "dish": CHIPS, "counter": counter}, true)
	var money: int = land.state.money
	land.set_build(counter, {"ticket": {"id": 1, "dish": CHIPS}})
	step()
	t.eq(land.state.money, money, "not sold")
	t.eq([walker.carries, walker.has("plate")], ["", false], "")
	var slot: Dictionary = land.state.builds[box].slots.filter(func(one): return one != null)[0]
	t.eq([slot.item, slot.count, slot.hot], [CHIPS, 1, dries], "back in the hotbox, drying when its stack would have")
	t.eq(land.today.get("rotted", 0), 0, "")
	_reset()


func test_staff_skip_dried_food(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var box := hotbox_of([chips(2, Ages.now - 0.5)])
	var at: Dictionary = land.state.builds[counter]
	t.ok(not box in Kitchen.plates_for_counter(land.state, at, CHIPS), "a hotbox with nothing hot doesn't count")
	t.ok(not land.traffic._has_nearby(at, CHIPS), "nothing nearby")
	var walker := worker("counter", counter)
	land.set_build(counter, {"ticket": {"id": 1, "dish": CHIPS}})
	t.ok(not until(func(): return walker.carries != "" or walker.doing == "fetching", 10.0), "they don't fetch")
	t.eq(Bag.count(land.state.builds[box].slots, CHIPS), 2, "left where it is")
	_reset()


func test_staff_put_a_hot_plate_back(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var dries := Ages.now + 8.0
	var box := hotbox_of([chips(1, dries)])
	var walker := worker("counter", counter)
	land.set_build(counter, {"ticket": {"id": 1, "dish": CHIPS}})
	t.ok(until(func(): return walker.carries == CHIPS, 30.0), "fetched it")
	# Moved to the prep table before handing it over.
	t.eq(land.request(SAM, "staff_set", {"name": "Kim", "fields": {"job": "prep", "post": table}}), "", "")
	t.ok(until(func(): return walker.carries == "", 5.0), "put down")
	t.eq(walker.has("plate"), false, "")
	var slot: Dictionary = land.state.builds[box].slots.filter(func(one): return one != null)[0]
	t.eq([slot.item, slot.count, slot.hot], [CHIPS, 1, dries], "back in its hotbox at its dries")
	t.eq([land.today.get("rotted", 0), everywhere(Ages.ROTTEN)], [0, 0], "nothing rotten")
	# Once it's dried out, it's rotten food, counted once.
	_clocks(12.0 + 9.0, 100.0)
	land.ageing.run()
	t.eq([count(box, CHIPS), everywhere(Ages.ROTTEN), land.today.rotted], [0, 1, 1], "1 rotten food")
	land.ageing.run()
	t.eq([everywhere(Ages.ROTTEN), land.today.rotted], [1, 1], "once")
	_reset()


func test_a_dried_plate_in_hand_rots_once(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var box := hotbox_of([])
	var walker := worker("counter", counter)
	# Its stack would have dried by now: no hotbox takes it back.
	walker.merge({"carries": CHIPS, "plate": {"dish": CHIPS, "day": Ages.today, "cold_at": 90.0, "dries": Ages.now - 0.5}, "from": box, "dish": CHIPS, "counter": counter}, true)
	t.eq(land.request(SAM, "staff_set", {"name": "Kim", "fields": {"job": "prep", "post": table}}), "", "")
	step()
	t.eq([walker.carries, walker.has("plate")], ["", false], "")
	t.eq(count(box, CHIPS), 0, "not back in the hotbox")
	t.eq([everywhere(Ages.ROTTEN), land.today.rotted], [1, 1], "rotten food, counted once")
	drive_quiet(2.0)
	t.eq([everywhere(Ages.ROTTEN), land.today.rotted], [1, 1], "once")
	_reset()


func test_a_hot_plate_goes_to_the_counters_other_hotbox(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var dries := Ages.now + 8.0
	var box := hotbox_of([])
	var other := hotbox_of([], Vector2i(25, 11))
	t.ok(other in Kitchen.stores_for_counter(land.state, land.state.builds[counter], ["hotbox"]), "the counter's")
	var walker := worker("counter", counter)
	walker.merge({"carries": CHIPS, "plate": {"dish": CHIPS, "day": Ages.today, "cold_at": 160.0, "dries": dries}, "from": box, "dish": CHIPS, "counter": counter}, true)
	land.change({"do": "build", "id": box, "build": null})
	t.eq(Staff.plate_order(land.state, walker).filter(func(id): return land.state.builds.has(id)), [other], "hotboxes only")
	step()
	t.eq([walker.carries, count(other, CHIPS), count(fridge, CHIPS)], ["", 1, 0], "in the other hotbox, never a fridge")
	_reset()


# A walker holding a plate that's gone cold has nothing the counter can sell, so the bell rings for one of us.
func test_a_cold_plate_in_hand_is_not_nearby(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var box := hotbox_of([])
	var walker := worker("counter", counter)
	walker.merge({"carries": CHIPS, "plate": {"dish": CHIPS, "day": Ages.today, "cold_at": 90.0, "dries": Ages.now + 8.0}, "from": box, "dish": CHIPS, "counter": counter}, true)
	var at: Dictionary = land.state.builds[counter]
	t.ok(not land.traffic._has_nearby(at, CHIPS), "a cold one doesn't count")
	walker.plate.cold_at = 160.0
	t.ok(land.traffic._has_nearby(at, CHIPS), "a hot one does")
	_reset()


# Their counter taken away while they carry a hot plate for it: it goes back to its hotbox, not around with them.
func test_a_hot_plate_goes_back_when_the_counter_goes(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var dries := Ages.now + 8.0
	var box := hotbox_of([chips(1, dries)])
	var walker := worker("counter", counter)
	land.set_build(counter, {"ticket": {"id": 1, "dish": CHIPS}})
	t.ok(until(func(): return walker.carries == CHIPS, 30.0), "fetched it")
	land.change({"do": "build", "id": counter, "build": null})
	t.ok(until(func(): return walker.carries == "", 10.0), "put down")
	t.eq(walker.has("plate"), false, "")
	var slot: Dictionary = land.state.builds[box].slots.filter(func(one): return one != null)[0]
	t.eq([slot.item, slot.count, slot.hot], [CHIPS, 1, dries], "back in its hotbox at its dries")
	t.eq([land.today.get("rotted", 0), everywhere(Ages.ROTTEN)], [0, 0], "nothing rotten")
	_reset()


# At bedtime a hot plate in someone's hands goes back to its hotbox, and dries out there overnight: rotten food, counted once.
func test_a_hot_plate_at_bedtime_goes_back_and_rots_once(t):
	shop()
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var box := hotbox_of([])
	var walker := worker("counter", counter)
	walker.merge({"carries": CHIPS, "plate": {"dish": CHIPS, "day": Ages.today, "cold_at": 160.0, "dries": Ages.now + 8.0}, "from": box, "dish": CHIPS, "counter": counter}, true)
	land.take_changes()
	land.end_day()
	var report: Dictionary = land.take_changes().filter(func(one): return one.do == "morning").back().report
	t.eq(report.get("rotted", 0), 1, "counted once")
	t.eq([count(box, CHIPS), count(box, Ages.ROTTEN), everywhere(Ages.ROTTEN)], [0, 1, 1], "rotten food, in its hotbox")
	land.end_day()
	t.eq(everywhere(Ages.ROTTEN), 1, "only once")
	_reset()


# Let go on the way back from the hotbox: the hot plate goes back before they leave.
func test_a_hot_plate_goes_back_when_they_are_let_go(t):
	shop()
	on_menu([CHIPS])
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var dries := Ages.now + 8.0
	var box := hotbox_of([chips(1, dries)])
	var walker := worker("counter", counter)
	land.set_build(counter, {"ticket": {"id": 1, "dish": CHIPS}})
	t.ok(until(func(): return walker.carries == CHIPS and not walker.way.is_empty(), 30.0), "on the way back with it")
	t.eq(land.request(SAM, "let_go", {"name": "Kim"}), "", "")
	t.ok(until(func(): return walker.carries == "", 10.0), "put down")
	var slot: Dictionary = land.state.builds[box].slots.filter(func(one): return one != null)[0]
	t.eq([slot.item, slot.count, slot.hot], [CHIPS, 1, dries], "back in its hotbox at its dries")
	t.eq([land.today.get("rotted", 0), everywhere(Ages.ROTTEN)], [0, 0], "nothing rotten")
	_reset()


func test_a_save_keeps_the_hot_plate(t):
	shop()
	land._spots[SAM] = AWAY
	_clocks(12.0, 100.0)
	var dries := Ages.now + 8.0
	var box := hotbox_of([])
	var walker := worker("counter", counter)
	walker.merge({"carries": CHIPS, "plate": {"dish": CHIPS, "day": Ages.today, "cold_at": 160.0, "dries": dries}, "from": box, "dish": CHIPS, "counter": counter}, true)
	var saved: Dictionary = land.saved().state
	var slot: Dictionary = saved.builds[box].slots.filter(func(one): return one != null)[0]
	t.eq([slot.item, slot.count, slot.hot], [CHIPS, 1, dries], "in the saved hotbox at its dries")
	t.eq(walker.carries, CHIPS, "still in their hands here")
	_reset()


func test_staff_never_work_a_fryer(t):
	shop()
	var fryer := put("fryer", Vector2i(20, 15))
	t.ok(not Staff.POSTS.has("fryer") and not Staff.POSTS.values().any(func(kinds): return "fryer" in kinds), "no fryer in POSTS")
	for job in Staff.JOBS:
		t.ok(not Staff.is_post_for(land.state, job, land.state.builds[fryer]), "%s: not a post" % job)


# A till on Every dish sells a hot dish only with a hotbox in its zone: a fridge alone never takes a hot order, and a
# hotbox out of the zone doesn't count.
func test_every_dish_needs_a_hotbox(t):
	shop()
	_clocks(12.0, 100.0)
	t.eq(land.request(SAM, "till_sells", {"id": counter, "what": Tills.EVERY_DISH, "is_on": true}), "", "Every dish on")
	var cold_only := Tills.menu(land.state, counter)
	t.eq(cold_only, Dishes.COLD, "a fridge: the cold dishes, and no hot one")
	t.ok(not land.traffic._open_counters().get(counter, []).has(CHIPS), "nobody orders hot chips here")
	# A hotbox with hot chips, out the back in no zone.
	var far := hotbox_of([chips(2, Ages.now + 8.0)], Vector2i(60, 42))
	t.eq(Zones.zone_of(land.state, far), 0, "")
	t.eq(Tills.menu(land.state, counter), Dishes.COLD, "a hotbox out of the zone doesn't count")
	# One beside the counter, holding hot chips.
	var box := hotbox_of([chips(2, Ages.now + 8.0)])
	t.eq(Zones.zone_of(land.state, box), zone, "in the counter's zone")
	t.eq(Tills.menu(land.state, counter), Dishes.ALL, "the hot dishes too")
	t.ok(land.traffic._open_counters()[counter].has(CHIPS), "hot chips can be ordered")
	t.ok(land.traffic._has_nearby(land.state.builds[counter], CHIPS), "and there are some")
	# Emptied, it still counts, as an empty fridge does, so the kitchen still makes for it.
	land.set_build(box, {"slots": Bag.empty(Things.BUILDS.hotbox.slots)})
	t.ok(Tills.menu(land.state, counter).has(CHIPS), "an empty hotbox still counts")
	t.ok(not land.traffic._has_nearby(land.state.builds[counter], CHIPS), "though there's none to fetch")
	# Taken away, hot dishes go with it.
	land.change({"do": "build", "id": box, "build": null})
	t.eq(Tills.menu(land.state, counter), Dishes.COLD, "no hotbox, no hot dishes")
	_reset()
