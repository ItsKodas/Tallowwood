extends "res://tests/kitchen_land.gd"

# Dishes count their nights by the day they were made: one out of a fridge, two in one. What's left goes rotten where it
# is, plates in hands too. A save from before keeps its fridges' yesterday's plates going off when they did.


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func _salads(slots: Array) -> Array:
	var out := Bag.empty(Things.BUILDS.fridge.slots)
	for i in slots.size():
		out[i] = slots[i]
	return out


func _morning() -> Dictionary:
	land.take_changes()
	land.end_day()
	return land.take_changes().filter(func(one): return one.do == "morning").back().report


func test_fridge_dish_keeps_one_night(t):
	kitchen()
	Ages.set_clock(land.state)
	land.set_build(fridge, {"slots": _salads([{"item": "garden_salad", "count": 5}])})
	t.eq(_morning().rotted, 0, "the first night it keeps")
	t.eq(land.state.builds[fridge].slots[0], {"item": "garden_salad", "count": 5, "day": 1}, "still the salads made on day 1")
	t.eq(_morning().rotted, 5, "the second night it goes, and the card counts it")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), Bag.count(land.state.builds[fridge].slots, Ages.ROTTEN)], [0, 5], "rotten food in the fridge")
	_reset()


func test_out_of_a_fridge_it_rots_the_first_night(t):
	kitchen()
	Ages.set_clock(land.state)
	var crate := put("crate", Vector2i(18, 12))
	var slots: Array = land.state.builds[crate].slots.duplicate(true)
	slots[0] = {"item": "fruit_cup", "count": 3}
	slots[1] = {"item": "wood", "count": 4}
	land.set_build(crate, {"slots": slots})
	t.eq(_morning().rotted, 3, "")
	t.eq(land.state.builds[crate].slots.slice(0, 2), [{"item": Ages.ROTTEN, "count": 3}, {"item": "wood", "count": 4}], "rotten where it was")
	_reset()


func test_plates_in_hands_rot(t):
	kitchen()
	Ages.set_clock(land.state)
	land.set_person(SAM, {"plates": Plates.of(["garden_salad"]) + Plates.of(["fruit_cup"], {"day": Ages.today - 1})})
	t.eq(_morning().rotted, 2, "")
	t.eq(Carry.count(land.state.people[SAM], Ages.ROTTEN), 2, "rotten food in my bag")
	t.eq(land.state.people[SAM].plates, [], "")
	_reset()


func test_plates_in_hands_with_a_full_bag_go_at_my_feet(t):
	kitchen()
	Ages.set_clock(land.state)
	var carry := land.carried(SAM)
	for list in ["bar", "pack"]:
		for i in carry[list].size():
			if carry[list][i] == null:
				carry[list][i] = {"item": "stone", "count": Bag.stack_of("stone")}
	land.set_carried(SAM, carry)
	land.set_person(SAM, {"plates": Plates.of(["garden_salad", "garden_salad"])})
	land._spots[SAM] = Vector2(21.0, 8.6)
	t.eq(_morning().rotted, 2, "")
	t.eq(Carry.count(land.state.people[SAM], Ages.ROTTEN), 0, "no room on me")
	var piles: Array = land.state.builds.values().filter(func(build): return build.what == "pile" and build.slots[0] != null and build.slots[0].item == Ages.ROTTEN)
	t.eq(piles.size(), 1, "a pile")
	if piles.size() == 1:
		t.eq(piles[0].slots[0].count, 2, "")
		t.ok(Plot.far_from(Vector2(21.0, 8.6), Plot.area(piles[0])) < 1.5, "at my feet")
	t.eq(land.state.people[SAM].plates, [], "")
	_reset()


# Somebody away with plates in their hands and a full bag: the rotten food goes into storage, as what they left behind does.
func test_plates_of_someone_away_go_into_storage(t):
	kitchen([SAM, JO])
	Ages.set_clock(land.state)
	var crate := put("crate", Vector2i(18, 12))
	land.go_away(JO)
	var carry := land.carried(JO)
	for list in ["bar", "pack"]:
		for i in carry[list].size():
			if carry[list][i] == null:
				carry[list][i] = {"item": "stone", "count": Bag.stack_of("stone")}
	land.set_carried(JO, carry)
	land.set_person(JO, {"plates": Plates.of(["garden_salad", "fruit_cup"])})
	t.eq(_morning().rotted, 2, "")
	t.eq(Bag.count(land.state.builds[crate].slots, Ages.ROTTEN), 2, "in the crate")
	t.eq(land.state.people[JO].plates, [], "")
	_reset()


# With nowhere at all: counted, though there's nowhere to put it.
func test_plates_of_someone_away_with_nowhere_to_go_are_still_counted(t):
	kitchen([SAM, JO])
	Ages.set_clock(land.state)
	land.go_away(JO)
	var carry := land.carried(JO)
	for list in ["bar", "pack"]:
		for i in carry[list].size():
			if carry[list][i] == null:
				carry[list][i] = {"item": "stone", "count": Bag.stack_of("stone")}
	land.set_carried(JO, carry)
	land.set_person(JO, {"plates": Plates.of(["garden_salad"])})
	t.eq(_morning().rotted, 1, "")
	t.eq(land.state.people[JO].plates, [], "")
	_reset()


func test_oldest_plate_first(t):
	kitchen()
	land.state.day = 2
	Ages.set_clock(land.state)
	land.set_build(fridge, {"slots": _salads([{"item": "garden_salad", "count": 3, "day": 2}, {"item": "garden_salad", "count": 1, "day": 1}])})
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), "", "")
	t.eq(land.state.people[SAM].plates, [{"dish": "garden_salad", "day": 1}], "day 1's first, and it's old")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 3, "")
	t.ok(land.state.builds[fridge].slots.all(func(slot): return slot == null or slot.day == 2), "only day 2's left")
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), "", "")
	t.eq(land.state.people[SAM].plates.map(func(plate): return plate.day), [1, 2], "the next is today's")
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "")
	var days := {}
	for slot in land.state.builds[fridge].slots:
		if slot != null:
			days[slot.day] = days.get(slot.day, 0) + slot.count
	t.eq(days, {1: 4}, "back in one stack, the old one on top")
	t.eq(land.state.builds[fridge].slots.filter(func(slot): return slot != null).map(func(slot): return Bag.lots_of(slot).map(func(lot): return [lot.day, lot.count])), [[[1, 1], [2, 3]]], "each as old as it was")
	t.eq(land.state.builds[fridge].has("yesterdays"), false, "")
	_reset()


func test_staff_take_the_oldest_plate_first(t):
	kitchen()
	land.state.day = 2
	Ages.set_clock(land.state)
	land.set_build(fridge, {"slots": _salads([{"item": "garden_salad", "count": 1, "day": 2}, {"item": "garden_salad", "count": 1, "day": 1}])})
	var walker := {"name": "Kim", "fridge": fridge, "dish": "garden_salad", "at": Vector2(21.0, 11.5), "facing": 0.0, "carries": "", "wait": 0.0}
	land.staff._take_plate(walker)
	t.eq([walker.carries, walker.plate.day], ["garden_salad", 1], "yesterday's")
	land.staff._take_plate(walker)
	t.eq(walker.plate.day, 2, "then today's")
	t.eq(land.state.builds[fridge].has("yesterdays"), false, "")
	_reset()


func test_old_save_yesterdays(t):
	kitchen()
	var save := land.saved()
	save.state.day = 3
	var old: Dictionary = save.state.builds[fridge]
	old.slots = [{"item": "garden_salad", "count": 5}, {"item": "fruit_cup", "count": 1}, null, null]
	old.yesterdays = {"garden_salad": 2, "fruit_cup": 4}
	land = Homestead.new(save.state, save.today)
	var fresh: Dictionary = land.state.builds[fridge]
	t.eq(fresh.has("yesterdays"), false, "no yesterdays")
	t.eq(fresh.slots.size(), 8, "8 slots")
	var stacks: Array = fresh.slots.filter(func(slot): return slot != null)
	stacks.sort_custom(func(a, b): return a.item + str(a.day) < b.item + str(b.day))
	t.eq(stacks, [{"item": "fruit_cup", "count": 1, "day": 2}, {"item": "garden_salad", "count": 5, "day": 2, "more": [{"count": 3, "day": 3}]}], "2 from day 2 and 3 from day 3, and never more old than there are")
	# Opened again, nothing changes.
	var again := Homestead.new(land.saved().state, land.saved().today)
	t.eq(again.state.builds[fridge].slots, fresh.slots, "only once")
	# And the old ones go tonight.
	land.take_changes()
	land.end_day()
	var report: Dictionary = land.take_changes().filter(func(one): return one.do == "morning").back().report
	t.eq(report.rotted, 3, "yesterday's go off tonight")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 3, "today's keep")
	_reset()


func test_old_fridges_get_eight_slots(t):
	kitchen()
	var save := land.saved()
	save.state.builds[fridge].slots = [{"item": "garden_salad", "count": 5}, null, null, null]
	land = Homestead.new(save.state, save.today)
	t.eq(land.state.builds[fridge].slots, [{"item": "garden_salad", "count": 5}, null, null, null, null, null, null, null], "")
	t.eq(Things.BUILDS.fridge.slots, 8, "and new ones have 8")


func test_an_old_day_without_rotted_loads(t):
	kitchen()
	Ages.set_clock(land.state)
	var save := land.saved()
	save.today.erase("rotted")
	land = Homestead.new(save.state, save.today)
	land.set_person(SAM, {"plates": Plates.of(["garden_salad"])})
	t.eq(_morning().rotted, 1, "")
	_reset()


func test_morning_card_says_rotten(t):
	var report := {"day": 2, "sold": {}, "profit": 0, "stopped": 1, "no_space": 0, "no_way": 0, "gathered": {}, "passed_out": []}
	t.ok(MorningCard.notes(report.merged({"rotted": 3})).has("3 things went rotten."), "")
	t.ok(MorningCard.notes(report.merged({"rotted": 1})).has("1 thing went rotten."), "")
	t.ok(not MorningCard.notes(report.merged({"rotted": 0})).any(func(line): return "rotten" in line), "")
	t.ok(MorningCard.notes(report.merged({"spoiled": 2})).has("2 dishes went off overnight and got thrown out."), "an old report still reads")
	t.ok(not MorningCard.notes(report.merged({"spoiled": 2, "rotted": 2})).any(func(line): return "thrown out" in line), "only the old line, on old reports")
