extends "res://tests/stocking_land.gd"

# Burnt food is waste like rotten food: a Waste crate wants it, it never stacks with rotten food, a bin takes it, a bin run
# fetches it, and the morning card counts it.

const BURNT := "burnt_food"
const ROTTEN := "rotten_food"
const FROM := Vector2(30.5, 5.5)
const WASTE := {"tags": ["Waste"], "items": []}
const FOOD := {"tags": ["Food"], "items": []}

var _time := 0.0


func plain() -> void:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 12.0


func mo() -> Dictionary:
	return land.staff.walker_of("Mo")


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].get("slots", []), item)


func step() -> void:
	drive_quiet(0.05)
	_time += 0.05


func until(is_there: Callable, seconds := 120.0) -> bool:
	for i in int(seconds / 0.05):
		if is_there.call():
			return true
		step()
	return is_there.call()


func stand_by(cell: Vector2i) -> void:
	land._spots[SAM] = Vector2(cell) + Vector2(0.5, 1.5)


func test_burnt_is_waste(t):
	t.eq(Ages.BURNT, "burnt_food", "")
	t.ok(Ages.is_waste(BURNT) and Ages.is_waste(ROTTEN), "both are")
	t.ok(not Ages.is_waste("tomatoes") and not Ages.is_waste("hot_chips"), "food isn't")
	t.ok(Storing.wants({"what": "crate", "takes": WASTE}, BURNT), "a Waste crate wants burnt food")
	t.ok(not Storing.wants({"what": "crate", "takes": FOOD}, BURNT), "a Food crate doesn't")
	t.eq(Storing.strays({"what": "crate", "takes": FOOD, "slots": [{"item": BURNT, "count": 2}]}), [], "never a stray")
	t.eq(Ages.rotten_in([{"item": BURNT, "count": 2}, {"item": ROTTEN, "count": 3}, null]), 5, "both counted")


func test_burnt_stacks_whatever_the_day(t):
	var row := Bag.empty(4)
	var old := {"item": BURNT, "count": 2, "day": 1}
	row[0] = old
	Ages.today = 5
	Ages.now = 5 * 24.0
	t.eq(Bag.put(row, BURNT, 3, {"day": 4}), 0, "all of it goes in")
	t.eq(row[0].count, 5, "topped up the one stack")
	t.ok(row[1] == null, "no second slot")
	row[0] = {"item": ROTTEN, "count": 2}
	t.eq(Bag.put(row, BURNT, 3, {}), 0, "")
	t.eq([row[0].item, row[0].count, row[1].item, row[1].count], [ROTTEN, 2, BURNT, 3], "never onto rotten food")


func test_the_bin_takes_burnt(t):
	start()
	clear_land()
	stand_by(Vector2i(30, 12))
	var bin := build(SAM, "bin", Vector2i(30, 12))
	give(SAM, {BURNT: 2, ROTTEN: 1, "tomatoes": 2})
	t.eq(land.request(SAM, "bin", {"id": bin}), "", "")
	t.eq(land.today.thrown_out, 3, "")
	t.eq(Carry.count(land.state.people[SAM], BURNT), 0, "")
	t.eq(bar_count(SAM, "tomatoes"), 2, "the rest stays")


func test_throw_out_takes_burnt(t):
	start()
	clear_land()
	stand_by(Vector2i(30, 12))
	var crate := build(SAM, "crate", Vector2i(30, 12))
	var rows: Array = Bag.empty(Things.BUILDS.crate.slots)
	rows[0] = {"item": BURNT, "count": 4}
	rows[1] = {"item": "bricks", "count": 3}
	rows[2] = {"item": ROTTEN, "count": 2}
	land.set_build(crate, {"slots": rows})
	stand_by(Vector2i(33, 12))
	build(SAM, "bin", Vector2i(33, 12))
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "throw_out", {"id": crate}), "", "")
	t.eq(count(crate, BURNT) + count(crate, ROTTEN), 0, "")
	t.eq(count(crate, "bricks"), 3, "")
	t.eq(land.today.thrown_out, 6, "")


func test_stocker_bins_burnt(t):
	shop()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	fill(crate_in, {BURNT: 3, ROTTEN: 2, "tomatoes": 5})
	var bin := put("bin", Vector2i(40, 20))
	var trip := Stocking.bin_run(land.state, FROM, Stocking.no_holds())
	t.eq(trip.pickups.map(func(one): return [one.id, one.item, one.many]), [[crate_in, ROTTEN, 2], [crate_in, BURNT, 3]], "both are picked up: %s" % [trip])
	t.eq(trip.drops.map(func(one): return [one.id, one.item, one.many, one.kind]), [[bin, ROTTEN, 2, "bin"], [bin, BURNT, 3, "bin"]], "")
	stocker()
	t.ok(until(func(): return land.today.thrown_out == 5 and not mo().has("trip"), 180.0), "it's in the bin")
	t.eq([count(crate_in, BURNT), count(crate_in, ROTTEN)], [0, 0], "")
	t.eq(everywhere(BURNT) + everywhere(ROTTEN), 0, "nothing lost or dropped")


func test_tidy_and_strays_leave_it_alone(t):
	plain()
	var crate := put("crate", Vector2i(30, 20))
	land.set_build(crate, {"takes": FOOD})
	fill(crate, {BURNT: 3})
	var open := put("crate", Vector2i(34, 20))
	var waste := put("crate", Vector2i(38, 20))
	land.set_build(waste, {"takes": WASTE})
	t.eq(Storing.strays(land.state.builds[crate]), [], "no stray")
	var survey := Stocking.survey(land.state, Stocking.no_holds())
	t.ok(not str(survey).contains(BURNT), "survey leaves it: %s" % [survey])
	stocker()
	drive_quiet(30.0)
	t.eq(count(crate, BURNT), 3, "it stays: no bin, no run")
	t.eq([count(open, BURNT), count(waste, BURNT)], [0, 0], "not moved to an open or a Waste crate")
	t.ok(not mo().has("trip"), "")


func test_words(t):
	t.eq(Ages.words({"item": BURNT, "count": 1}), "Burnt. Throw it in a bin.", "")
	t.eq(Ages.words({"item": ROTTEN, "count": 1}), "Rotten. Throw it in a bin.", "")


func test_morning_card_counts_burnt(t):
	var base := {"day": 1, "sold": {}, "spent": 0, "profit": 0, "stopped": 0, "no_space": 0, "no_way": 0, "gathered": {}, "passed_out": []}
	t.ok("3 things burnt." in MorningCard.notes(base.merged({"burnt": 3}, true)), "")
	t.ok("1 thing burnt." in MorningCard.notes(base.merged({"burnt": 1}, true)), "")
	t.ok(not MorningCard.notes(base).any(func(line): return "burnt" in line), "an old report has no line")
	t.ok(not MorningCard.notes(base.merged({"burnt": 0}, true)).any(func(line): return "burnt" in line), "nor with none")


func test_old_today_gets_burnt(t):
	start()
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	save.today.erase("burnt")
	save.today.erase("fried")
	land = Homestead.new(save.state, save.today)
	t.eq(land.today.burnt, 0, "")
	t.eq(land.today.fried, [], "")
	t.eq([Homestead._blank_day().burnt, Homestead._blank_day().fried], [0, []], "a new day starts at nothing")


# A mixed load of rotten and burnt food, through the trips' waste paths. Everything in storage, in arms and on the ground,
# plus what's in a bin.
func all_waste() -> int:
	return everywhere(ROTTEN) + everywhere(BURNT) + land.today.thrown_out


func shop_waste() -> Dictionary:
	var out := {}
	for id in land.state.builds:
		if Zones.zone_of(land.state, id) != 0 and count(id, ROTTEN) + count(id, BURNT) > 0:
			out[id] = count(id, ROTTEN) + count(id, BURNT)
	return out


func is_carrying() -> bool:
	var walker := mo()
	return walker.has("trip") and walker.trip.stage >= walker.trip.pickups.size() and not walker.get("loads", []).is_empty()


func finish_trip(check: Callable, seconds := 180.0) -> bool:
	for i in int(seconds / 0.05):
		step()
		check.call()
		if not mo().has("trip"):
			return true
	return false


func stuff(id: int) -> void:
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	for i in slots.size():
		if slots[i] == null:
			slots[i] = {"item": "wood", "count": Bag.stack_of("wood")}
	land.set_build(id, {"slots": slots})


func kept(mix: Dictionary) -> Array:
	return [mix.get(ROTTEN, 0), mix.get(BURNT, 0)]


const MIXES := [{ROTTEN: 3, BURNT: 2}, {BURNT: 5}]


func test_mixed_bin_goes_away_midway(t):
	for mix in MIXES:
		for has_another in [true, false]:
			_time = 0.0
			shop()
			put("shelves", Vector2i(26, 10))
			fill(crate_in, mix)
			var bin := put("bin", Vector2i(28, 14))
			if has_another:
				put("bin", Vector2i(44, 20))
			stocker()
			t.ok(until(is_carrying, 60.0), "carrying")
			land.change({"do": "build", "id": bin, "build": null})
			var lost := []
			var wrong := []
			t.ok(finish_trip(func():
				if all_waste() != 5:
					lost.append(_time)
				for id in shop_waste():
					if id != crate_in:
						wrong.append(id)), "")
			t.eq(lost, [], "never more or less")
			t.eq(wrong, [], "never in another shop crate")
			if has_another:
				t.eq(land.today.thrown_out, 5, "into the other bin")
				t.eq(everywhere(ROTTEN) + everywhere(BURNT), 0, "")
			else:
				t.eq([count(crate_in, ROTTEN), count(crate_in, BURNT)], kept(mix), "back where they came from")
				t.eq(land.today.thrown_out, 0, "")


func test_mixed_with_its_crate_full_goes_out_back(t):
	for mix in MIXES:
		shop()
		var shelves := put("shelves", Vector2i(26, 10))
		fill(crate_in, mix)
		var bin := put("bin", Vector2i(28, 14))
		stocker()
		t.ok(until(is_carrying, 60.0), "carrying")
		land.change({"do": "build", "id": bin, "build": null})
		stuff(crate_in)
		var lost := []
		t.ok(finish_trip(func(): if all_waste() != 5: lost.append(_time)), "")
		t.eq(lost, [], "")
		t.eq(count(shelves, ROTTEN) + count(shelves, BURNT), 0, "not the shop's shelves")
		t.eq([count(back, ROTTEN), count(back, BURNT)], kept(mix), "out back")


func test_mixed_put_away_now(t):
	for mix in MIXES:
		for case in ["bin", "from", "back"]:
			shop()
			var shelves := put("shelves", Vector2i(26, 10))
			if case == "bin":
				put("bin", Vector2i(44, 20))
			if case == "back":
				stuff(crate_in)
			stocker()
			var walker := mo()
			walker.loads = []
			for item in [BURNT, ROTTEN]:
				if mix.has(item):
					walker.loads.append({"item": item, "many": mix[item], "from": crate_in, "cell": Vector2i(22, 11)})
			land.staff.trips.put_away_now(walker)
			t.eq(walker.loads, [], case)
			t.eq(count(shelves, ROTTEN) + count(shelves, BURNT), 0, case)
			t.eq(land.today.thrown_out, 5 if case == "bin" else 0, case)
			t.eq([count(crate_in, ROTTEN), count(crate_in, BURNT)], kept(mix) if case == "from" else [0, 0], case)
			t.eq([count(back, ROTTEN), count(back, BURNT)], kept(mix) if case == "back" else [0, 0], case)


func test_mixed_going_back(t):
	for mix in MIXES:
		shop()
		var shelves := put("shelves", Vector2i(26, 10))
		fill(crate_in, mix)
		var bin := put("bin", Vector2i(28, 14))
		stocker()
		t.ok(until(is_carrying, 60.0), "carrying")
		land.change({"do": "build", "id": bin, "build": null})
		stuff(crate_in)
		land.staff.trips.go_back(mo(), Vector2(30.5, 5.5))
		var lost := []
		t.ok(finish_trip(func(): if all_waste() != 5: lost.append(_time)), "")
		t.eq(lost, [], "")
		t.eq(count(shelves, ROTTEN) + count(shelves, BURNT), 0, "not the shop's shelves")
		t.eq([count(back, ROTTEN), count(back, BURNT)], kept(mix), "out back")


# A helper called back with a bin on the way to their post: waste goes in it, whether rotten, burnt or both.
func test_mixed_going_back_takes_a_bin_on_the_way(t):
	for mix in MIXES:
		shop()
		fill(crate_in, mix)
		var bin := put("bin", Vector2i(26, 8))
		stocker()
		t.ok(until(is_carrying, 60.0), "carrying")
		land.staff.trips.go_back(mo(), Vector2(30.5, 5.5))
		var lost := []
		t.ok(finish_trip(func(): if all_waste() != 5: lost.append(_time)), "")
		t.eq(lost, [], "")
		t.eq(land.today.thrown_out, 5, "into the bin on the way: %s" % [mix])
		t.ok(land.state.builds.has(bin), "")


# Waste is never put in a shop's storage it didn't come from, even by a stop planned for it.
func test_a_drop_never_puts_waste_in_other_shop_storage(t):
	for item in [ROTTEN, BURNT]:
		shop()
		stocker()
		var walker := mo()
		walker.loads = [{"item": item, "many": 2, "from": back, "cell": Vector2i(60, 40)}]
		walker.trip = {"zone": zone, "pickups": [], "drops": [], "stage": 0, "tried": {}}
		var stop := {"id": crate_in, "item": item, "many": 2, "kind": "back"}
		t.ok(not land.staff.trips._drop(walker, stop, land.state.builds[crate_in]), item)
		t.eq(count(crate_in, item), 0, item)
		t.eq(walker.loads.size(), 1, "still carried: %s" % item)
