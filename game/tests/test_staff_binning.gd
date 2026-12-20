extends "res://tests/stocking_land.gd"

# Counter and prep staff take rotten food near their post to a bin near it when it's quiet, and go back the moment they're
# wanted. A plate staff can't put back goes in another fridge, or goes rotten and is counted once.

const ROTTEN := "rotten_food"
# Somewhere out of everyone's way.
const AWAY := Vector2(5.5, 30.5)
const SALAD := "garden_salad"


func kim() -> Dictionary:
	return land.staff.walker_of("Kim")


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].get("slots", []), item)


func loaded(walker: Dictionary) -> int:
	return walker.get("loads", []).reduce(func(sum, one): return sum + one.many, 0)


func is_carrying(walker: Dictionary) -> bool:
	return walker.has("trip") and walker.trip.stage >= walker.trip.pickups.size() and loaded(walker) > 0


func step() -> void:
	drive_quiet(0.05)


func until(is_there: Callable, seconds := 60.0) -> bool:
	for i in int(seconds / 0.05):
		if is_there.call():
			return true
		step()
	return is_there.call()


func far_from(post: int, id: int) -> float:
	return Plot.far_from(Plot.middle_of(land.state.builds[post]), Plot.area(land.state.builds[id]))


# Rotten food in storage, on the ground and in arms, plus what's gone in a bin.
func all_rotten() -> int:
	return everywhere(ROTTEN) + land.today.thrown_out


# Every storage holding rotten food that's in a shop zone.
func shop_rotten() -> Dictionary:
	var out := {}
	for id in land.state.builds:
		if Zones.zone_of(land.state, id) != 0 and count(id, ROTTEN) > 0:
			out[id] = count(id, ROTTEN)
	return out


# Fills every empty slot with wood.
func stuff(id: int) -> void:
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	for i in slots.size():
		if slots[i] == null:
			slots[i] = {"item": "wood", "count": Bag.stack_of("wood")}
	land.set_build(id, {"slots": slots})


# How many rotten food is in each pile of it.
func rotten_piles(in_state := {}) -> Array:
	var state: Dictionary = land.state if in_state.is_empty() else in_state
	return state.builds.values().filter(func(build): return build.what == "pile" and build.slots[0] != null \
		and build.slots[0].item == ROTTEN).map(func(pile): return pile.slots[0].count)


# Every dish of this anywhere: in fridges and in staff's hands.
func plates(dish := SALAD) -> int:
	var total := everywhere(dish)
	for walker in land.staff.walkers:
		if walker.get("carries", "") == dish:
			total += 1
	return total


func test_counter_staff_bin_when_quiet(t):
	for job in ["counter", "prep"]:
		shop()
		land._spots[SAM] = AWAY
		var crate := out_back(Vector2i(33, 8), {ROTTEN: 5})
		var bin := put("bin", Vector2i(30, 13))
		var post := counter if job == "counter" else table
		t.ok(far_from(post, crate) <= Stocking.HELPS_WITHIN and far_from(post, bin) <= Stocking.HELPS_WITHIN, "%s: both near" % job)
		var walker := worker(job, post)
		var spot: Vector2 = walker.at
		var went := false
		var lost := []
		for i in int(60.0 / 0.05):
			step()
			went = went or walker.has("trip")
			if all_rotten() != 5:
				lost.append(all_rotten())
		t.ok(went, "%s: they went" % job)
		t.eq(lost, [], "%s: never more or less than 5" % job)
		t.eq(count(crate, ROTTEN), 0, "%s: none left in the crate" % job)
		t.eq(land.today.thrown_out, 5, "%s: in the bin" % job)
		t.ok(not walker.has("trip"), "%s" % job)
		t.ok(walker.at.distance_to(spot) <= 1.5, "%s: back at their post: %s, from %s" % [job, walker.at, spot])
		t.eq(land.staff.trips.held, Stocking.no_holds(), "%s: nothing held" % job)


func test_a_far_bin_is_not_used_by_helpers(t):
	shop()
	land._spots[SAM] = AWAY
	var crate := out_back(Vector2i(33, 8), {ROTTEN: 5})
	var bin := put("bin", Vector2i(66, 9))
	t.ok(far_from(counter, crate) <= Stocking.HELPS_WITHIN, "")
	t.ok(far_from(counter, bin) >= 40.0, "%s from the counter" % far_from(counter, bin))
	worker("counter", counter)
	t.ok(not Stocking.bin_run(land.state, kim().at, Stocking.no_holds()).is_empty(), "a Stocker would bin it")
	var went := false
	for i in int(30.0 / 0.05):
		step()
		went = went or kim().has("trip")
	t.ok(not went, "no trip")
	t.ok(land.staff.trips.plans_made > 0, "they looked")
	t.eq(count(crate, ROTTEN), 5, "")
	t.eq(land.today.thrown_out, 0, "")


# Called back with rotten food in their arms: into the bin on the way back, or with the bin gone, back where it came from.
# Never into the shop's crate, empty and near as it is.
func test_they_come_back_for_a_customer(t):
	for has_bin in [true, false]:
		shop()
		land._spots[SAM] = AWAY
		var crate := out_back(Vector2i(38, 8), {ROTTEN: 5})
		# On the way back to the counter.
		var bin := put("bin", Vector2i(31, 9))
		var walker := worker("counter", counter)
		var spot: Vector2 = walker.at
		t.ok(until(func(): return is_carrying(walker), 30.0), "%s: carrying" % has_bin)
		if not has_bin:
			land.change({"do": "build", "id": bin, "build": null})
		# A driver queues.
		land.set_build(counter, {"waiting": 1})
		var lost := []
		var wrong := []
		var there := false
		for i in int(30.0 / 0.05):
			step()
			if all_rotten() != 5:
				lost.append(all_rotten())
			if not shop_rotten().is_empty():
				wrong.append(shop_rotten())
			if not walker.has("trip") and walker.at.distance_to(spot) <= 0.3:
				there = true
				break
		t.eq(land.staff.trips.went_back, 1, "%s: called back" % has_bin)
		t.ok(there, "%s: back at the counter: %s" % [has_bin, walker.at])
		t.eq(lost, [], "%s: never more or less than 5" % has_bin)
		t.eq(wrong, [], "%s: never in a shop's storage" % has_bin)
		t.eq(land.today.thrown_out, 5 if has_bin else 0, "%s: in the bin" % has_bin)
		t.eq(count(crate, ROTTEN), 0 if has_bin else 5, "%s: or back where it came from" % has_bin)
		t.eq(land.staff.trips.held, Stocking.no_holds(), "%s: nothing held" % has_bin)


# Kim at the counter with a plate from the fridge that's no longer wanted there.
func holding_a_plate() -> Dictionary:
	var walker := worker("counter", counter)
	walker.merge({"carries": SALAD, "from": fridge, "is_old": false, "dish": SALAD, "counter": counter}, true)
	return walker


func test_a_plate_with_no_fridge_goes_to_another(t):
	# Its fridge is gone: into the counter's other fridge.
	shop()
	land._spots[SAM] = AWAY
	var other := put("fridge", Vector2i(26, 12))
	t.ok(other in Kitchen.fridges_for_counter(land.state, land.state.builds[counter]), "the counter's")
	var walker := holding_a_plate()
	land.change({"do": "build", "id": fridge, "build": null})
	step()
	t.eq(walker.carries, "", "")
	t.eq(count(other, SALAD), 1, "in the counter's other fridge")
	t.eq([land.today.rotted, everywhere(ROTTEN)], [0, 0], "nothing rotten")
	# Its fridge and the counter's other are set for Produce only, and its fridge is full: into a fridge out the back that
	# takes it.
	shop()
	land._spots[SAM] = AWAY
	other = put("fridge", Vector2i(26, 12))
	var far := put("fridge", Vector2i(60, 30))
	t.ok(not far in Kitchen.fridges_for_counter(land.state, land.state.builds[counter]), "not the counter's")
	for id in [fridge, other]:
		land.set_build(id, {"takes": {"tags": ["Produce"], "items": []}})
	fill(other, {"tomatoes": 1})
	walker = holding_a_plate()
	step()
	t.eq(walker.carries, "", "")
	t.eq([count(fridge, SALAD), count(other, SALAD), count(far, SALAD)], [0, 0, 1], "in the fridge that takes it")
	t.eq([land.today.rotted, everywhere(ROTTEN)], [0, 0], "nothing rotten")
	# The same with its fridge full of salad.
	shop()
	land._spots[SAM] = AWAY
	other = put("fridge", Vector2i(26, 12))
	fill(fridge, {SALAD: 8 * Bag.stack_of(SALAD)})
	walker = holding_a_plate()
	step()
	t.eq([count(fridge, SALAD), count(other, SALAD)], [8 * Bag.stack_of(SALAD), 1], "full: into the other")


func test_a_plate_with_no_fridge_at_all_rots(t):
	shop()
	land._spots[SAM] = AWAY
	var walker := holding_a_plate()
	land.change({"do": "build", "id": fridge, "build": null})
	t.ok(not land.state.builds.values().any(func(build): return build.what == "fridge"), "no fridge on the land")
	step()
	t.eq(walker.carries, "", "")
	t.eq(everywhere(ROTTEN), 1, "1 rotten food, stored or piled")
	t.eq(land.today.rotted, 1, "counted")
	t.eq(shop_rotten(), {}, "not in the shop's storage")
	t.eq(count(back, ROTTEN), 1, "in the crate out the back")
	drive_quiet(5.0)
	t.eq([everywhere(ROTTEN), land.today.rotted], [1, 1], "once")
	# Only the shop's storage has room: on a pile beside them.
	shop()
	land._spots[SAM] = AWAY
	stuff(back)
	walker = holding_a_plate()
	land.change({"do": "build", "id": fridge, "build": null})
	step()
	t.eq([everywhere(ROTTEN), land.today.rotted], [1, 1], "")
	t.eq(shop_rotten(), {}, "not in the shop's storage")
	t.eq(rotten_piles(), [1], "a pile of it")
	# Going home with it is the same.
	shop()
	land._spots[SAM] = AWAY
	walker = holding_a_plate()
	land.change({"do": "build", "id": fridge, "build": null})
	land.state.hour = 17.0
	step()
	t.eq([walker.carries, everywhere(ROTTEN), land.today.rotted], ["", 1, 1], "")


func test_bedtime_counts_a_lost_plate_once(t):
	shop()
	land._spots[SAM] = AWAY
	var walker := holding_a_plate()
	land.change({"do": "build", "id": fridge, "build": null})
	land.take_changes()
	land.end_day()
	var report: Dictionary = land.take_changes().filter(func(one): return one.do == "morning").back().report
	t.eq(report.rotted, 1, "counted once")
	t.eq(everywhere(ROTTEN), 1, "1 rotten food, stored or piled")
	t.eq(shop_rotten(), {}, "not in the shop's storage")
	t.eq(walker.carries, "", "")


func test_job_change_keeps_the_plate(t):
	shop()
	land._spots[SAM] = AWAY
	land.set_build(fridge, {"slots": [{"item": SALAD, "count": 1}, null, null, null, null, null, null, null]})
	var other := put("fridge", Vector2i(26, 12))
	var walker := worker("counter", counter)
	land.set_build(counter, {"ticket": {"id": 1, "dish": SALAD}})
	t.ok(until(func(): return walker.carries == SALAD, 30.0), "fetched it")
	t.eq(walker.get("counter", 0), counter, "for this counter")
	# Its fridge goes, and they're moved to the prep table.
	land.change({"do": "build", "id": fridge, "build": null})
	t.eq(land.request(SAM, "staff_set", {"name": "Kim", "fields": {"job": "prep", "post": table}}), "", "")
	t.ok(until(func(): return walker.carries == "", 5.0), "put down")
	t.eq(count(other, SALAD), 1, "in the counter's other fridge")
	t.eq(plates(), 1, "")
	t.eq([land.today.rotted, everywhere(ROTTEN)], [0, 0], "nothing rotten")


# Called back just after the pick-up, with the only bin on the far side of their post: back where it came from, not the long
# way round by the bin, and soon back at the counter.
func test_a_called_back_helper_skips_a_bin_out_of_the_way(t):
	shop()
	land._spots[SAM] = AWAY
	var crate := out_back(Vector2i(33, 8), {ROTTEN: 5})
	var bin := put("bin", Vector2i(13, 12))
	t.ok(far_from(counter, crate) <= Stocking.HELPS_WITHIN and far_from(counter, bin) <= Stocking.HELPS_WITHIN, "both near")
	var walker := worker("counter", counter)
	var spot: Vector2 = walker.at
	t.ok(until(func(): return is_carrying(walker), 30.0), "carrying")
	var middle := Plot.middle_of(land.state.builds[bin])
	t.ok(walker.at.distance_to(middle) + middle.distance_to(spot) - walker.at.distance_to(spot) > Staff.DETOUR, "the bin's out of the way")
	var most: float = (walker.at.distance_to(spot) + Staff.DETOUR) / Staff.WALK + 2.0
	land.set_build(counter, {"waiting": 1})
	var took := 0.0
	var lost := []
	while took < 30.0 and (walker.has("trip") or walker.at.distance_to(spot) > 0.3):
		step()
		took += 0.05
		if all_rotten() != 5:
			lost.append(all_rotten())
	print("  back at the counter %.1f s after the call, at most %.1f" % [took, most])
	t.ok(took <= most, "back in %.1f s, at most %.1f" % [took, most])
	t.eq(land.staff.trips.went_back, 1, "")
	t.eq(lost, [], "never more or less than 5")
	t.eq(count(crate, ROTTEN), 5, "back where it came from")
	t.eq(land.today.thrown_out, 0, "")


# A save while a plate's in their hands: in the saved fridge, or with no fridge, rotten food on a pile.
func test_a_save_keeps_the_plate(t):
	shop()
	land._spots[SAM] = AWAY
	var walker := holding_a_plate()
	var saved: Dictionary = land.saved().state
	t.eq(Bag.count(saved.builds[fridge].slots, SALAD), 1, "in the saved fridge")
	t.eq(walker.carries, SALAD, "still in their hands here")
	t.eq(Bag.count(land.state.builds[fridge].slots, SALAD), 0, "and not in the live fridge")
	land.change({"do": "build", "id": fridge, "build": null})
	saved = land.saved().state
	t.eq([everywhere(SALAD, saved), everywhere(ROTTEN, saved)], [0, 1], "rotten food in the save")
	t.eq(rotten_piles(saved), [1], "on a pile")


# The storage panel tells its row whether it's in a shop's zone, so only the back store's marks shout.
func test_the_panel_knows_a_shop_crate(t):
	shop()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var in_shop := StoragePanel.new(crate_in)
	var out_back := StoragePanel.new(back)
	var flags := [in_shop._slots.in_shop, out_back._slots.in_shop]
	in_shop.free()
	out_back.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	t.eq(flags, [true, false], "a shop's crate, and one out the back")


# Someone away overnight: their lettuces go to a crate or a pile, never into an unset kitchen fridge, which would crowd out prep.
func test_the_absent_dont_fill_fridges(t):
	shop()
	t.eq(land.state.builds[fridge].get("takes"), null, "the fridge is unset")
	var bar: Array = Bag.empty(Things.BAR)
	bar[0] = {"item": "lettuces", "count": 6}
	land.set_person(SAM, {"bar": bar})
	land.go_away(SAM)
	land._look_after_the_absent()
	t.eq(count(fridge, "lettuces"), 0, "none in the fridge")
	t.eq(everywhere("lettuces"), 6, "all of them kept somewhere")
	t.eq(count(crate_in, "lettuces") + count(back, "lettuces"), 6, "in the crates")


# A plate in their hands at a save goes to the counter's other fridge before any far one, and a lost one counts as rotten.
func test_a_save_tries_the_counters_fridges(t):
	shop()
	land._spots[SAM] = AWAY
	var other := put("fridge", Vector2i(26, 12))
	t.ok(other in Kitchen.fridges_for_counter(land.state, land.state.builds[counter]), "the counter's")
	# A far fridge nearer to them than the counter's other one.
	var near := put("fridge", Vector2i(5, 31))
	t.ok(not near in Kitchen.fridges_for_counter(land.state, land.state.builds[counter]), "not the counter's")
	var walker := holding_a_plate()
	walker.at = Vector2(5.5, 30.5)
	land.change({"do": "build", "id": fridge, "build": null})
	var saved: Dictionary = land.saved()
	t.eq([Bag.count(saved.state.builds[other].slots, SALAD), Bag.count(saved.state.builds[near].slots, SALAD)], [1, 0], "the counter's fridge first")
	t.eq(saved.today.get("rotted", 0), 0, "none rotten")
	land.change({"do": "build", "id": other, "build": null})
	land.change({"do": "build", "id": near, "build": null})
	saved = land.saved()
	t.eq([everywhere(ROTTEN, saved.state), saved.today.get("rotted", 0), land.today.get("rotted", 0)], [1, 1, 0], "rotten in the save's day, not the live one")
