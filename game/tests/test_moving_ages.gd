extends "res://tests/stocking_land.gd"

# Moving food never makes it fresher: the Stocker's trips, piles, hand moves and pockets all keep the oldest stamp they took.

const TODAY := 5
const YESTERDAY := 4
const OLD := {"day": YESTERDAY, "off": 200.0, "at": "shelf"}


func _clock() -> void:
	Ages.today = TODAY
	Ages.now = TODAY * 24.0 + 12.0


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


# A stack of yesterday's.
func old(item: String, many: int) -> Dictionary:
	return {"item": item, "count": many}.merged(OLD)


# An honesty box that lists just this, in the shop's zone.
func box_selling(item: String, cell := Vector2i(24, 4)) -> int:
	var id := till_selling([item], cell)
	assert(Zones.zone_of(land.state, id) == zone)
	return id


# This storage holds these slots, the rest empty.
func hold_slots(id: int, given: Array) -> void:
	var slots: Array = Bag.empty(Things.BUILDS[land.state.builds[id].what].slots)
	for i in given.size():
		slots[i] = given[i]
	land.set_build(id, {"slots": slots})


func tomatoes_in(id: int) -> Array:
	return land.state.builds[id].slots.filter(func(slot): return slot != null and slot.item == "tomatoes")


func piles_of(item: String) -> Array:
	return land.state.builds.keys().filter(func(id):
		var build: Dictionary = land.state.builds[id]
		return build.what == "pile" and build.slots[0] != null and build.slots[0].item == item)


func many_of(list: Array, item: String) -> int:
	return list.reduce(func(sum, one): return sum + (one.many if one.item == item else 0), 0)


func test_stocker_keeps_ages(t):
	_clock()
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	box_selling("tomatoes")
	hold_slots(back, [old("tomatoes", 30)])
	stocker()
	trip_done()
	var got := tomatoes_in(crate_in)
	t.ok(not got.is_empty(), "the shop's crate has tomatoes")
	t.ok(got.all(func(slot): return Ages.day_of(slot) == YESTERDAY), "all of them yesterday's: %s" % [got])
	t.ok(got.all(func(slot): return slot.get("off") == OLD.off), "going off when they did")
	t.eq(everywhere("tomatoes"), 30, "none lost")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held once it's done")
	_reset()


func test_stocker_room_counts_days(t):
	_clock()
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	box_selling("tomatoes")
	var stack := Bag.stack_of("tomatoes")
	var wood := {"item": "wood", "count": Bag.stack_of("wood")}
	var slots := []
	for i in Things.BUILDS[land.state.builds[crate_in].what].slots - 2:
		slots.append(wood.duplicate())
	# Today's tomatoes with room on the stack, and one empty slot.
	slots.append({"item": "tomatoes", "count": 10})
	hold_slots(crate_in, slots)
	hold_slots(back, [old("tomatoes", stack), old("tomatoes", stack), old("tomatoes", stack)])
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.eq(many_of(trip.get("drops", []), "tomatoes"), stack, "only the empty slot's worth: today's stack won't take yesterday's")
	t.eq(many_of(trip.get("pickups", []), "tomatoes"), stack, "and only that much picked up")
	stocker()
	trip_done()
	var got := tomatoes_in(crate_in)
	t.eq(got.size(), 2, "two stacks: %s" % [got])
	t.ok(got.any(func(slot): return slot.count == 10 and Ages.day_of(slot) == TODAY), "today's left as it was")
	t.ok(got.any(func(slot): return slot.count == stack and Ages.day_of(slot) == YESTERDAY), "yesterday's in a stack of its own")
	t.eq(piles_of("tomatoes"), [], "nothing left on the ground")
	t.eq(everywhere("tomatoes"), 3 * stack + 10, "none lost")
	_reset()


func test_spilled_pile_keeps_age(t):
	_clock()
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	for id in [back, crate_in]:
		hold_slots(id, range(Things.BUILDS.crate.slots).map(func(_i): return {"item": "wood", "count": Bag.stack_of("wood")}))
	stocker()
	var walker := land.staff.walker_of("Mo")
	walker.at = Vector2(30.5, 5.5)
	# Today's pile right where they stand, which yesterday's mustn't go on.
	var today_pile := pile_of("tomatoes", 3, Vector2i(30, 5))
	walker.loads = [{"item": "tomatoes", "many": 5, "from": back, "cell": Vector2i(60, 40), "like": OLD.duplicate()}]
	land.staff.trips.put_away_now(walker)
	t.eq(land.state.builds[today_pile].slots[0], {"item": "tomatoes", "count": 3}, "today's pile left alone")
	var piles := piles_of("tomatoes").filter(func(id): return id != today_pile)
	t.eq(piles.size(), 1, "a pile of their own")
	if piles.size() != 1:
		_reset()
		return
	var pile: int = piles[0]
	t.eq(land.state.builds[pile].slots[0], old("tomatoes", 5), "yesterday's, as they were")
	# Picked up again, still yesterday's.
	land._spots[SAM] = Plot.middle_of(land.state.builds[pile]) + Vector2(0.0, 1.0)
	t.eq(land.request(SAM, "fetch", {"id": pile, "slot": 0, "many": 5}), "", "picked up")
	var mine := Carry.everything(land.state.people[SAM]).filter(func(slot): return slot != null and slot.item == "tomatoes" and slot.count == 5)
	t.eq(mine, [old("tomatoes", 5)], "in hand as yesterday's")
	_reset()


func test_a_spill_from_a_trip_keeps_age(t):
	_clock()
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	for id in [back, crate_in]:
		hold_slots(id, range(Things.BUILDS.crate.slots).map(func(_i): return {"item": "wood", "count": Bag.stack_of("wood")}))
	stocker()
	var walker := land.staff.walker_of("Mo")
	walker.at = Vector2(30.5, 5.5)
	walker.trip = {"zone": 0, "pickups": [], "drops": [], "stage": 0, "job": "stocker", "help": false, "back": false, "tried": {},
		"waited": 0.0, "leg": 0.0, "too_long": false}
	walker.loads = [{"item": "tomatoes", "many": 5, "from": back, "cell": Vector2i(60, 40), "like": OLD.duplicate()}]
	land.staff.trips._spill(walker, "tomatoes", 5)
	var piles := piles_of("tomatoes")
	t.eq(piles.size(), 1, "")
	if piles.size() == 1:
		t.eq(land.state.builds[piles[0]].slots[0], old("tomatoes", 5), "yesterday's on the ground")
	_reset()


func test_saved_loads_keep_ages(t):
	_clock()
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	stocker()
	var walker := land.staff.walker_of("Mo")
	walker.loads = [{"item": "tomatoes", "many": 5, "from": back, "cell": Vector2i(60, 40), "like": OLD.duplicate()}]
	var copy: Dictionary = land.saved().state
	t.eq(copy.builds[back].slots.filter(func(slot): return slot != null), [old("tomatoes", 5)], "back where it came from, yesterday's")
	# And with no room there, onto the ground, yesterday's still.
	hold_slots(back, range(Things.BUILDS.crate.slots).map(func(_i): return {"item": "wood", "count": Bag.stack_of("wood")}))
	copy = land.saved().state
	var piles: Array = copy.builds.values().filter(func(build): return build.what == "pile")
	t.eq(piles.size(), 1, "")
	if piles.size() == 1:
		t.eq(piles[0].slots[0], old("tomatoes", 5), "yesterday's on the ground")
	_reset()


func test_put_away_keeps_age(t):
	_clock()
	shop()
	var bar: Array = Bag.starting_bar()
	bar[6] = old("lettuces", 4)
	land.set_person(SAM, {"bar": bar})
	land.go_away(SAM)
	land._look_after_the_absent()
	var found := []
	for id in land.state.builds:
		for slot in land.state.builds[id].get("slots", []):
			if slot != null and slot.item == "lettuces" and Ages.day_of(slot) == YESTERDAY:
				found.append(slot.count)
	t.eq(found, [4], "in storage as yesterday's")
	_reset()


func test_carry_send_keeps_age(t):
	_clock()
	shop()
	var bar: Array = Bag.empty(Things.BAR)
	bar[0] = old("tomatoes", 5)
	var pack: Array = Bag.empty(8)
	pack[0] = {"item": "tomatoes", "count": 2}
	land.set_person(SAM, {"bar": bar, "pack": pack, "back": Things.STARTING_PACK})
	t.eq(land.request(SAM, "carry_send", {"list": "bar", "slot": 0, "item": "tomatoes"}), "", "")
	var person: Dictionary = land.state.people[SAM]
	t.eq(person.pack[0], {"item": "tomatoes", "count": 2}, "today's not topped up with yesterday's")
	t.eq(person.pack[1], old("tomatoes", 5), "yesterday's in a slot of its own")
	_reset()


func test_carry_move_keeps_age(t):
	_clock()
	shop()
	var bar: Array = Bag.empty(Things.BAR)
	bar[0] = old("tomatoes", 5)
	bar[1] = {"item": "tomatoes", "count": 2}
	bar[2] = old("tomatoes", 1)
	land.set_person(SAM, {"bar": bar, "pack": Bag.empty(8), "back": Things.STARTING_PACK})
	t.eq(land.request(SAM, "carry_move", {"from_list": "bar", "from": 0, "to_list": "bar", "to": 1, "item": "tomatoes"}), "", "")
	var person: Dictionary = land.state.people[SAM]
	t.eq([person.bar[0], person.bar[1]], [{"item": "tomatoes", "count": 2}, old("tomatoes", 5)], "swapped, not topped up")
	t.eq(land.request(SAM, "carry_move", {"from_list": "bar", "from": 2, "to_list": "bar", "to": 1, "item": "tomatoes"}), "", "")
	person = land.state.people[SAM]
	t.eq([person.bar[1], person.bar[2]], [old("tomatoes", 6), null], "the same day tops up and keeps its stamp")
	t.eq(land.request(SAM, "carry_move", {"from_list": "bar", "from": 0, "to_list": "pack", "to": 0, "item": "tomatoes"}), "", "")
	person = land.state.people[SAM]
	t.eq(land.request(SAM, "carry_move", {"from_list": "bar", "from": 1, "to_list": "pack", "to": 0, "item": "tomatoes"}), "", "")
	person = land.state.people[SAM]
	t.eq([person.bar[1], person.pack[0]], [{"item": "tomatoes", "count": 2}, old("tomatoes", 6)], "into the backpack, swapped")
	_reset()


func test_carry_takes_oldest_across_bar_and_pack(t):
	_clock()
	var person := {"bar": Bag.empty(4), "pack": Bag.empty(4), "back": Things.STARTING_PACK}
	person.bar[0] = old("tomatoes", 3)
	person.pack[0] = {"item": "tomatoes", "count": 3}
	var took := []
	t.eq(Carry.take(person, "tomatoes", 1, took), 1, "")
	t.eq([person.bar[0].count, person.pack[0].count], [2, 3], "yesterday's on the bar goes first")
	t.eq(Bag.oldest(took).day, YESTERDAY, "")
	t.eq(Carry.take(person, "tomatoes", 3, []), 3, "")
	t.eq([person.bar[0], person.pack[0].count], [null, 2], "then today's")
	# Anything else, the backpack first, as ever.
	var wood := {"bar": Bag.empty(4), "pack": Bag.empty(4), "back": Things.STARTING_PACK}
	wood.bar[0] = {"item": "wood", "count": 3}
	wood.pack[0] = {"item": "wood", "count": 3}
	Carry.take(wood, "wood", 1)
	t.eq([wood.bar[0].count, wood.pack[0].count], [3, 2], "")
	_reset()


func test_pockets_keep_ages(t):
	_clock()
	shop()
	var bar: Array = Bag.empty(Things.BAR)
	bar[0] = old("tomatoes", 5)
	bar[1] = {"item": "tomatoes", "count": 5}
	land.set_person(SAM, {"bar": bar, "pack": Bag.empty(8), "back": Things.STARTING_PACK})
	var pockets := Pockets.new(land, SAM)
	var took := {}
	t.ok(pockets.take({"tomatoes": 3}, took), "")
	t.eq(Bag.oldest(took.tomatoes).day, YESTERDAY, "the oldest taken first, and said so")
	t.ok(pockets.give({"tomatoes": 3}, false, {"tomatoes": Bag.oldest(took.tomatoes)}), "")
	pockets.keep()
	var person: Dictionary = land.state.people[SAM]
	t.eq([person.bar[0], person.bar[1]], [old("tomatoes", 5), {"item": "tomatoes", "count": 5}], "back on yesterday's stack")
	var other := Pockets.new(land, SAM)
	t.eq(other.give_what_fits({"lettuces": 2}, false, {"lettuces": OLD.duplicate()}), {}, "")
	other.keep()
	t.ok(Carry.everything(land.state.people[SAM]).has(old("lettuces", 2)), "given as yesterday's")
	_reset()


# The shop's crate is wood but for one slot of 10 tomatoes of the day given; one crate out back near the shop holds 20 of one
# day, and the far one 20 of the other. Gives the near crate.
func _two_days_shop(on_shelf: Dictionary, near: Dictionary, far: Dictionary) -> int:
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	box_selling("tomatoes")
	var wood := {"item": "wood", "count": Bag.stack_of("wood")}
	hold_slots(crate_in, [wood.duplicate(), wood.duplicate(), wood.duplicate(), {"item": "tomatoes", "count": 10}.merged(on_shelf)])
	var close := out_back(Vector2i(32, 14))
	hold_slots(close, [{"item": "tomatoes", "count": 20}.merged(near)])
	hold_slots(back, [{"item": "tomatoes", "count": 20}.merged(far)])
	return close


func test_the_stocker_fetches_the_day_there_is_room_for(t):
	_clock()
	var close := _two_days_shop(OLD, {}, OLD)
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.eq(trip.get("pickups", []).map(func(one): return [one.id, one.many]), [[back, 10]], "yesterday's, from the far crate")
	stocker()
	for i in 4:
		trip_done(120.0)
	t.eq(tomatoes_in(crate_in), [old("tomatoes", 20)], "yesterday's onto yesterday's")
	t.eq(Bag.count(land.state.builds[close].slots, "tomatoes"), 20, "today's left where they were")
	t.eq(land.staff.trips.starts, 1, "one trip, not the same one again and again")
	_reset()


func test_the_stocker_fetches_today_for_todays_room(t):
	_clock()
	var close := _two_days_shop({}, OLD, {})
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.eq(trip.get("pickups", []).map(func(one): return [one.id, one.many]), [[back, 10]], "today's, from the far crate")
	stocker()
	for i in 4:
		trip_done(120.0)
	t.eq(tomatoes_in(crate_in), [{"item": "tomatoes", "count": 20}], "today's onto today's")
	t.eq(Bag.count(land.state.builds[close].slots, "tomatoes"), 20, "yesterday's left where they were")
	t.eq(land.staff.trips.starts, 1, "")
	_reset()


func test_a_drop_with_no_room_is_skipped_a_while(t):
	_clock()
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	box_selling("tomatoes")
	hold_slots(back, [old("tomatoes", 20)])
	stocker()
	t.ok(until_carrying(), "on the way with them")
	# While they walk, the shop's crate fills with wood but for a stack of today's, which yesterday's won't go on.
	var wood := {"item": "wood", "count": Bag.stack_of("wood")}
	hold_slots(crate_in, [wood.duplicate(), wood.duplicate(), wood.duplicate(), {"item": "tomatoes", "count": 5}])
	trip_done(120.0)
	t.ok(land.staff.trips.held.skip.has(crate_in), "left out of plans for a while")
	t.eq(everywhere("tomatoes"), 25, "none lost")
	_reset()


func test_a_full_drop_isnt_skipped(t):
	_clock()
	shop()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	box_selling("tomatoes")
	hold_slots(back, [old("tomatoes", 20)])
	stocker()
	t.ok(until_carrying(), "on the way with them")
	# Full of wood: planning sees that too, so there's nothing to keep away from.
	hold_slots(crate_in, range(4).map(func(_i): return {"item": "wood", "count": Bag.stack_of("wood")}))
	trip_done(120.0)
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held or skipped")
	t.eq(everywhere("tomatoes"), 20, "none lost")
	_reset()


func until_carrying() -> bool:
	for i in int(60.0 / 0.05):
		var walker := land.staff.walker_of("Mo")
		if walker.has("trip") and walker.trip.stage >= walker.trip.pickups.size() and not walker.get("loads", []).is_empty():
			return true
		drive_quiet(0.05)
	return false


func test_the_pointer_sees_a_pile_of_another_day_as_full(t):
	_clock()
	var pile := {"what": "pile", "cell": Vector2i(3, 3), "slots": [old("tomatoes", 5)]}
	t.ok(Hands.is_full_for(pile, {"item": "tomatoes", "count": 2}), "today's go beside yesterday's")
	t.ok(not Hands.is_full_for(pile, old("tomatoes", 2)), "yesterday's go on it")
	t.ok(Hands.is_full_for(pile, {"item": "lettuces", "count": 2}), "")
	_reset()
