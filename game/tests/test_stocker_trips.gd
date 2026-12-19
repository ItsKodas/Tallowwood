extends "res://tests/stocking_land.gd"

# The Stocker walking a trip: picking goods up in the back store and putting them in the shop, and what happens when the
# shop changes while they walk.

var _time := 0.0


# An honesty box in the shop that lists just this.
func box_selling(item: String, cell := Vector2i(24, 4)) -> int:
	var id := till_selling([item], cell)
	assert(Zones.zone_of(land.state, id) == zone)
	return id


# A box short of pumpkins, and 60 in the back store.
func pumpkin_shop() -> void:
	shop()
	box_selling("pumpkins")
	fill(back, {"pumpkins": 60})


func paint(cell: Vector2i, is_on: bool) -> void:
	assert(land.request(SAM, "zone_paint", {"id": zone, "from": cell, "to": cell, "is_on": is_on}) == "")


# Wood in every empty slot, so there's no room left for anything else.
func stuff(id: int) -> void:
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	for i in slots.size():
		if slots[i] == null:
			slots[i] = {"item": "wood", "count": Bag.stack_of("wood")}
	land.set_build(id, {"slots": slots})


func mo() -> Dictionary:
	return land.staff.walker_of("Mo")


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].get("slots", []), item)


func loaded(walker: Dictionary) -> int:
	return walker.get("loads", []).reduce(func(sum, one): return sum + one.many, 0)


# Mo has picked up everything and set off with it.
func is_carrying() -> bool:
	var walker := mo()
	return walker.has("trip") and walker.trip.stage >= walker.trip.pickups.size() and loaded(walker) > 0


func step() -> void:
	drive_quiet(0.05)
	_time += 0.05


# Steps until is_there gives true, at most seconds. Gives whether it did.
func until(is_there: Callable, seconds := 120.0) -> bool:
	for i in int(seconds / 0.05):
		if is_there.call():
			return true
		step()
	return is_there.call()


# Steps until Mo's trip is over, checking after every step. Gives whether it ended.
func finish_trip(check: Callable, seconds := 180.0) -> bool:
	for i in int(seconds / 0.05):
		step()
		check.call()
		if not mo().has("trip"):
			return true
	return false


func piles_of(item: String) -> Array:
	return land.state.builds.keys().filter(func(id):
		var build: Dictionary = land.state.builds[id]
		return build.what == "pile" and build.slots[0] != null and build.slots[0].item == item)


func test_a_stocker_carries_into_a_zone(t):
	pumpkin_shop()
	stocker()
	var lost := []
	t.ok(until(func(): return mo().has("trip"), 10.0), "a trip starts")
	t.ok(finish_trip(func(): if everywhere("pumpkins") != 60: lost.append(everywhere("pumpkins"))), "and ends")
	t.eq(lost, [], "never more or less than 60 anywhere")
	t.ok(count(crate_in, "pumpkins") >= 20, "%d in the shop" % count(crate_in, "pumpkins"))
	t.eq(60 - count(back, "pumpkins"), count(crate_in, "pumpkins"), "what went in came out of the back store")
	t.eq(mo().get("loads", []), [], "nothing in their arms")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held")
	t.eq(mo().doing, "idle", "")


func test_goods_come_out_when_picked_up(t):
	pumpkin_shop()
	stocker()
	t.ok(until(func(): return loaded(mo()) > 0, 60.0), "picked up")
	var carried := loaded(mo())
	t.eq(count(back, "pumpkins"), 60 - carried, "out of the back store at once")
	t.eq(count(crate_in, "pumpkins"), 0, "and not in the shop yet")
	t.eq(everywhere("pumpkins"), 60, "")
	t.eq(mo().loads[0].from, back, "")
	t.eq(mo().loads[0].cell, Vector2i(60, 40), "")


func test_a_trip_is_called_off_when_the_goods_are_gone(t):
	pumpkin_shop()
	stocker()
	t.ok(until(func(): return mo().has("trip"), 10.0), "")
	fill(back, {})
	t.ok(finish_trip(func(): pass), "called off")
	t.eq(mo().get("loads", []), [], "")
	t.ok(not mo().has("trip"), "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")


func test_a_full_crate_sends_goods_to_the_zones_other_storage(t):
	pumpkin_shop()
	var shelves := put("shelves", Vector2i(26, 10))
	t.eq(Zones.zone_of(land.state, shelves), zone, "")
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var drops: Array = mo().trip.drops
	var first: int = drops[0].id
	t.ok(drops.all(func(drop): return drop.id == first), "all for one place: %s" % [drops])
	var other := shelves if first == crate_in else crate_in
	stuff(first)
	var lost := []
	t.ok(finish_trip(func(): if everywhere("pumpkins") != 60: lost.append(everywhere("pumpkins"))), "")
	t.eq(lost, [], "")
	t.eq(count(other, "pumpkins"), 60, "into the zone's other storage")
	t.eq(count(first, "pumpkins"), 0, "")


# Wood carried to fill a crate set up for it, which is switched to Anything on the way: it isn't filled, and nor is the
# shop's other Anything crate. The wood goes back.
func test_a_fill_never_goes_in_storage_open_to_anything(t):
	shop()
	till_selling(["stone"], Vector2i(24, 4))
	var wood_crate := put("crate", Vector2i(26, 10))
	t.eq(Zones.zone_of(land.state, wood_crate), zone, "")
	land.set_build(wood_crate, {"takes": {"tags": ["Wood"], "items": []}})
	t.eq(land.state.builds[crate_in].get("takes"), null, "")
	fill(back, {"wood": 40})
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	t.ok(mo().trip.drops.all(func(drop): return drop.kind == "fill" and drop.id == wood_crate), "a fill: %s" % [mo().trip.drops])
	land.set_build(wood_crate, {"takes": null})
	var lost := []
	t.ok(finish_trip(func(): if everywhere("wood") != 40: lost.append(everywhere("wood"))), "")
	t.eq(lost, [], "")
	t.eq(count(wood_crate, "wood"), 0, "not in the crate now open to Anything")
	t.eq(count(crate_in, "wood"), 0, "nor the other one")
	t.eq(count(back, "wood"), 40, "back where it came from")
	t.eq(piles_of("wood"), [], "")

func test_with_no_room_in_the_zone_goods_go_back(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	stuff(crate_in)
	var lost := []
	t.ok(finish_trip(func(): if everywhere("pumpkins") != 60: lost.append(everywhere("pumpkins"))), "")
	t.eq(lost, [], "")
	t.eq(count(back, "pumpkins"), 60, "back where they came from")
	t.eq(count(crate_in, "pumpkins"), 0, "")
	t.eq(piles_of("pumpkins"), [], "")


func test_ingredients_never_fall_back_out_of_reach(t):
	shop()
	var far := put("crate", Vector2i(60, 12))
	paint(Vector2i(60, 12), true)
	t.eq(Zones.zone_of(land.state, far), zone, "")
	t.ok(not far in Stocking.reach(land.state, zone), "40 from the table")
	fill(back, {"lettuces": 20, "tomatoes": 20, "radishes": 20})
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	t.ok(mo().trip.drops.all(func(drop): return drop.kind == "menu" and drop.id == crate_in), "%s" % [mo().trip.drops])
	stuff(crate_in)
	var lost := []
	t.ok(finish_trip(func():
		for item in ["lettuces", "tomatoes", "radishes"]:
			if everywhere(item) != 20:
				lost.append(item)), "")
	t.eq(lost, [], "")
	t.ok(Bag.is_empty(land.state.builds[far].slots), "nothing in the far crate: %s" % [land.state.builds[far].slots])
	for item in ["lettuces", "tomatoes", "radishes"]:
		t.eq(count(back, item), 20, "%s back where they came from" % item)


func test_with_nowhere_at_all_goods_are_a_pile(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var carried := loaded(mo())
	stuff(crate_in)
	stuff(back)
	var lost := []
	t.ok(finish_trip(func(): if everywhere("pumpkins") != 60: lost.append(everywhere("pumpkins"))), "")
	t.eq(lost, [], "")
	var piles := piles_of("pumpkins")
	t.eq(piles.reduce(func(sum, id): return sum + count(id, "pumpkins"), 0), carried, "on piles")
	t.ok(piles.all(func(id): return Plot.middle_of(land.state.builds[id]).distance_to(mo().at) <= Trips.SPILLS_WITHIN), "beside the walker")
	t.ok(piles.all(func(id): return count(id, "pumpkins") <= Bag.stack_of("pumpkins")), "a stack at most each")


func test_a_rubbed_out_zone_sends_goods_back(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	paint(Vector2i(22, 11), false)
	t.eq(Zones.zone_of(land.state, crate_in), 0, "")
	var lost := []
	t.ok(finish_trip(func(): if everywhere("pumpkins") != 60: lost.append(everywhere("pumpkins"))), "")
	t.eq(lost, [], "")
	t.eq(count(crate_in, "pumpkins"), 0, "not into what's now the back store")
	t.eq(count(back, "pumpkins"), 60, "back where they came from")


func test_a_moved_crate_is_followed(t):
	pumpkin_shop()
	stocker()
	t.ok(until(func(): return is_carrying() and not mo().way.is_empty(), 60.0), "")
	var to := Vector2i(22, 14)
	land._spots[SAM] = Vector2(25.5, 13.5)
	t.eq(land.request(SAM, "move", {"id": crate_in, "cell": to, "turn": 0}), "", "moved")
	t.eq(land.state.builds[crate_in].cell, to, "")
	t.eq(Zones.zone_of(land.state, crate_in), zone, "still in the shop")
	t.eq(mo().way, [], "they stop to look again")
	# Kept in an array, as a lambda can't change what it was given.
	var last := [land.state.builds[crate_in].slots.duplicate(true)]
	var far := []
	t.ok(finish_trip(func():
		if land.state.builds[crate_in].slots != last[0]:
			last[0] = land.state.builds[crate_in].slots.duplicate(true)
			far.append(Plot.far_from(mo().at, Plot.area(land.state.builds[crate_in])))), "")
	t.eq(count(crate_in, "pumpkins"), 60, "into the crate where it is now")
	t.eq(far.size(), 1, "")
	t.ok(far.all(func(one): return one <= Staff.AT_STORAGE), "beside it: %s" % [far])


func test_a_walled_in_crate_is_tried_once(t):
	pumpkin_shop()
	var cell := Vector2i(22, 11)
	for side in Plot.SIDES:
		land.change({"do": "piece", "at": Edges.between(cell, cell + side), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	stocker()
	var tries := []
	var was_going := false
	var lost := []
	for i in int(160.0 / 0.05):
		step()
		if everywhere("pumpkins") != 60:
			lost.append(_time)
		var walker := mo()
		var going: bool = walker.has("trip") and walker.trip.drops.any(func(drop): return drop.id == crate_in)
		if going and not was_going:
			tries.append(_time)
		was_going = going
	t.eq(lost, [], "")
	t.ok(tries.size() >= 2, "tried again once the minute's up: %s" % [tries])
	for i in range(1, tries.size()):
		t.ok(tries[i] - tries[i - 1] >= Stocking.SKIPS_FOR, "a minute apart: %s" % [tries])
	t.eq(count(back, "pumpkins"), 60, "")
	t.ok(not mo().has("trip") or mo().trip.stage < mo().trip.pickups.size(), "not still carrying round")


func test_a_player_at_the_only_crate_doesnt_send_goods_round_and_round(t):
	pumpkin_shop()
	land._spots[SAM] = Vector2(23.5, 11.5)
	t.ok(Plot.far_from(land.spot_of(SAM), Plot.area(land.state.builds[crate_in])) <= Staff.AT_STORAGE, "")
	stocker()
	var starts := 0
	var was_going := false
	var arrived := -1.0
	var put_in := -1.0
	for i in int(120.0 / 0.05):
		step()
		var walker := mo()
		var going: bool = walker.has("trip")
		if going and not was_going:
			starts += 1
		was_going = going
		if arrived < 0.0 and going and walker.trip.stage >= walker.trip.pickups.size() and walker.way.is_empty() \
				and Plot.far_from(walker.at, Plot.area(land.state.builds[crate_in])) <= Staff.AT_STORAGE:
			arrived = _time
		if put_in < 0.0 and count(crate_in, "pumpkins") > 0:
			put_in = _time
	t.eq(count(crate_in, "pumpkins"), 60, "in the crate")
	t.eq(starts, 1, "one trip")
	t.ok(arrived >= 0.0, "")
	t.ok(put_in - arrived <= Staff.WAITS_FOR_US + 0.15, "a pause of %.2f s" % (put_in - arrived))
	t.ok(put_in - arrived >= Staff.WAITS_FOR_US - 0.15, "they waited for us: %.2f s" % (put_in - arrived))


func test_a_player_at_the_source_doesnt_stall_the_stocker(t):
	pumpkin_shop()
	land._spots[SAM] = Vector2(59.5, 41.5)
	t.ok(Plot.far_from(land.spot_of(SAM), Plot.area(land.state.builds[back])) <= Staff.AT_STORAGE, "")
	stocker()
	var arrived := -1.0
	var taken := -1.0
	for i in int(120.0 / 0.05):
		step()
		var walker := mo()
		if arrived < 0.0 and walker.has("trip") and walker.trip.stage == 0 and walker.way.is_empty() \
				and Plot.far_from(walker.at, Plot.area(land.state.builds[back])) <= Staff.AT_STORAGE:
			arrived = _time
		if taken < 0.0 and count(back, "pumpkins") < 60:
			taken = _time
	t.ok(arrived >= 0.0 and taken >= 0.0, "")
	t.ok(taken - arrived <= 5.0, "out %.2f s after they got there" % (taken - arrived))
	t.ok(count(crate_in, "pumpkins") > 0, "")


func test_a_crate_being_carried_is_left_alone(t):
	pumpkin_shop()
	var shelves := put("shelves", Vector2i(26, 10))
	t.eq(Zones.zone_of(land.state, shelves), zone, "")
	land.change({"do": "carrying", "name": SAM, "id": crate_in})
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.ok(not trip.is_empty() and trip.drops.all(func(drop): return drop.id != crate_in), "not planned: %s" % [trip])
	land.change({"do": "carrying", "name": SAM, "id": 0})
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	t.ok(mo().trip.drops.any(func(drop): return drop.id == crate_in), "planned while nobody had it")
	land.change({"do": "carrying", "name": SAM, "id": crate_in})
	var lost := []
	t.ok(finish_trip(func(): if everywhere("pumpkins") != 60: lost.append(everywhere("pumpkins"))), "")
	t.eq(lost, [], "")
	t.eq(count(crate_in, "pumpkins"), 0, "left alone")
	t.eq(count(shelves, "pumpkins"), 60, "elsewhere")


func test_a_leg_that_takes_too_long_ends(t):
	pumpkin_shop()
	stocker()
	# Some way along, so going back is a walk of its own.
	var from := Plot.middle_of(land.state.builds[back])
	t.ok(until(func(): return is_carrying() and not mo().way.is_empty() and mo().at.distance_to(from) > 6.0, 60.0), "")
	var drop: int = mo().trip.drops[0].id
	var spot: Vector2 = mo().at
	for i in int((Staff.LEG_SECONDS + 1.0) / 0.05):
		step()
		mo().at = spot
	t.ok(land.staff.trips.held.skip.has(drop), "left alone for a while")
	t.ok(mo().has("trip") and mo().trip.stage >= mo().trip.pickups.size() + 1, "on to the next stop")
	t.ok(mo().has("trip") and not mo().trip.too_long, "which has a leg of its own")
	var lost := []
	t.ok(finish_trip(func(): if everywhere("pumpkins") != 60: lost.append(everywhere("pumpkins"))), "")
	t.eq(lost, [], "")
	t.eq(count(drop, "pumpkins"), 0, "")
	t.eq(count(back, "pumpkins"), 60, "back where they came from")
	t.eq(piles_of("pumpkins"), [], "")


func test_two_stockers_never_take_the_same_goods(t):
	shop()
	box_selling("tomatoes")
	fill(crate_in, {"wood": 20})
	fill(back, {"tomatoes": 30})
	stocker("Mo")
	stocker("Jay", Vector2(31.5, 5.5))
	var picked := 0
	var starts := 0
	var going := {}
	var lost := []
	for i in int(120.0 / 0.05):
		step()
		if everywhere("tomatoes") != 30:
			lost.append(_time)
		for walker in land.staff.walkers:
			if walker.has("trip") and not going.get(walker.name, false):
				starts += 1
				picked += walker.trip.pickups.reduce(func(sum, one): return sum + one.many, 0)
			going[walker.name] = walker.has("trip")
	t.eq(lost, [], "")
	t.ok(starts >= 1, "")
	t.ok(picked <= 30, "picked %d" % picked)
	t.eq(count(back, "tomatoes") + count(crate_in, "tomatoes"), 30, "")


func test_staff_never_carry_dishes(t):
	shop()
	var cold := put("fridge", Vector2i(60, 30))
	t.eq(Zones.zone_of(land.state, cold), 0, "")
	fill(cold, {"garden_salad": 10})
	fill(back, {"garden_salad": 5})
	land.set_build(crate_in, {"takes": {"tags": Storing.TAGS.duplicate(), "items": []}})
	var was := [land.state.builds[cold].slots.duplicate(true), land.state.builds[back].slots.duplicate(true)]
	stocker()
	drive_quiet(120.0)
	t.eq(land.state.builds[cold].slots, was[0], "the fridge is as it was")
	t.eq(land.state.builds[back].slots, was[1], "")
	t.eq(mo().get("loads", []), [], "")


func test_a_stocker_settles_once_the_shop_has_enough(t):
	pumpkin_shop()
	put("shelves", Vector2i(26, 10))
	var more := put("crate", Vector2i(62, 40))
	fill(more, {"pumpkins": 80})
	stocker()
	trip_done()
	drive_quiet(3.0)
	t.ok(count(back, "pumpkins") + count(more, "pumpkins") > 0, "goods left to carry")
	var slots := {}
	for id in land.state.builds:
		slots[id] = land.state.builds[id].get("slots", []).duplicate(true)
	var starts := 0
	var was_going := false
	for i in int(120.0 / 0.05):
		step()
		var going: bool = mo().has("trip")
		if going and not was_going:
			starts += 1
		was_going = going
	t.eq(starts, 0, "no trip")
	var changed := slots.keys().filter(func(id): return land.state.builds[id].get("slots", []) != slots[id])
	t.eq(changed, [], "no storage changed")


func test_a_settled_stocker_plans_only_when_something_changes(t):
	pumpkin_shop()
	stocker()
	trip_done()
	drive_quiet(3.0)
	var made: int = land.staff.trips.plans_made
	drive_quiet(20.0)
	t.eq(land.staff.trips.plans_made, made, "nothing changed, no plan")
	put("fence", Vector2i(40, 20))
	drive_quiet(2.5)
	t.eq(land.staff.trips.plans_made, made + 1, "one when a build changes")
	made = land.staff.trips.plans_made
	drive_quiet(33.0)
	t.eq(land.staff.trips.plans_made, made + 1, "and one after 30 s, in case")
