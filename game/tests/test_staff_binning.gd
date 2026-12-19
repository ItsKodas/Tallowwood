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
		var bin := put("bin", Vector2i(40, 13))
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
	drive_quiet(5.0)
	t.eq([everywhere(ROTTEN), land.today.rotted], [1, 1], "once")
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
