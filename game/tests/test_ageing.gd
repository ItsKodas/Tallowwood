extends "res://tests/stocking_land.gd"

# Food getting older on the host: stamped where it's kept, rated again when it moves, rotten once its hour comes, and counted
# for the morning. Nothing's sent unless a slot really changed.


func _at(day: int, hour: float) -> void:
	land.state.day = day
	land.state.hour = hour
	Ages.set_clock(land.state)


# The kitchen, with nothing in Sam's hands but tools.
func begin() -> void:
	kitchen()
	land.set_person(SAM, {"bar": Bag.starting_bar()})


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


# A crate holding these slots, the rest empty.
func crate_of(given: Array, cell := Vector2i(30, 12)) -> int:
	var id := put("crate", cell)
	var slots: Array = Bag.empty(Things.BUILDS.crate.slots)
	for i in given.size():
		slots[i] = given[i]
	land.set_build(id, {"slots": slots})
	return id


func slot_of(id: int, i := 0) -> Variant:
	return land.state.builds[id].slots[i]


func sent(changes: Array, kinds: Array) -> Array:
	return changes.filter(func(one): return one.do in kinds)


func test_unstamped_gets_stamped(t):
	kitchen()
	_at(1, 10.0)
	var id := crate_of([{"item": "lettuces", "count": 3}])
	land.ageing.run()
	t.eq(slot_of(id), {"item": "lettuces", "count": 3, "day": 1, "off": 178.0, "at": "shelf"}, "stamped for a shelf, 144 hours on")
	_reset()


func test_lettuce_rots_after_three_days(t):
	begin()
	_at(1, 23.0)
	var id := crate_of([{"item": "lettuces", "count": 3}])
	land.ageing.run()
	_at(3, 23.0)
	t.eq(land.ageing.run(), 0, "nothing rotten two days on")
	t.eq(slot_of(id).item, "lettuces", "still lettuces at day 3, 23:00")
	_at(4, 23.0)
	t.eq(land.ageing.run(), 3, "three rotted")
	t.eq(slot_of(id), {"item": "rotten_food", "count": 3}, "rotten food in the same slot, the same count")
	t.eq(land.today.rotted, 3, "counted for today")
	_reset()


func test_rotten_food_never_changes(t):
	kitchen()
	_at(1, 10.0)
	var id := crate_of([{"item": "rotten_food", "count": 4}])
	land.ageing.run()
	_at(9, 10.0)
	land.ageing.run()
	t.eq(slot_of(id), {"item": "rotten_food", "count": 4}, "")
	_reset()


func test_rotting_stacks_onto_rotten_food(t):
	kitchen()
	_at(4, 23.0)
	var old := {"day": 1, "off": 119.0, "at": "shelf"}
	var id := crate_of([{"item": "rotten_food", "count": 18}, {"item": "lettuces", "count": 5}.merged(old), {"item": "radishes", "count": 1}.merged(old)])
	t.eq(land.ageing.run(), 6, "")
	var slots: Array = land.state.builds[id].slots
	t.eq(slots[0], {"item": "rotten_food", "count": 20}, "topped up to a full stack")
	t.eq(slots[1], {"item": "rotten_food", "count": 4}, "the rest stays where it was, and the radish goes onto it")
	t.eq(slots[2], null, "")
	t.eq(all_of("rotten_food"), 24, "nothing lost")
	_reset()


func test_rotting_counts_for_the_morning(t):
	kitchen()
	_at(1, 22.0)
	var id := crate_of([{"item": "lettuces", "count": 3}, {"item": "radishes", "count": 4}, {"item": "pumpkins", "count": 2}])
	land.ageing.run()
	# Go off at 3:00 on day 4, after bedtime on day 3 and before the morning.
	land.set_build(id, {"slots": land.state.builds[id].slots.map(func(slot): return slot.merged({"off": 99.0}, true) if slot != null and slot.item != "pumpkins" else slot)})
	_at(3, 22.0)
	t.eq(land.ageing.run(), 0, "nothing's rotten at bedtime")
	land.end_day()
	t.eq(land.state.report.rotted, 7, "the morning's report counts both stacks")
	t.eq(land.state.day, 4, "a new day")
	t.eq(land.today.rotted, 0, "today starts at none")
	t.eq(slot_of(id, 0), {"item": "rotten_food", "count": 7}, "the radishes went onto the lettuces' rotten food")
	t.eq(slot_of(id, 1), null, "")
	t.eq(slot_of(id, 2).item, "pumpkins", "the pumpkins keep")
	_reset()


func test_nothing_sent_when_nothing_changes(t):
	kitchen()
	_at(1, 10.0)
	crate_of([{"item": "lettuces", "count": 3}])
	give(SAM, {"tomatoes": 2})
	land.take_changes()
	land.ageing.run()
	t.eq(sent(land.take_changes(), ["build"]).size(), 1, "the crate's stamp is sent once")
	land.ageing.run()
	t.eq(sent(land.take_changes(), ["build", "person"]), [], "the second pass sends nothing")
	_reset()


func test_rotting_in_hands(t):
	begin()
	_at(1, 10.0)
	give(SAM, {"tomatoes": 4})
	land.ageing.run()
	var bar: Array = land.state.people[SAM].bar
	var at := bar.find(bar.filter(func(slot): return slot != null and slot.item == "tomatoes")[0])
	t.eq(bar[at].get("off"), 202.0, "tomatoes in hands are stamped for a shelf")
	_at(8, 10.0)
	land.ageing.run()
	t.eq(land.state.people[SAM].bar[at], {"item": "rotten_food", "count": 4}, "rotten in place")
	t.eq(bar_count(SAM, "tomatoes"), 0, "")
	_reset()


func test_rotting_in_a_backpack(t):
	kitchen()
	_at(1, 10.0)
	var pack: Array = land.state.people[SAM].pack.duplicate(true)
	pack[0] = {"item": "strawberries", "count": 2, "day": 1, "off": 50.0, "at": "shelf"}
	land.set_person(SAM, {"pack": pack})
	_at(2, 3.0)
	t.eq(land.ageing.run(), 2, "")
	t.eq(land.state.people[SAM].pack[0], {"item": "rotten_food", "count": 2}, "")
	_reset()


func test_night_counts(t):
	kitchen()
	_at(1, 22.0)
	var id := crate_of([{"item": "lettuces", "count": 3}])
	land.ageing.run()
	t.near(Ages.hours_left(slot_of(id)), 144.0, "a whole shelf life at bedtime")
	land.end_day()
	t.eq([land.state.day, land.state.hour], [2, Day.STARTS], "the morning")
	t.eq(slot_of(id).get("off"), 190.0, "still going off when it did")
	t.near(Ages.hours_left(slot_of(id)), 136.0, "8 hours older")
	_reset()


func test_clients_follow_the_clock(t):
	kitchen()
	var copy: Dictionary = land.state.duplicate(true)
	Homestead.apply(copy, {"do": "clock", "hour": 15.5})
	t.eq([Ages.today, Ages.now], [copy.day, copy.day * 24.0 + 15.5], "after the clock")
	Homestead.apply(copy, {"do": "morning", "report": {"day": copy.day}})
	t.eq([Ages.today, Ages.now], [copy.day, Pages.now(copy)], "after the morning")
	t.eq(Ages.today, land.state.day + 1, "the next day")
	_reset()


func test_moving_food_is_rated_again(t):
	kitchen()
	_at(2, 12.0)
	# Half its 96 shelf hours left, so half of 192 in a fridge.
	var slots: Array = Bag.empty(Things.BUILDS.fridge.slots)
	slots[0] = {"item": "tomatoes", "count": 2, "day": 1, "off": 108.0, "at": "shelf"}
	land.set_build(fridge, {"slots": slots})
	land.ageing.run()
	t.eq(land.state.builds[fridge].slots[0], {"item": "tomatoes", "count": 2, "day": 1, "off": 156.0, "at": "fridge"}, "")
	_reset()


func test_dishes_get_only_a_day(t):
	kitchen()
	_at(2, 12.0)
	var slots: Array = Bag.empty(Things.BUILDS.fridge.slots)
	slots[0] = {"item": "garden_salad", "count": 2}
	slots[1] = {"item": "garden_salad", "count": 1, "day": 1}
	land.set_build(fridge, {"slots": slots})
	_at(9, 12.0)
	land.ageing.run()
	t.eq(land.state.builds[fridge].slots[0], {"item": "garden_salad", "count": 2, "day": 9}, "stamped with the day")
	t.eq(land.state.builds[fridge].slots[1], {"item": "garden_salad", "count": 1, "day": 1}, "never rotted here: Kitchen.spoil counts nights")
	_reset()


func test_piles_age_on_the_ground(t):
	kitchen()
	_at(1, 10.0)
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "pile", "cell": Vector2i(30, 14), "turn": 0, "left": 0, "slots": [{"item": "radishes", "count": 6}]}})
	land.ageing.run()
	t.eq(slot_of(id).get("at"), "shelf", "")
	_at(5, 10.0)
	land.ageing.run()
	t.eq(slot_of(id), {"item": "rotten_food", "count": 6}, "a pile of rotten food")
	_reset()


func test_stocker_loads_get_stamped(t):
	begin()
	_at(1, 23.0)
	var stamped := {"day": 1, "off": 30.0, "at": "shelf"}
	var walker := {"loads": [
		{"item": "tomatoes", "many": 3, "from": 0, "cell": Vector2i.ZERO},
		{"item": "lettuces", "many": 2, "from": 0, "cell": Vector2i.ZERO, "like": stamped},
		{"item": "wood", "many": 5, "from": 0, "cell": Vector2i.ZERO},
	]}
	land.staff.walkers.append(walker)
	land.take_changes()
	land.ageing.run()
	t.eq(walker.loads[0].get("like"), {"day": 1, "off": 143.0, "at": "shelf"}, "an unstamped load is stamped for a shelf")
	t.eq(walker.loads[1].like, stamped, "a stamped one is left, even past its hour: loads only get stamped")
	t.ok(not walker.loads[2].has("like"), "wood never ages")
	t.eq(land.take_changes(), [], "loads are the host's own: nothing's sent")
	land.staff.walkers.clear()
	_reset()


func test_step_runs_once_an_hour(t):
	kitchen()
	_at(1, 10.0)
	var id := crate_of([{"item": "lettuces", "count": 3}])
	land.ageing.step(1.0)
	land.ageing.step(Day.SECONDS_AN_HOUR - 2.0)
	t.ok(not slot_of(id).has("off"), "not yet")
	land.ageing.step(1.0)
	t.eq(slot_of(id).get("off"), 106.0, "after a game hour of play, on the clock as it is")
	land.set_build(id, {"slots": [{"item": "lettuces", "count": 3}, null, null, null]})
	# Everyone asleep early, so the hours fly by.
	land.state.hour += 1.0
	land.ageing.step(0.1)
	t.ok(slot_of(id).has("off"), "and after an hour of game time, however fast it went")
	_reset()


func test_the_pass_is_quick_on_a_full_land(t):
	full_land()
	_at(1, 12.0)
	land.ageing.run()
	land.take_changes()
	# The best of five, so a busy PC doesn't fail it: it's the code being timed. The bar is twice the 5 ms budget, so another
	# Godot running doesn't fail it; the time printed beside it shows a slow-down.
	var best := 1 << 30
	for i in 5:
		var began := Time.get_ticks_usec()
		land.ageing.run()
		best = mini(best, Time.get_ticks_usec() - began)
	print("  the ageing pass took %d us on a full land (budget 5 ms)" % best)
	t.eq(land.take_changes(), [], "nothing changed, nothing sent")
	t.ok(best < 10000, "under 10 ms: %d us" % best)
	_reset()
