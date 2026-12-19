extends "res://tests/stocking_land.gd"

# Counter and prep staff carry a stack in for their own shop when it's quiet, and go back to their post the moment someone
# queues or a dish is wanted.

# Somewhere out of everyone's way.
const AWAY := Vector2(5.5, 30.5)


func sign_selling(item: String, cell := Vector2i(24, 4)) -> int:
	var id := put("sign", cell, {"sells": [item]})
	assert(Zones.zone_of(land.state, id) == zone)
	return id


func kim() -> Dictionary:
	return land.staff.walker_of("Kim")


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].get("slots", []), item)


func loaded(walker: Dictionary) -> int:
	return walker.get("loads", []).reduce(func(sum, one): return sum + one.many, 0)


# How many of the item are in the zone's storage.
func in_zone(item: String, of_zone := zone) -> int:
	return Zones.storage_in(land.state, of_zone).reduce(func(sum, id): return sum + count(id, item), 0)


# Picked up and on the way with it.
func is_carrying(walker: Dictionary) -> bool:
	return walker.has("trip") and walker.trip.stage >= walker.trip.pickups.size() and loaded(walker) > 0


# Going back to the post with one drop on the way.
func is_one_drop(walker: Dictionary) -> bool:
	if not walker.has("trip"):
		return false
	var trip: Dictionary = walker.trip
	return trip.back and trip.drops.size() == 1 and trip.stage == trip.pickups.size()


func step() -> void:
	drive_quiet(0.05)


# Steps until is_there gives true, at most seconds. Gives whether it did.
func until(is_there: Callable, seconds := 60.0) -> bool:
	for i in int(seconds / 0.05):
		if is_there.call():
			return true
		step()
	return is_there.call()


# Whether Kim ever set off on a trip in this long.
func goes_in(seconds: float) -> bool:
	var went := false
	for i in int(seconds / 0.05):
		step()
		went = went or kim().has("trip")
	return went


# A sign short of pumpkins, 40 in a crate out the back, and Kim at the counter. Gives the crate.
func quiet_counter(cell := Vector2i(33, 8)) -> int:
	shop()
	land._spots[SAM] = AWAY
	sign_selling("pumpkins")
	var crate := out_back(cell, {"pumpkins": 40})
	worker("counter", counter)
	return crate


# The shop's crate holds one lot of salad, the fridge is full of it, and there are tomatoes in a crate out the back, further
# from the table than it reaches. Kim at the table. Gives the crate.
func quiet_table(cell := Vector2i(38, 9)) -> int:
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	var crate := out_back(cell, {"tomatoes": 20})
	assert(not crate in Kitchen.cooks_from(land.state, land.state.builds[table]))
	worker("prep", table)
	return crate


func far_from_counter(id: int) -> float:
	return Plot.far_from(Plot.middle_of(land.state.builds[counter]), Plot.area(land.state.builds[id]))


func test_counter_staff_help_in_a_quiet_moment(t):
	var crate := quiet_counter()
	t.ok(absf(far_from_counter(crate) - 10.0) <= 0.5, "10 from the counter: %s" % far_from_counter(crate))
	var walker := kim()
	var spot: Vector2 = walker.at
	var lost := []
	var went := false
	for i in int(60.0 / 0.05):
		step()
		went = went or walker.has("trip")
		if everywhere("pumpkins") != 40:
			lost.append(everywhere("pumpkins"))
	t.ok(went, "they went")
	t.eq(lost, [], "never more or less than 40 anywhere")
	t.eq(in_zone("pumpkins"), 20, "exactly 20 came into the zone")
	t.eq(count(crate, "pumpkins"), 20, "from the crate out the back")
	t.ok(walker.at.distance_to(spot) <= 0.3, "back at the counter: %s, from %s" % [walker.at, spot])
	t.eq(walker.doing, "at_post", "")
	t.ok(not walker.has("trip"), "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held")


func test_helpers_only_go_within_20_tiles(t):
	var crate := quiet_counter(Vector2i(48, 8))
	t.ok(far_from_counter(crate) > Stocking.HELPS_WITHIN, "%s from the counter" % far_from_counter(crate))
	t.ok(not Stocking.plan(land.state, kim().at, Stocking.no_holds()).is_empty(), "a Stocker would fetch it")
	t.ok(not goes_in(60.0), "no trip")
	t.ok(land.staff.trips.plans_made > 0, "they looked")
	t.eq(in_zone("pumpkins"), 0, "")


func test_helpers_carry_one_stack_of_needs_1_and_2(t):
	# Short of pumpkins and wood: one stack of one of them.
	shop()
	land._spots[SAM] = AWAY
	put("sign", Vector2i(24, 4), {"sells": ["pumpkins", "wood"]})
	out_back(Vector2i(33, 8), {"pumpkins": 40, "wood": 40})
	worker("counter", counter)
	t.ok(until(func(): return kim().has("trip"), 5.0), "a trip")
	var trip: Dictionary = kim().trip
	t.eq(trip.pickups.size(), 1, "one pick-up: %s" % [trip.pickups])
	t.ok(trip.pickups[0].many <= Bag.stack_of(trip.pickups[0].item), "one stack: %s" % [trip.pickups])
	t.ok(trip.drops.all(func(drop): return drop.item == trip.pickups[0].item), "of one thing: %s" % [trip.drops])
	# Storage set up for pumpkins, with nobody selling them: only a fill.
	shop()
	land._spots[SAM] = AWAY
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["pumpkins"]}})
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	var fill_trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.ok(not fill_trip.is_empty() and fill_trip.drops.all(func(drop): return drop.kind == "fill"), "a Stocker would fill it: %s" % [fill_trip])
	worker("counter", counter)
	t.ok(not goes_in(30.0), "no trip")
	t.ok(land.staff.trips.plans_made > 0, "they looked")


func test_helpers_only_help_their_own_zone(t):
	shop()
	land._spots[SAM] = AWAY
	var other_sign := put("sign", Vector2i(44, 4), {"sells": ["pumpkins"]})
	var other := Zones.zone_of(land.state, other_sign)
	t.ok(other != 0 and other != zone, "another shop: zone %d" % other)
	var theirs := put("crate", Vector2i(44, 7))
	t.eq(Zones.zone_of(land.state, theirs), other, "")
	var crate := out_back(Vector2i(34, 8), {"pumpkins": 40})
	t.ok(far_from_counter(crate) <= Stocking.HELPS_WITHIN, "")
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.eq(trip.get("zone", 0), other, "a Stocker would take it to the other shop")
	worker("counter", counter)
	t.ok(not goes_in(30.0), "no trip")
	t.ok(land.staff.trips.plans_made > 0, "they looked")
	t.eq(in_zone("pumpkins", other), 0, "")


# A hungry driver out of their car, held out of the queue: traffic isn't stepped while they're held, and the counter has
# nobody waiting. Gives them, to put back in land.traffic.shoppers.
func held_shopper() -> Dictionary:
	var before := land.traffic.shoppers.size()
	land.traffic.add_hungry(["garden_salad"])
	for i in 4000:
		if land.traffic.shoppers.size() > before:
			break
		land.traffic.step(0.05)
	var shopper: Dictionary = land.traffic.shoppers[-1]
	land.traffic.shoppers.erase(shopper)
	# As the queues would, with nobody in this one.
	land.set_build(counter, {"waiting": 0})
	return shopper


func test_helpers_go_back_when_someone_queues(t):
	# Still on the way to the goods.
	shop()
	land._spots[SAM] = AWAY
	sign_selling("pumpkins")
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	var shopper := held_shopper()
	var walker := worker("counter", counter)
	t.ok(until(func(): return walker.has("trip") and walker.trip.stage == 0 and not walker.way.is_empty(), 5.0), "on the way to the goods")
	land.traffic.shoppers.append(shopper)
	var over := false
	var lost := []
	for i in 20:
		drive_staff(0.05)
		if everywhere("pumpkins") != 40:
			lost.append(everywhere("pumpkins"))
		if not walker.has("trip"):
			over = true
			break
	t.ok(over, "within 1 s the trip's over")
	t.eq(lost, [], "never more or less than 40 anywhere")
	t.ok(land.state.builds[counter].get("waiting", 0) > 0, "someone's queueing")
	t.eq(land.staff.trips.went_back, 1, "")
	t.eq(walker.get("loads", []), [], "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held")
	t.eq(everywhere("pumpkins"), 40, "")
	# With goods in their arms.
	shop()
	land._spots[SAM] = AWAY
	sign_selling("pumpkins")
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	shopper = held_shopper()
	walker = worker("counter", counter)
	var spot: Vector2 = walker.at
	# Carrying, with the shop's crate on the way back to the counter.
	var on_the_way := func():
		var middle := Plot.middle_of(land.state.builds[crate_in])
		return is_carrying(walker) and walker.at.distance_to(middle) + middle.distance_to(spot) <= walker.at.distance_to(spot) + Staff.DETOUR - 0.5
	t.ok(until(on_the_way, 20.0), "carrying, with the shop's crate on the way")
	land.traffic.shoppers.append(shopper)
	lost = []
	var turned := false
	for i in 20:
		drive_staff(0.05)
		if everywhere("pumpkins") != 40:
			lost.append(everywhere("pumpkins"))
		if is_one_drop(walker):
			turned = true
			break
	t.ok(turned, "within 1 s it's the one drop on the way")
	t.eq(walker.get("trip", {}).get("drops", [{}])[0].get("id", 0), crate_in, "into the shop's crate on the way")
	t.ok(land.state.builds[counter].get("waiting", 0) > 0, "with the customer still queued")
	var there := false
	for i in int(30.0 / 0.05):
		drive_staff(0.05)
		if everywhere("pumpkins") != 40:
			lost.append(everywhere("pumpkins"))
		if not walker.has("trip") and walker.at.distance_to(spot) <= 0.3:
			there = true
			break
	t.ok(there, "back at the counter: %s" % walker.at)
	t.eq(land.staff.trips.went_back, 1, "once")
	t.eq(lost, [], "never more or less than 40 anywhere")
	t.eq(walker.get("loads", []), [], "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held")


# The counter's own worker out helping is called back the moment someone's out of their car, but the shopper can order
# before they're back: the counter's served, so the bell doesn't ring for us. Once they're let go or on another job, it
# rings as before. The shopper's put at the front of the queue, so they always order while Kim's away.
func test_no_bell_while_the_counter_worker_is_out_helping(t):
	for how in ["out helping", "let go", "a new job"]:
		shop()
		land._spots[SAM] = AWAY
		sign_selling("pumpkins")
		out_back(Vector2i(38, 8), {"pumpkins": 40})
		land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
		var shopper := held_shopper()
		var walker := worker("counter", counter)
		var spot: Vector2 = walker.at
		t.ok(until(func(): return walker.has("trip") and walker.at.distance_to(spot) >= 12.0, 30.0), "%s: far off on a help trip" % how)
		if how == "let go":
			t.eq(land.request(SAM, "let_go", {"name": "Kim"}), "", "")
		elif how == "a new job":
			t.eq(land.request(SAM, "staff_set", {"name": "Kim", "fields": {"job": "stocker"}}), "", "")
		land.take_changes()
		# Right at the front of the queue, so they order at once, while Kim's still far off.
		t.eq([shopper.get("counter", 0), shopper.doing], [counter, "to_queue"], "%s: on the way to the counter" % how)
		var front := Vector2i(Dishes.queue_spots(land.state, land.state.builds[counter])[0].floor())
		shopper.at = Vector2(front) + Vector2.ONE * 0.5
		shopper.goal = front
		shopper.way = []
		land.traffic.shoppers.append(shopper)
		var was_behind: Variant = null
		for i in int(20.0 / 0.05):
			drive_staff(0.05)
			if was_behind == null and land.state.builds[counter].get("ticket") != null:
				was_behind = Dishes.is_behind(land.state, land.state.builds[counter], walker.at)
		t.eq(was_behind, false, "%s: the shopper ordered before they were back" % how)
		t.eq(land._changes.any(func(one): return one.do == "bell"), how != "out helping", "%s: the bell" % how)

func test_ingredients_called_back_stay_in_reach(t):
	var crate := quiet_table(Vector2i(38, 13))
	# The shop's crate 40 from the table, too far for it to reach.
	var far := put("crate", Vector2i(61, 9))
	t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": Vector2i(61, 9), "to": Vector2i(61, 9), "is_on": true}), "", "painted in")
	t.eq(Zones.zone_of(land.state, far), zone, "")
	t.ok(not far in Stocking.reach(land.state, zone), "out of reach")
	var walker := kim()
	t.ok(until(func(): return is_carrying(walker), 30.0), "carrying")
	t.eq(walker.loads[0].item, "tomatoes", "")
	t.eq(walker.loads[0].from, crate, "")
	# The shop's crate in reach takes nothing they have now, and they're out past the far crate, so it's on their way.
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	walker.at = Vector2(70.5, 9.5)
	land.set_build(fridge, {"slots": Bag.empty(Things.BUILDS.fridge.slots)})
	t.ok(Staff.wanted_dish(land, "Kim", land.state.builds[table]) != "", "a dish is wanted")
	walker.plan_in = 0.0
	step()
	t.eq(land.staff.trips.went_back, 1, "called back")
	t.ok(is_one_drop(walker), "one drop: %s" % [walker.get("trip")])
	t.eq(walker.trip.drops[0].id, crate, "back where they came from")
	var lost := []
	for i in int(60.0 / 0.05):
		step()
		if everywhere("tomatoes") != 21:
			lost.append(everywhere("tomatoes"))
		if not walker.has("trip"):
			break
	t.eq(lost, [], "never more or less than 21 anywhere")
	t.eq(count(far, "tomatoes"), 0, "nothing in the far crate")
	t.eq(count(crate, "tomatoes"), 20, "")


func test_prep_staff_go_back_when_a_dish_is_wanted(t):
	var crate := quiet_table()
	var walker := kim()
	t.ok(until(func(): return walker.has("trip"), 5.0), "off to help")
	t.eq(walker.trip.pickups[0].id, crate, "")
	land.set_build(fridge, {"slots": Bag.empty(Things.BUILDS.fridge.slots)})
	t.ok(Staff.wanted_dish(land, "Kim", land.state.builds[table]) != "", "a dish is wanted")
	t.ok(until(func(): return land.staff.trips.went_back > 0, 2.5), "within 2.5 s")
	t.ok(not walker.has("trip") or is_one_drop(walker), "the trip's over or the one drop: %s" % [walker.get("trip")])
	t.ok(until(func(): return land.state.get("prepping", {}).has("Kim"), 30.0), "and they make it")
	t.eq(land.staff.trips.went_back, 1, "")
	t.eq(everywhere("tomatoes"), 21, "")


func test_counter_staff_dont_help_with_a_plate_in_hand(t):
	quiet_counter()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 4}, null, null, null]})
	var walker := kim()
	walker.merge({"carries": "garden_salad", "from": fridge, "is_old": false}, true)
	step()
	t.ok(not walker.has("trip"), "no trip")
	t.eq(land.staff.trips.plans_made, 0, "not even a look")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "the plate's back")
	t.ok(goes_in(2.0), "and then they help")


func test_helpers_dont_tidy(t):
	shop()
	land._spots[SAM] = AWAY
	land.set_build(crate_in, {"takes": {"tags": ["Food"], "items": []}})
	fill(crate_in, {"wood": 10})
	t.eq(Storing.strays(land.state.builds[crate_in]), ["wood"], "marked goods")
	out_back(Vector2i(33, 8))
	worker("counter", counter)
	t.ok(not goes_in(30.0), "no trip")
	t.ok(land.staff.trips.plans_made > 0, "they looked")
	t.eq(count(crate_in, "wood"), 10, "")


func test_a_helper_never_takes_what_a_stocker_holds(t):
	shop()
	land._spots[SAM] = AWAY
	sign_selling("pumpkins")
	var other_sign := put("sign", Vector2i(44, 4), {"sells": ["pumpkins"]})
	var other := Zones.zone_of(land.state, other_sign)
	var theirs := put("crate", Vector2i(44, 7))
	t.ok(other != zone and Zones.zone_of(land.state, theirs) == other, "")
	var crate := out_back(Vector2i(33, 8), {"pumpkins": 20})
	# A Stocker far off, on their way to take all 20 to the other shop.
	stocker("Mo", Vector2(70.5, 40.5))
	var mo := land.staff.walker_of("Mo")
	land.staff.trips.start(mo, {"zone": other, "pickups": [{"id": crate, "item": "pumpkins", "many": 20}], "drops": [{"id": theirs, "item": "pumpkins", "many": 20, "kind": "sign"}]})
	t.ok(mo.has("trip"), "")
	var walker := worker("counter", counter)
	t.ok(not Stocking.help(land.state, zone, Plot.middle_of(land.state.builds[counter]), walker.at, Stocking.no_holds()).is_empty(), "they'd fetch them if they weren't held")
	t.ok(not goes_in(2.5), "no trip")
	t.ok(land.staff.trips.plans_made > 0, "they looked")
	t.eq(loaded(mo), 0, "the Stocker hasn't got there yet")


func test_helping_is_quick_on_a_full_land(t):
	full_land()
	var state := land.state
	var post: int = Zones.serving_in(state, 1)[0]
	var walker := worker("counter", post)
	var middle := Plot.middle_of(state.builds[post])
	var none := Stocking.no_holds()
	t.ok(not Stocking.help(state, 1, middle, walker.at, none).is_empty(), "")
	# The best of five, so a busy PC doesn't fail it: it's the code being timed. The bar is twice the spec's
	# 5 ms budget, so another Godot running doesn't fail it; the time printed beside the budget shows a slow-down.
	var warm := 1 << 30
	for i in 5:
		var began := Time.get_ticks_usec()
		Stocking.help(state, 1, middle, walker.at, none)
		warm = mini(warm, Time.get_ticks_usec() - began)
	print("  help took %d us warm (budget 5 ms)" % warm)
	t.ok(warm < 10000, "warm under 10 ms: %d us" % warm)


# A crate of the shop's, painted into it wherever it is. Gives it.
func shop_crate(cell: Vector2i) -> int:
	var id := put("crate", cell)
	if Zones.zone_of(land.state, id) != zone:
		var why := land.request(SAM, "zone_paint", {"id": zone, "from": cell, "to": cell, "is_on": true})
		assert(why == "", why)
	assert(Zones.zone_of(land.state, id) == zone)
	return id


func test_helpers_only_carry_to_within_20_tiles(t):
	shop()
	land._spots[SAM] = AWAY
	sign_selling("pumpkins")
	# The only storage of the shop's that takes pumpkins is 25 from the counter.
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	var far := shop_crate(Vector2i(49, 8))
	t.ok(far_from_counter(far) > Stocking.HELPS_WITHIN, "%s from the counter" % far_from_counter(far))
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.ok(trip.get("drops", []).any(func(drop): return drop.id == far), "a Stocker would take them there: %s" % [trip])
	worker("counter", counter)
	t.ok(not goes_in(30.0), "no trip")
	t.ok(land.staff.trips.plans_made > 0, "they looked")


func test_a_helper_called_back_from_the_farthest_drop_off_is_soon_back(t):
	shop()
	land._spots[SAM] = AWAY
	sign_selling("pumpkins")
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	# The goods on one side of the counter, nearly 20 off, and the only place for them nearly 20 off the other way.
	var far := shop_crate(Vector2i(42, 8))
	var crate := out_back(Vector2i(4, 8), {"pumpkins": 40})
	t.ok(far_from_counter(far) <= Stocking.HELPS_WITHIN and far_from_counter(crate) <= Stocking.HELPS_WITHIN, "")
	var walker := worker("counter", counter)
	var spot: Vector2 = walker.at
	var at_far := func(): return is_carrying(walker) and walker.at.distance_to(Plot.middle_of(land.state.builds[far])) <= 1.5
	t.ok(until(at_far, 60.0), "carrying, at the drop-off")
	land.set_build(counter, {"ticket": {"id": 1, "dish": "garden_salad"}})
	var took := 0.0
	var lost := []
	while took < 30.0 and (walker.has("trip") or walker.at.distance_to(spot) > 0.3):
		step()
		took += 0.05
		if everywhere("pumpkins") != 40:
			lost.append(everywhere("pumpkins"))
	var most := (Stocking.HELPS_WITHIN + 2.0) / Staff.WALK
	print("  back at the counter %.1f s after the call, at most %.1f" % [took, most])
	t.ok(took <= most, "back at the counter in %.1f s, at most %.1f" % [took, most])
	t.eq(land.staff.trips.went_back, 1, "")
	t.eq(lost, [], "never more or less than 40 anywhere")
	t.eq(count(far, "pumpkins"), 20, "dropped where they were")


# Kim, a prep helper, called back with 20 tomatoes. Out back on the way there's a crate with room for 5, past it a crate of
# the shop's that the table can't reach, and the shop's crate the table reaches now takes only wood. Gives [the crate they
# came from, the one on the way, the shop's far crate], once the 5 are in.
func partly_dropped(t) -> Array:
	var crate := quiet_table(Vector2i(38, 13))
	var far := shop_crate(Vector2i(57, 12))
	t.ok(not far in Stocking.reach(land.state, zone), "out of reach")
	var walker := kim()
	t.ok(until(func(): return is_carrying(walker), 30.0), "carrying")
	t.eq(walker.loads[0].from, crate, "")
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	var on_way := out_back(Vector2i(35, 12), {"tomatoes": 15, "wood": 60})
	land.set_build(fridge, {"slots": Bag.empty(Things.BUILDS.fridge.slots)})
	walker.plan_in = 0.0
	step()
	t.eq(land.staff.trips.went_back, 1, "called back")
	t.ok(is_one_drop(walker), "one drop: %s" % [walker.get("trip")])
	t.eq(walker.trip.drops[0].id, on_way, "into the crate on the way")
	t.ok(until(func(): return count(on_way, "tomatoes") == 20, 10.0), "5 in")
	t.eq(loaded(walker), 15, "15 left")
	t.eq(Trips._kind_of(walker.trip, "tomatoes"), "menu", "still for the kitchen")
	return [crate, on_way, far]


func test_ingredients_called_back_stay_in_reach_after_a_partial_drop(t):
	var ids := partly_dropped(t)
	var lost := []
	for i in int(60.0 / 0.05):
		step()
		if everywhere("tomatoes") != 36:
			lost.append(everywhere("tomatoes"))
		if not kim().has("trip"):
			break
	t.eq(lost, [], "never more or less than 36 anywhere")
	t.eq(count(ids[2], "tomatoes"), 0, "nothing in the far crate")
	t.eq(count(ids[0], "tomatoes"), 15, "the rest back where they came from")
	# And the same when they're let go with them.
	ids = partly_dropped(t)
	t.eq(land.staff.let_go(SAM, "Kim"), "", "")
	for i in 4:
		step()
	t.eq(everywhere("tomatoes"), 36, "")
	t.eq(count(ids[2], "tomatoes"), 0, "nothing in the far crate")


func test_prep_staff_help_after_the_last_meal_and_arent_called_back(t):
	var crate := quiet_table()
	land.state.hour = Staff.MAKES_UNTIL + 0.5
	land.state.staff["Kim"].start = 12
	land.state.staff["Kim"].end = 20
	land.set_build(fridge, {"slots": Bag.empty(Things.BUILDS.fridge.slots)})
	t.ok(Staff.wanted_dish(land, "Kim", land.state.builds[table]) != "", "a dish is low")
	var walker := kim()
	t.ok(until(func(): return walker.has("trip"), 5.0), "they help")
	t.eq(walker.trip.pickups[0].id, crate, "")
	t.ok(until(func(): return not walker.has("trip"), 60.0), "the trip ends")
	t.eq(land.staff.trips.went_back, 0, "never called back")
	t.ok(not land.state.get("prepping", {}).has("Kim"), "and nothing made")
