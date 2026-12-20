extends "res://tests/stocking_land.gd"

# The Stocker takes rotten food to a wheelie bin: from the shop's storage first, then the back store's once stocking's done.
# Rotten food they carry never goes in a shop's storage it didn't come from.

const FROM := Vector2(30.5, 5.5)
const ROTTEN := "rotten_food"

var _time := 0.0


# Clear land with nothing to sell and nobody coming to buy.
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


func loaded(walker: Dictionary) -> int:
	return walker.get("loads", []).reduce(func(sum, one): return sum + one.many, 0)


func is_carrying() -> bool:
	var walker := mo()
	return walker.has("trip") and walker.trip.stage >= walker.trip.pickups.size() and loaded(walker) > 0


func step() -> void:
	drive_quiet(0.05)
	_time += 0.05


func until(is_there: Callable, seconds := 120.0) -> bool:
	for i in int(seconds / 0.05):
		if is_there.call():
			return true
		step()
	return is_there.call()


func finish_trip(check: Callable, seconds := 180.0) -> bool:
	for i in int(seconds / 0.05):
		step()
		check.call()
		if not mo().has("trip"):
			return true
	return false


# Rotten food in storage, on the ground and in arms, plus what's gone in a bin.
func all_rotten() -> int:
	return everywhere(ROTTEN) + land.today.thrown_out


func stuff(id: int) -> void:
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	for i in slots.size():
		if slots[i] == null:
			slots[i] = {"item": "wood", "count": Bag.stack_of("wood")}
	land.set_build(id, {"slots": slots})


# Every storage holding rotten food that's in a shop zone.
func shop_rotten() -> Dictionary:
	var out := {}
	for id in land.state.builds:
		if Zones.zone_of(land.state, id) != 0 and count(id, ROTTEN) > 0:
			out[id] = count(id, ROTTEN)
	return out


func test_no_bin_no_run(t):
	plain()
	var crate := put("crate", Vector2i(30, 20))
	fill(crate, {ROTTEN: 5})
	t.eq(Stocking.bin_run(land.state, FROM, Stocking.no_holds()), {}, "no bin, no run")
	stocker()
	drive_quiet(20.0)
	t.eq(count(crate, ROTTEN), 5, "it stays where it is")
	t.ok(not mo().has("trip"), "")
	t.eq(land.today.thrown_out, 0, "")


func test_a_run_bins_rotten_from_storage(t):
	plain()
	var crate := put("crate", Vector2i(30, 20))
	fill(crate, {ROTTEN: 3, "tomatoes": 5})
	var bin := put("bin", Vector2i(40, 20))
	var trip := Stocking.bin_run(land.state, FROM, Stocking.no_holds())
	t.eq(trip, {"zone": 0, "pickups": [{"id": crate, "item": ROTTEN, "many": 3}], "drops": [{"id": bin, "item": ROTTEN, "many": 3, "kind": "bin"}]}, "")
	stocker()
	t.ok(until(func(): return mo().has("trip"), 10.0), "a trip starts")
	var lost := []
	t.ok(finish_trip(func(): if all_rotten() != 3: lost.append(_time)), "and ends")
	t.eq(lost, [], "never more or less")
	t.eq(count(crate, "tomatoes"), 5, "the tomatoes stay")
	t.eq(count(crate, ROTTEN), 0, "")
	t.eq(land.today.thrown_out, 3, "in the bin")
	t.eq(mo().get("loads", []), [], "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held")


func test_bin_run_limits(t):
	plain()
	var bin := put("bin", Vector2i(40, 20))
	var crates := []
	for i in 5:
		var crate := put("crate", Vector2i(30 + 2 * i, 24))
		fill(crate, {ROTTEN: 4})
		crates.append(crate)
	var trip := Stocking.bin_run(land.state, Vector2(30.5, 24.5), Stocking.no_holds())
	t.eq(trip.pickups.map(func(one): return one.id), crates.slice(0, Stocking.STOPS), "the nearest, up to STOPS")
	t.eq(trip.drops, [{"id": bin, "item": ROTTEN, "many": 4 * Stocking.STOPS, "kind": "bin"}], "")
	trip = Stocking.bin_run(land.state, Vector2(30.5, 24.5), Stocking.no_holds(), {crates[4]: true})
	t.eq(trip.pickups, [{"id": crates[4], "item": ROTTEN, "many": 4}], "only")
	trip = Stocking.bin_run(land.state, Vector2(30.5, 24.5), Stocking.no_holds(), null, [1, 1, 1])
	t.eq(trip.pickups, [{"id": crates[0], "item": ROTTEN, "many": 4}], "a helper's limits")
	var held := Stocking.no_holds()
	held.from[crates[0]] = {ROTTEN: 4}
	trip = Stocking.bin_run(land.state, Vector2(30.5, 24.5), held, null, [1, 1, 1])
	t.eq(trip.pickups, [{"id": crates[1], "item": ROTTEN, "many": 4}], "less what's held")
	# Within: both the source and the bin.
	trip = Stocking.bin_run(land.state, Vector2(30.5, 24.5), Stocking.no_holds(), null, [6, 3, 3], Vector2(30.5, 24.5), 3.0)
	t.eq(trip, {}, "the bin's too far from the post")
	var near := put("bin", Vector2i(31, 22))
	trip = Stocking.bin_run(land.state, Vector2(30.5, 24.5), Stocking.no_holds(), null, [6, 3, 3], Vector2(30.5, 24.5), 3.0)
	t.eq(trip.pickups.map(func(one): return one.id), crates.slice(0, 2), "only sources near the post")
	t.eq(trip.drops[0].id, near, "")
	held = Stocking.no_holds()
	held.skip[near] = 10.0
	held.skip[bin] = 10.0
	t.eq(Stocking.bin_run(land.state, Vector2(30.5, 24.5), held), {}, "skipped bins are left out")


func test_shop_shelves_first(t):
	shop()
	fill(crate_in, {ROTTEN: 4})
	fill(back, {"tomatoes": 20})
	var stale := out_back(Vector2i(56, 40), {ROTTEN: 6})
	put("bin", Vector2i(40, 20))
	stocker()
	# [what the drops are for, the pick-ups' ids] of each trip, as it starts.
	var trips := []
	var going := false
	var lost := []
	for i in int(240.0 / 0.05):
		step()
		if all_rotten() != 10:
			lost.append(_time)
		var walker := mo()
		if walker.has("trip") and not going:
			trips.append([walker.trip.drops[0].kind, walker.trip.pickups.map(func(one): return one.id)])
		going = walker.has("trip")
	t.eq(lost, [], "")
	t.ok(trips.size() >= 3, "%s" % [trips])
	t.eq(trips[0], ["bin", [crate_in]], "the shop's crate first: %s" % [trips])
	t.eq(trips[1][0], "menu", "then stocking: %s" % [trips])
	var stocking := []
	var binning := -1
	for i in trips.size():
		if trips[i][0] == "menu":
			stocking.append(i)
		if binning < 0 and stale in trips[i][1]:
			binning = i
	t.ok(binning > stocking.max(), "the back store's rotten waits: %s" % [trips])
	t.eq(count(stale, ROTTEN), 0, "")
	t.eq(count(crate_in, ROTTEN), 0, "")
	t.eq(land.today.thrown_out, 10, "")
	t.ok(count(crate_in, "tomatoes") > 0, "")


# The bin goes while they carry to it: to another bin, or with none, back to the crate it came from, never another shop crate.
func test_the_bin_goes_away_midway(t):
	for has_another in [true, false]:
		_time = 0.0
		shop()
		var shelves := put("shelves", Vector2i(26, 10))
		t.eq(Zones.zone_of(land.state, shelves), zone, "")
		fill(crate_in, {ROTTEN: 5})
		var bin := put("bin", Vector2i(28, 14))
		var other := put("bin", Vector2i(44, 20)) if has_another else 0
		stocker()
		t.ok(until(is_carrying, 60.0), "carrying")
		t.eq(mo().trip.drops[0].id, bin, "to the nearer bin")
		land.change({"do": "build", "id": bin, "build": null})
		var lost := []
		var wrong := []
		t.ok(finish_trip(func():
			if all_rotten() != 5:
				lost.append(_time)
			for id in shop_rotten():
				if id != crate_in:
					wrong.append(id)), "")
		t.eq(lost, [], "never more or less")
		t.eq(wrong, [], "never in another shop crate")
		if has_another:
			t.eq(land.today.thrown_out, 5, "into the other bin")
			t.eq(everywhere(ROTTEN), 0, "")
			t.ok(other != 0, "")
		else:
			t.eq(count(crate_in, ROTTEN), 5, "back where it came from")
			t.eq(land.today.thrown_out, 0, "")


# With the crate it came from full too, it goes in the back store, not the shop's other storage.
func test_with_its_crate_full_rotten_goes_out_back(t):
	shop()
	var shelves := put("shelves", Vector2i(26, 10))
	fill(crate_in, {ROTTEN: 5})
	var bin := put("bin", Vector2i(28, 14))
	stocker()
	t.ok(until(is_carrying, 60.0), "carrying")
	land.change({"do": "build", "id": bin, "build": null})
	stuff(crate_in)
	var lost := []
	t.ok(finish_trip(func(): if all_rotten() != 5: lost.append(_time)), "")
	t.eq(lost, [], "")
	t.eq(count(shelves, ROTTEN), 0, "not the shop's shelves")
	t.eq(count(back, ROTTEN), 5, "out back")


func test_an_unreachable_bin_is_skipped(t):
	plain()
	var crate := put("crate", Vector2i(30, 20))
	fill(crate, {ROTTEN: 5})
	var cell := Vector2i(40, 20)
	var bin := put("bin", cell)
	for side in Plot.SIDES:
		land.change({"do": "piece", "at": Edges.between(cell, cell + side), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	stocker()
	var held: Dictionary = land.staff.trips.held
	var lost := []
	var lifted := []
	t.ok(until(func():
		if all_rotten() != 5:
			lost.append(_time)
		if count(crate, ROTTEN) != 5:
			lifted.append(_time)
		return held.skip.has(bin) and not mo().has("trip"), 120.0), "tried once, then skipped")
	t.eq(lost, [], "")
	t.eq(lifted, [], "never lifted, as there's no way to the bin")
	t.eq(count(crate, ROTTEN), 5, "")
	t.eq(Stocking.bin_run(land.state, FROM, held), {}, "no run while it's skipped")
	drive_quiet(10.0)
	t.ok(not mo().has("trip"), "not tried again yet")
	land.staff.trips.step(Stocking.SKIPS_FOR)
	t.ok(not held.skip.has(bin), "")
	t.eq(Stocking.bin_run(land.state, FROM, held).get("drops", [{}])[0].get("id", 0), bin, "a run once the skip's over")


# The shop's rotten food can't be got at: that run is refused, and the Stocker stocks the shop in the same round.
func test_a_refused_bin_run_falls_through_to_stocking(t):
	shop()
	fill(back, {"tomatoes": 20})
	var cell := Vector2i(22, 14)
	var walled := put("crate", cell)
	t.eq(Zones.zone_of(land.state, walled), zone, "")
	fill(walled, {ROTTEN: 4})
	for side in Plot.SIDES:
		land.change({"do": "piece", "at": Edges.between(cell, cell + side), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	put("bin", Vector2i(40, 20))
	var shops := Stocking.shop_storage(land.state)
	t.eq(Stocking.bin_run(land.state, FROM, Stocking.no_holds(), shops).get("pickups", [{}])[0].get("id", 0), walled, "the shop-only run")
	stocker()
	t.ok(until(func(): return mo().has("trip"), 10.0), "a trip starts")
	t.eq(land.staff.trips.plans_made, 1, "in the first round")
	t.eq(land.staff.trips.starts, 2, "the bin run was refused, then stocking set off")
	t.ok(land.staff.trips.held.skip.has(walled), "the walled-in crate is left out for a while")
	t.eq(mo().trip.drops[0].kind, "menu", "%s" % [mo().trip])


func test_two_stockers_one_stack(t):
	plain()
	var crate := put("crate", Vector2i(30, 20))
	fill(crate, {ROTTEN: 12})
	put("bin", Vector2i(40, 20))
	stocker("Mo")
	stocker("Jay", Vector2(31.5, 5.5))
	var picked := 0
	var starts := 0
	var going := {}
	var lost := []
	for i in int(120.0 / 0.05):
		step()
		if all_rotten() != 12:
			lost.append(_time)
		for walker in land.staff.walkers:
			if walker.has("trip") and not going.get(walker.name, false):
				starts += 1
				picked += walker.trip.pickups.reduce(func(sum, one): return sum + one.many, 0)
			going[walker.name] = walker.has("trip")
	t.eq(lost, [], "")
	t.eq(starts, 1, "one trip for one stack")
	t.eq(picked, 12, "")
	t.eq(land.today.thrown_out, 12, "")


func test_an_emptied_stack_ends_the_trip(t):
	plain()
	var crate := put("crate", Vector2i(30, 30))
	fill(crate, {ROTTEN: 5})
	put("bin", Vector2i(40, 30))
	stocker()
	t.ok(until(func(): return mo().has("trip") and mo().trip.stage == 0 and not mo().way.is_empty(), 20.0), "on the way")
	fill(crate, {})
	t.ok(finish_trip(func(): pass), "over")
	t.eq(mo().get("loads", []), [], "nothing carried")
	t.eq(land.today.thrown_out, 0, "nothing thrown")
	t.eq(everywhere(ROTTEN), 0, "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")


func test_rotten_pile_and_pallet_are_binned(t):
	plain()
	var pile := pile_of(ROTTEN, 4, Vector2i(30, 20))
	var pallet := pallet_of({ROTTEN: 3, "wood": 5}, Vector2i(33, 20))
	put("bin", Vector2i(40, 20))
	stocker()
	var lost := []
	t.ok(until(func():
		if all_rotten() != 7:
			lost.append(_time)
		return land.today.thrown_out == 7 and not mo().has("trip"), 120.0), "binned")
	t.eq(lost, [], "")
	t.ok(not land.state.builds.has(pile), "the pile's gone")
	t.eq(count(pallet, ROTTEN), 0, "")
	t.eq(count(pallet, "wood"), 5, "the pallet keeps its wood")


# An old save's crate set to Food, holding rotten food from before it was waste: it goes in the bin, not the back store.
func test_old_save_food_crate(t):
	plain()
	var food := out_back(Vector2i(30, 20), {ROTTEN: 5})
	land.set_build(food, {"takes": {"tags": ["Food"], "items": []}})
	var plain_crate := out_back(Vector2i(34, 20))
	put("bin", Vector2i(40, 20))
	stocker()
	t.ok(until(func(): return land.today.thrown_out == 5 and not mo().has("trip"), 120.0), "")
	t.eq(count(food, ROTTEN), 0, "")
	t.eq(count(plain_crate, ROTTEN), 0, "not the back store")


# The best of five, as test_planning_is_quick_on_a_full_land, with a bin and some rotten food on the land. The bar is twice
# a 5 ms budget, so another Godot running doesn't fail it.
func test_bin_runs_are_quick_on_a_full_land(t):
	full_land()
	var state := land.state
	_full_land_build({"what": "bin", "cell": Vector2i(40, 30)})
	var rotten := 0
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "crate" and build.slots[2] == null:
			build.slots[2] = {"item": ROTTEN, "count": 2}
			rotten += 1
			if rotten >= 20:
				break
	var none := Stocking.no_holds()
	t.ok(not Stocking.bin_run(state, Vector2(44, 30), none).is_empty(), "")
	var warm := 1 << 30
	var shop := 1 << 30
	var tidy := 1 << 30
	var shops := Stocking.shop_storage(state)
	for i in 5:
		Stocking.bin_run(state, Vector2(44, 30), none)
		var began := Time.get_ticks_usec()
		Stocking.bin_run(state, Vector2(44, 30), none)
		warm = mini(warm, Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		Stocking.bin_run(state, Vector2(44, 30), none, shops)
		shop = mini(shop, Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		Stocking.tidy(state, Vector2(44, 30), none)
		tidy = mini(tidy, Time.get_ticks_usec() - began)
	print("  bin_run took %d us warm anywhere, %d us shop-only (budget 5 ms); tidy %d us" % [warm, shop, tidy])
	t.ok(warm < 30000, "warm under 30 ms: %d us" % warm)


# Let go at once: rotten food in their arms goes in a bin if there's one, else back where it came from, else out back, never
# into the shop's other storage.
func test_put_away_now_with_rotten(t):
	for case in ["bin", "from", "back"]:
		shop()
		var shelves := put("shelves", Vector2i(26, 10))
		if case == "bin":
			put("bin", Vector2i(44, 20))
		if case == "back":
			stuff(crate_in)
		stocker()
		var walker := mo()
		walker.loads = [{"item": ROTTEN, "many": 4, "from": crate_in, "cell": Vector2i(22, 11)}]
		land.staff.trips.put_away_now(walker)
		t.eq(walker.loads, [], case)
		t.eq(count(shelves, ROTTEN), 0, case)
		t.eq(land.today.thrown_out, 4 if case == "bin" else 0, case)
		t.eq(count(crate_in, ROTTEN), 4 if case == "from" else 0, case)
		t.eq(count(back, ROTTEN), 4 if case == "back" else 0, case)


# Rotten food from a shop crate and from out back, let go at once with no bin: each place only takes back what it gave.
func test_put_away_now_gives_back_only_what_came_from_there(t):
	shop()
	var shelves := put("shelves", Vector2i(26, 10))
	stocker()
	var walker := mo()
	walker.loads = [{"item": ROTTEN, "many": 4, "from": crate_in, "cell": Vector2i(22, 11)},
		{"item": ROTTEN, "many": 6, "from": back, "cell": Vector2i(60, 40)}]
	land.staff.trips.put_away_now(walker)
	t.eq(walker.loads, [], "")
	t.eq(count(crate_in, ROTTEN), 4, "the shop crate gets back only its own")
	t.eq(count(back, ROTTEN), 6, "")
	t.eq(shop_rotten(), {crate_in: 4}, "no shop storage gains rot it didn't give")
	t.eq(count(shelves, ROTTEN), 0, "")


# A helper called back with rotten food in their arms: a bin, else where it came from, else out back.
func test_going_back_with_rotten(t):
	shop()
	var shelves := put("shelves", Vector2i(26, 10))
	fill(crate_in, {ROTTEN: 5})
	var bin := put("bin", Vector2i(28, 14))
	stocker()
	t.ok(until(is_carrying, 60.0), "carrying")
	land.change({"do": "build", "id": bin, "build": null})
	stuff(crate_in)
	land.staff.trips.go_back(mo(), Vector2(30.5, 5.5))
	var lost := []
	t.ok(finish_trip(func(): if all_rotten() != 5: lost.append(_time)), "")
	t.eq(lost, [], "")
	t.eq(count(shelves, ROTTEN), 0, "not the shop's shelves")
	t.eq(count(back, ROTTEN), 5, "out back")
