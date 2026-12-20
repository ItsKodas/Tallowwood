extends "res://tests/stocking_land.gd"

# Whatever's needed: serves anyone waiting at a till in their zone that nobody's serving, then restocks, then preps.

# These keep to the clock, so they run on their own at the end of a full run.
const RUN_ALONE := ["test_four_hands_step_quickly_on_a_full_land", "test_a_cold_step_does_one_slow_look"]
const AWAY := Vector2(5.5, 30.5)


func drive(seconds: float) -> void:
	drive_staff(seconds)


# The shop's counter also sells wood, 20 of it in the shop's crate, with Sam far off.
func wood_counter() -> void:
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.else_roll = 0.9


func buyer(many := 4) -> Dictionary:
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = many
	return car


func salads() -> void:
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})


func on(till: int) -> Array:
	return land.staff.walkers.filter(func(one): return one.get("till", 0) == till)


func wall(one: Vector2i, other: Vector2i) -> void:
	land.change({"do": "piece", "at": Edges.between(one, other), "piece": {"what": "stone_wall", "drew": SAM, "built": SAM}})


func test_they_serve_a_goods_buyer(t):
	wood_counter()
	handy("Ash")
	buyer()
	t.ok(drive_until(func(): return land.state.money > 0, 180.0), "")
	t.eq([land.state.money, land.state.builds[counter].served_by], [16, "Ash"], "")


func test_they_serve_a_dish_from_the_fridge(t):
	shop()
	land._spots[SAM] = AWAY
	salads()
	handy("Ash")
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 240.0), "")
	t.eq(land.state.builds[counter].served_by, "Ash", "")


# Whoever has held the till may still be behind it for a moment as they step aside once it's let go; anyone else behind it
# is crowding.
func test_four_on_anywhere_send_one_to_a_queue(t):
	wood_counter()
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	buyer()
	t.ok(drive_until(func(): return land.state.builds[counter].get("waiting", 0) > 0, 180.0), "")
	# Every step for 20 s, through the claim, the walk over and the serve.
	var worst := 0
	var crowded := 0
	var held := {}
	for i in int(20.0 / 0.05):
		drive(0.05)
		worst = maxi(worst, on(counter).size())
		for one in on(counter):
			held[one.name] = true
		var behind := land.staff.walkers.filter(func(one): return Dishes.is_behind(land.state, land.state.builds[counter], one.at))
		if behind.any(func(one): return not held.has(one.name)):
			crowded += 1
	t.eq(worst, 1, "never more than one per till")
	t.eq(held.size(), 1, "one hand held it")
	t.eq(crowded, 0, "nobody else behind it, at any step")
	t.ok(land.state.money > 0, "and served")


func test_called_back_from_a_trip_the_moment_someone_queues(t):
	shop()
	land._spots[SAM] = AWAY
	till_selling(["pumpkins"], Vector2i(24, 4))
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	salads()
	var shopper := held_shopper()
	var ash := handy("Ash")
	t.ok(drive_until(func(): return ash.has("trip"), 10.0), "off restocking")
	land.traffic.shoppers.append(shopper)
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 1.0), "called back within a second")
	t.eq(land.staff.trips.went_back, 1, "")
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 120.0), "and served")
	t.eq(everywhere("pumpkins"), 40, "nothing lost on the way")


# Called away mid-walk: a hand on their way to a table turns for the till the step it's theirs, not once they get there.
func test_a_claim_stops_a_walk_under_way(t):
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	var shopper := held_shopper()
	var ash := handy("Ash", Staff.ANYWHERE, Vector2(40.5, 5.5))
	t.ok(drive_until(func(): return ash.get("table", 0) == table and ash.way.size() > 3, 30.0), "on the way to the table")
	land.traffic.shoppers.append(shopper)
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 1.0), "claimed")
	var behind := Vector2i(Dishes.behind(land.state, land.state.builds[counter]).floor())
	var was: float = ash.at.distance_to(Vector2(behind) + Vector2.ONE * 0.5)
	drive(0.1)
	t.ok(not ash.has("table"), "the table's dropped")
	t.ok(ash.way.is_empty() or ash.way[-1] == behind, "heading for the till: %s" % [ash.way])
	drive(1.0)
	t.ok(ash.at.distance_to(Vector2(behind) + Vector2.ONE * 0.5) < was - 1.0, "and nearer it")


func test_with_nobody_waiting_they_restock_their_zone(t):
	shop()
	land._spots[SAM] = AWAY
	till_selling(["pumpkins"], Vector2i(24, 4))
	var other := Zones.zone_of(land.state, till_selling(["pumpkins"], Vector2i(44, 4)))
	put("crate", Vector2i(44, 7))
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	handy("Ash", other)
	trip_done()
	t.ok(in_zone("pumpkins", other) > 0, "into their zone")
	t.eq(in_zone("pumpkins"), 0, "not the other")


func test_with_nothing_to_carry_they_prep_whats_wanted(t):
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	handy("Ash")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).has("Ash"), 60.0), "at the table")
	t.ok(drive_until(func(): return Bag.count(land.state.builds[fridge].slots, "garden_salad") > 0, 240.0), "made")


func test_mid_lot_they_finish_it_first(t):
	wood_counter()
	# Beside the table, well within Dishes.STAYS_WITHIN, so Kitchen.step doesn't stop the lot.
	var cell: Vector2i = Staff.round_about(land.state.builds[table], land.in_the_way()).keys()[0]
	var ash := handy("Ash", Staff.ANYWHERE, Vector2(cell) + Vector2.ONE * 0.5)
	ash.table = table
	var lot := {"id": table, "dish": "garden_salad", "left": 600.0, "of": 600.0}
	land.change({"do": "prepping", "name": "Ash", "job": lot})
	var box := till_selling(["wood"], Vector2i(26, 8))
	buyer()
	t.ok(drive_until(func(): return land.state.builds[box].coins > 0, 180.0), "nobody could serve: the box")
	t.eq(ash.get("till", 0), 0, "")
	land.change({"do": "build", "id": box, "build": null})
	buyer()
	t.ok(drive_until(func(): return land.state.builds[counter].get("waiting", 0) > 0, 180.0), "no box: they queue anyway")
	drive(5.0)
	t.eq(ash.get("till", 0), 0, "still on the lot")
	land.change({"do": "prepping", "name": "Ash", "job": {}})
	t.ok(drive_until(func(): return land.state.builds[counter].served_by == "Ash", 120.0), "then the till")


# A till walled in behind, so no hand can get to it: a free hand doesn't count as someone who could serve there, so goods
# buyers still pay at the box, and nobody claims it.
func test_a_till_nobody_can_get_to_still_sends_buyers_to_the_box(t):
	wood_counter()
	var behind := Vector2i(Dishes.behind(land.state, land.state.builds[counter]).floor())
	for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		wall(behind, behind + side)
	var ash := handy("Ash")
	var box := till_selling(["wood"], Vector2i(26, 8))
	t.ok(not land.traffic.could_serve(counter), "nobody could serve there")
	buyer()
	var claimed := false
	for i in int(180.0 / 0.05):
		drive(0.05)
		claimed = claimed or ash.get("till", 0) != 0
		if land.state.builds[box].coins > 0:
			break
	t.ok(land.state.builds[box].coins > 0, "paid at the box")
	t.ok(not claimed, "never claimed")
	# With the walls down, the counter's someone to serve there again.
	for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		land.change({"do": "piece", "at": Edges.between(behind, behind + side), "piece": null})
	t.ok(land.traffic.could_serve(counter), "and could again with the walls down")


func test_one_of_us_behind_the_till_sends_them_to_other_work(t):
	wood_counter()
	var ash := handy("Ash")
	buyer()
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 180.0), "")
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	drive(1.0)
	t.eq(ash.get("till", 0), 0, "left to Sam")
	drive(3.0)
	t.ok(not Dishes.is_behind(land.state, land.state.builds[counter], ash.at), "stepped aside, out of Sam's way")
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 120.0), "")
	t.eq(land.kitchen.serve(SAM, counter), "", "")


# A plate already in hand is handed over before they leave the till to us.
func test_a_plate_in_hand_is_handed_over_first(t):
	shop()
	land._spots[SAM] = AWAY
	salads()
	var ash := handy("Ash")
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return ash.carries != "", 240.0), "")
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	drive(0.5)
	t.eq(ash.get("till", 0), counter, "still theirs while carrying")
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 60.0), "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 4, "the plate was sold, not put back")
	drive(1.0)
	t.eq(ash.get("till", 0), 0, "then left to Sam")


# A Counter hand posted at a till a Whatever's-needed hand is working takes over when they arrive.
func test_a_counter_hand_arriving_takes_over_the_till(t):
	wood_counter()
	var ash := handy("Ash")
	buyer(20)
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 180.0), "")
	var kim := worker("counter", counter, "Kim")
	drive(0.5)
	t.eq([ash.get("till", 0), land.staff.works(kim, counter), on(counter).size()], [0, true, 0], "Kim's now")
	t.ok(drive_until(func(): return land.state.builds[counter].get("served_by", "") == "Kim", 180.0), "")
	t.ok(not Dishes.is_behind(land.state, land.state.builds[counter], ash.at), "Ash isn't left behind it")


# Nobody can fill this ticket (no salad, nothing to make one from), so the driver's patience still runs out.
func test_an_unfillable_ticket_still_runs_out_of_patience(t):
	shop()
	land._spots[SAM] = AWAY
	var ash := handy("Ash")
	land.traffic.add_hungry(["garden_salad"])
	var queued := func() -> Array: return land.traffic.shoppers.filter(func(one): return one.get("counter", 0) == counter and one.has("reached"))
	t.ok(drive_until(func(): return ash.get("till", 0) == counter and not queued.call().is_empty(), 180.0), "")
	var driver: Dictionary = queued.call()[0]
	var began: float = driver.patience
	drive(10.0)
	t.ok(driver.get("patience", began) < began, "the ring drains while Ash stands there")
	t.ok(drive_until(func(): return queued.call().is_empty(), Dishes.PATIENCE + 60.0), "and they give up")


func test_a_claim_ends_with_a_new_job_or_being_let_go(t):
	for how in ["a new job", "let go"]:
		shop()
		land._spots[SAM] = AWAY
		salads()
		var ash := handy("Ash")
		var bo := handy("Bo", Staff.ANYWHERE, Vector2(40.5, 5.5))
		land.traffic.add_hungry(["garden_salad"])
		t.ok(drive_until(func(): return ash.carries != "" or bo.carries != "", 240.0), how)
		var carrier := ash if ash.carries != "" else bo
		var other := bo if carrier == ash else ash
		if how == "a new job":
			land.request(SAM, "staff_set", {"name": carrier.name, "fields": {"job": "stocker"}})
		else:
			land.request(SAM, "let_go", {"name": carrier.name})
		drive(0.5)
		t.eq([carrier.get("till", 0), carrier.carries], [0, ""], how)
		t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "%s: the plate went back" % how)
		t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 120.0), how)
		t.eq(land.state.builds[counter].served_by, other.name, how)


func test_a_till_taken_down_drops_the_claim(t):
	wood_counter()
	var ash := handy("Ash")
	buyer()
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 180.0), "")
	land.change({"do": "build", "id": counter, "build": null})
	drive(1.0)
	t.eq([ash.get("till", 0), everywhere("wood")], [0, 20], "")


# A guard only: nothing in 1b gives staff a way to do either, so this passes from the start. It's here so a later change
# that does gets caught.
func test_staff_never_empty_the_box_or_change_whats_sold(t):
	wood_counter()
	var box := till_selling(["wood"], Vector2i(26, 8))
	land.set_build(box, {"coins": 12})
	handy("Ash")
	handy("Bo")
	var lists := [Tills.list_of(land.state, counter), Tills.list_of(land.state, box)]
	drive(60.0)
	t.eq([land.state.builds[box].coins, land.state.is_closed], [12, false], "")
	t.eq([Tills.list_of(land.state, counter), Tills.list_of(land.state, box)], lists, "")


func test_claiming_is_quick_on_a_full_land(t):
	full_land()
	land.state.hour = 12.0
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	for spot in Zones.serving_in(land.state, 1):
		land.set_build(spot, {"waiting": 1})
	# The best of five, so a busy PC doesn't fail it. The bar is twice the 1 ms budget. Claims are cleared before each run,
	# so every run does the full search rather than finding everything taken.
	var warm := 1 << 30
	for i in 5:
		for one in land.staff.walkers:
			one.erase("till")
			one.wait = 0.0
		var began := Time.get_ticks_usec()
		land.staff._claim_tills()
		warm = mini(warm, Time.get_ticks_usec() - began)
	print("  claiming took %d us warm (budget 1 ms)" % warm)
	t.ok(warm < 2000, "warm under 2 ms: %d us" % warm)


# The whole of Staff.step with four Whatever's-needed hands all due to plan: the claim pass, one Stocking.plan (the
# others are turned away until the next step) and table picks. marker is reset each run, so _looks_again lets one plan
# every time rather than only the first. The first step isn't timed: it builds the zones' index and the plan's caches,
# about 250 ms, so it never counted and the best of five was really the best of four.
func test_four_hands_step_quickly_on_a_full_land(t):
	full_land()
	land.state.hour = 12.0
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	var warm := 1 << 30
	for i in 6:
		for one in land.staff.walkers:
			one.plan_in = 0.0
			one.marker = -1
			one.wait = 0.0
			one.erase("table")
			one.erase("looking")
			land.staff.trips.put_away_now(one)
		var made: int = land.staff.trips.plans_made
		var began := Time.get_ticks_usec()
		land.staff.step(0.05)
		if i > 0:
			warm = mini(warm, Time.get_ticks_usec() - began)
		t.eq(land.staff.trips.plans_made - made, 1, "one plan a step")
	# The same plan on its own, from the same hand with the same holds, to show what's the plan and what's the rest.
	var ash: Dictionary = land.staff.walkers[0]
	var plan_us := 1 << 30
	for i in 5:
		var began := Time.get_ticks_usec()
		Stocking.plan(land.state, ash.at, land.staff.trips.held, [])
		plan_us = mini(plan_us, Time.get_ticks_usec() - began)
	# The bar is twice the budget: 5 ms for a warm Stocking.plan (the spec's, as test_planning_is_quick_on_a_full_land
	# uses) plus 1 ms for the claim pass (test_claiming_is_quick_on_a_full_land), 6 ms in all. The plan is nearly all of it:
	# timed inside the step, everything else (the claim pass, the Help Wanted look, the shop bin run, picking tables and
	# starting the trip) came to about 0.2 ms, once the Help Wanted look stopped going through every build each step (1 ms).
	print("  four hands' step took %d us warm (budget 6 ms), the plan alone %d us" % [warm, plan_us])
	t.ok(warm < 12000, "warm under 12 ms: %d us" % warm)


# Cold, as on a busy shop: nothing remembered, and the plot just changed (any set_build moves plan_marker). Each step does
# at most one slow look across the crew, a Stocking.plan or a wanted_dish, never both, and the counts check that directly.
# The hands stand in the first shop, with someone waiting at its counter, so the claim pass finds a way too.
#
# The bar comes from this land's own costs, timed here on the same PC, so a busy PC moves it too: the steps with no slow
# look (the claim pass, the Help Wanted look in _applicants and the rest), plus the slower of one Stocking.plan just after
# a change and the slowest single wanted_dish of the eight tables, plus half the slower of those two for what a slow step
# does beyond the look (starting the trip, the shop bin run, picking tables). The counts are what pin one look a step; the
# bar only catches a step that's grown slow. (It was half the quicker, until wanted_dish looked for the storage near a table
# once rather than four times and got cheap enough that half of it was less than that.)
func test_a_cold_step_does_one_slow_look(t):
	full_land()
	land.state.hour = 12.0
	var names := ["Ash", "Bo", "Cy", "Di"]
	for i in names.size():
		handy(names[i], Staff.ANYWHERE, Vector2(10.5 + i, 16.5))
	var spot: int = Zones.serving_in(land.state, 1)[0]
	var staff: Staff = land.staff
	var best := 1 << 30
	var quiet := 1 << 30
	var both := 0
	var looks := 0
	for run in 5:
		for one in staff.walkers:
			for field in ["till", "table", "looking", "lot"]:
				one.erase(field)
			one.plan_in = 0.0
			one.marker = -1
			one.wait = 0.0
			staff.trips.put_away_now(one)
		staff._unwanted.clear()
		staff._reaches.clear()
		var marker: int = land.plan_marker
		land.set_build(spot, {"waiting": 1})
		assert(land.plan_marker != marker)
		var worst := 0
		var worst_quiet := 0
		for step in 14:
			var plans: int = staff.trips.plans_made
			var asks: int = staff.asks_made
			var began := Time.get_ticks_usec()
			staff.step(0.05)
			var took := Time.get_ticks_usec() - began
			var did: int = staff.trips.plans_made - plans + staff.asks_made - asks
			looks += did
			if did > 1:
				both += 1
			if did == 0:
				worst_quiet = maxi(worst_quiet, took)
			worst = maxi(worst, took)
		best = mini(best, worst)
		if worst_quiet > 0:
			quiet = mini(quiet, worst_quiet)
	var plan_us := 1 << 30
	var at: Vector2 = staff.walkers[0].at
	for i in 5:
		land.set_build(spot, {"waiting": 1 + i % 2})
		var began := Time.get_ticks_usec()
		Stocking.plan(land.state, at, staff.trips.held, [])
		plan_us = mini(plan_us, Time.get_ticks_usec() - began)
	var ask_us := 0
	for zone in range(1, 9):
		land.set_build(spot, {"waiting": 1 + zone % 2})
		var began := Time.get_ticks_usec()
		Staff.wanted_dish(land, "Ash", land.state.builds[Zones.prep_tables_in(land.state, zone)[0]])
		ask_us = maxi(ask_us, Time.get_ticks_usec() - began)
	var bar := quiet + maxi(plan_us, ask_us) * 3 / 2
	print("  a cold step took %d us at worst (best of 5): quiet steps %d us, one plan %d us, one wanted_dish %d us at most; bar %d us" % [best, quiet, plan_us, ask_us, bar])
	t.eq(both, 0, "never a plan and a wanted_dish in one step")
	t.ok(looks > 0 and quiet < 1 << 30, "they looked, and had quiet steps")
	t.ok(best < bar, "a cold step under %d us: %d us" % [bar, best])


# What a table should make looks for the storage near it once, and counts what's in it only for a dish that's low, so on a
# full land it costs little more than that one look. Timed against that look on the same PC, the best of seven each; before,
# it looked four times and copied every nearby crate, over four times the look.
func test_wanted_dish_is_quick_on_a_full_land(t):
	full_land()
	land.state.hour = 12.0
	var state := land.state
	var tables: Array = state.builds.keys().filter(func(id): return state.builds[id].what == "prep_table")
	var best := func(f: Callable) -> int:
		var least := 1 << 30
		for i in 7:
			var began := Time.get_ticks_usec()
			f.call()
			least = mini(least, Time.get_ticks_usec() - began)
		return least
	var table: Dictionary = state.builds[tables[0]]
	var look: int = best.call(func(): Homestead.storage_for(state, Plot.middle_of(table), true))
	var slowest := 0
	for id in tables:
		slowest = maxi(slowest, best.call(func(): Staff.wanted_dish(land, "Mo", state.builds[id])))
	print("  wanted_dish took at most %d us, the look near a table %d us" % [slowest, look])
	t.ok(slowest <= look * 2 + 1000, "about one look: %d us against %d us" % [slowest, look])


# With nowhere for the plate to go back to (every fridge full), a hand who gets a new job or is let go mid-serve puts it down
# as rotten food, counted, rather than it vanishing from their hands.
func test_a_plate_with_nowhere_to_go_goes_rotten(t):
	for how in ["a new job", "let go"]:
		shop()
		land._spots[SAM] = AWAY
		salads()
		var ash := handy("Ash")
		var bo := handy("Bo", Staff.ANYWHERE, Vector2(40.5, 5.5))
		land.traffic.add_hungry(["garden_salad"])
		t.ok(drive_until(func(): return ash.carries != "" or bo.carries != "", 240.0), how)
		var carrier := ash if ash.carries != "" else bo
		for id in land.state.builds:
			if land.state.builds[id].what == "fridge":
				var full := Bag.empty(land.state.builds[id].slots.size())
				for i in full.size():
					full[i] = {"item": "tomatoes", "count": Bag.stack_of("tomatoes")}
				land.set_build(id, {"slots": full})
		var rotted: int = land.today.get("rotted", 0)
		var rotten := everywhere(Ages.ROTTEN)
		if how == "a new job":
			land.request(SAM, "staff_set", {"name": carrier.name, "fields": {"job": "stocker"}})
		else:
			land.request(SAM, "let_go", {"name": carrier.name})
		drive(0.5)
		t.eq(carrier.carries, "", how)
		t.eq(land.today.get("rotted", 0), rotted + 1, "%s: counted" % how)
		t.eq(everywhere(Ages.ROTTEN), rotten + 1, "%s: put down" % how)


# A Whatever's needed hand with a plate in hand and no till (it came from a job before this one) puts it back before
# anything else, rather than restocking and prepping with it in their hands.
func test_a_plate_from_an_old_job_goes_back_first(t):
	shop()
	land._spots[SAM] = AWAY
	salads()
	var ash := handy("Ash")
	drive(1.0)
	# Nobody's waiting, so there's no till to claim: as if they'd been a Counter hand who took this plate a moment ago.
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 4}, null, null, null]})
	ash.erase("till")
	ash.carries = "garden_salad"
	drive(0.5)
	t.eq(ash.carries, "", "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "the plate went back")
