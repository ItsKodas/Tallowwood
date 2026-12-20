extends "res://tests/stocking_land.gd"

# Works in: a zone, or Anywhere. Four staff at most.

var other_crate := 0


# A second shop: an honesty box selling pumpkins, and a crate. Gives its zone.
func other_shop() -> int:
	var box := till_selling(["pumpkins"], Vector2i(44, 4))
	other_crate = put("crate", Vector2i(44, 7))
	var other := Zones.zone_of(land.state, box)
	assert(other != 0 and other != zone and Zones.zone_of(land.state, other_crate) == other)
	return other


func works_in(name: String, zone_id: int) -> String:
	return land.request(SAM, "staff_set", {"name": name, "fields": {"works_in": zone_id}})


func test_four_at_most(t):
	t.eq([Staff.MOST, Staff.FULL], [4, "There's four working here already."], "")


func test_old_saves_staff_keep_their_jobs_on_anywhere(t):
	shop()
	land.change({"do": "staff", "name": "Kim", "by": SAM, "staff": {"look": 901, "job": "counter", "post": counter, "start": 8, "end": 16, "worked": 0.0}})
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	var one: Dictionary = land.state.staff.Kim
	t.eq([one.job, one.post, one.has("works_in")], ["counter", counter, false], "kept as they were")
	t.eq([Staff.works_in(land.state, one), Staff.zones_for(land.state, one)], [Staff.ANYWHERE, []], "")


func test_works_in_a_zone(t):
	shop()
	var other := other_shop()
	stocker()
	t.eq(works_in("Mo", other), "", "")
	t.eq([land.state.staff.Mo.works_in, Staff.zones_for(land.state, land.state.staff.Mo)], [other, [other]], "")
	t.eq(works_in("Mo", 99), Zones.GONE, "no such zone")
	t.eq(land.request(SAM, "staff_set", {"name": "Mo", "fields": {"works_in": "Cafe"}}), Homestead.NONSENSE, "")
	t.eq(works_in("Mo", Staff.ANYWHERE), "", "")
	t.eq(Staff.works_in(land.state, land.state.staff.Mo), Staff.ANYWHERE, "")


func test_a_deleted_zone_means_anywhere(t):
	shop()
	var other := other_shop()
	stocker()
	works_in("Mo", other)
	t.eq(land.request(SAM, "zone", {"do": "delete", "id": other}), "", "")
	t.eq([Staff.works_in(land.state, land.state.staff.Mo), Staff.zones_for(land.state, land.state.staff.Mo)], [Staff.ANYWHERE, []], "")


# Works in and a Counter or Prep hand's post never disagree.
func test_works_in_follows_the_post(t):
	shop()
	var other := other_shop()
	var far_counter := put("counter", Vector2i(46, 9))
	t.eq(Zones.zone_of(land.state, far_counter), other, "in the other shop")
	worker("counter", counter)
	works_in("Kim", zone)
	t.eq(land.request(SAM, "staff_set", {"name": "Kim", "fields": {"post": far_counter}}), "", "")
	t.eq([land.state.staff.Kim.post, land.state.staff.Kim.works_in], [far_counter, other], "picking a post in another zone moves Works in")
	t.eq(land.state.staff.Kim.get("moved_to", 0), other, "for the card's line")
	works_in("Kim", zone)
	t.eq([land.state.staff.Kim.post, land.state.staff.Kim.works_in], [0, zone], "a zone without the post clears it")
	t.ok(not land.state.staff.Kim.has("moved_to"), "")
	land.request(SAM, "staff_set", {"name": "Kim", "fields": {"post": far_counter}})
	works_in("Kim", Staff.ANYWHERE)
	t.eq(land.state.staff.Kim.post, far_counter, "Anywhere keeps the post")
	t.eq(Staff.zone_shown(land.state, land.state.staff.Kim), other, "and shows the post's zone")


func test_a_stocker_in_a_zone_stocks_only_that_zone(t):
	shop()
	till_selling(["pumpkins"], Vector2i(24, 4))
	var other := other_shop()
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	var from := Vector2(30.5, 5.5)
	t.eq(Stocking.plan(land.state, from, Stocking.no_holds(), [other]).get("zone", 0), other, "")
	t.eq(Stocking.plan(land.state, from, Stocking.no_holds(), [zone]).get("zone", 0), zone, "")
	stocker("Mo", from, zone)
	trip_done()
	trip_done()
	t.ok(in_zone("pumpkins") > 0, "into their zone")
	t.eq(in_zone("pumpkins", other), 0, "never the other")


func test_a_stocker_in_a_zone_tidies_only_that_zone(t):
	shop()
	other_shop()
	for id in [crate_in, other_crate]:
		land.set_build(id, {"takes": {"tags": [], "items": ["pumpkins"]}})
		fill(id, {"wood": 5})
	var from := Vector2(30.5, 5.5)
	var none := Stocking.no_holds()
	var ids := func(trip: Dictionary) -> Array: return trip.get("pickups", []).map(func(p): return p.id)
	t.eq(ids.call(Stocking.tidy(land.state, from, none, Zones.zone_of(land.state, other_crate))), [other_crate], "")
	t.eq(ids.call(Stocking.tidy(land.state, from, none, zone)), [crate_in], "")
	t.eq(ids.call(Stocking.tidy(land.state, from, none)).size(), 2, "Anywhere: both, as before")


# A zoned Stocker still puts tidied goods where the back store is set up for them, not just the nearest crate.
func test_zoned_tidying_goes_where_its_set_up_for(t):
	shop()
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["pumpkins"]}})
	fill(crate_in, {"wood": 5})
	var near := out_back(Vector2i(30, 12))
	var set_up := out_back(Vector2i(60, 30))
	land.set_build(set_up, {"takes": {"tags": [], "items": ["wood"]}})
	var trip := Stocking.tidy(land.state, Vector2(30.5, 5.5), Stocking.no_holds(), zone)
	t.eq(trip.get("drops", []).map(func(d): return d.id), [set_up], "not %d, the nearest" % near)


func test_staff_in_a_zone_park_by_it(t):
	shop()
	var other := other_shop()
	stocker()
	works_in("Mo", other)
	var first: int = Tills.in_zone(land.state, other)[0]
	t.eq(land.staff.parks_by({"staff": "Mo"}), Plot.middle_of(land.state.builds[first]).x, "")


# A Stocker who works in one zone takes rotten and burnt food to the bin only from that zone's storage: the shop's shelves
# first, then the rest of the zone. Anywhere, from every shop and the back store, as before.
func test_a_stocker_in_a_zone_bins_only_that_zone(t):
	shop()
	var other := other_shop()
	var back_crate := out_back(Vector2i(30, 12))
	put("bin", Vector2i(36, 8))
	for id in [crate_in, other_crate, back_crate]:
		fill(id, {"rotten_food": 3})
	var walker := {"name": "Mo", "at": Vector2(30.5, 5.5)}
	var from := func(run: Callable) -> Array:
		var ids := []
		for pickup in run.call().get("pickups", []):
			if not pickup.id in ids:
				ids.append(pickup.id)
		ids.sort()
		return ids
	var runs: Array = land.staff._bin_runs(land.state, walker, zone)
	t.eq([from.call(runs[0]), from.call(runs[1])], [[crate_in], [crate_in]], "their zone's shelves, and nothing outside it")
	runs = land.staff._bin_runs(land.state, walker, other)
	t.eq([from.call(runs[0]), from.call(runs[1])], [[other_crate], [other_crate]], "")
	runs = land.staff._bin_runs(land.state, walker, Staff.ANYWHERE)
	var shelves := [crate_in, other_crate]
	shelves.sort()
	var every := [crate_in, other_crate, back_crate]
	every.sort()
	t.eq([from.call(runs[0]), from.call(runs[1])], [shelves, every], "Anywhere: every shop's, then everywhere")


# Rotten food spilt on the ground in a zone (a plate with nowhere to go is put down beside whoever held it) is binned by a
# Stocker who works there, though piles are always zone 0 in the index; one spilt in another zone isn't.
func test_a_stocker_in_a_zone_bins_what_is_spilt_in_it(t):
	shop()
	var other := other_shop()
	put("bin", Vector2i(36, 8))
	var spill := func(near: Vector2i) -> int:
		var before: Array = Zones.index(land.state).get(0, {}).get("loose", []).duplicate()
		for spot in Trips.spill_plan(land.state, near, Ages.ROTTEN, 2, {}):
			Trips.lay(land, spot, Ages.ROTTEN, {})
		var after: Array = Zones.index(land.state).get(0, {}).get("loose", [])
		var laid := after.filter(func(id): return not id in before)
		return laid[0] if laid.size() == 1 else 0
	var here: int = spill.call(Vector2i(Plot.middle_of(land.state.builds[crate_in]).floor()))
	var there: int = spill.call(Vector2i(Plot.middle_of(land.state.builds[other_crate]).floor()))
	t.ok(here != 0 and there != 0, "a pile each: %d, %d" % [here, there])
	t.eq([Zones.zone_at(land.state, Zones.cell_of(land.state, land.state.builds[here])), Zones.zone_at(land.state, Zones.cell_of(land.state, land.state.builds[there]))], [zone, other], "on each zone's tiles")
	var walker := {"name": "Mo", "at": Vector2(30.5, 5.5)}
	var ids := func(zone_id: int) -> Array:
		return land.staff._bin_runs(land.state, walker, zone_id)[1].call().get("pickups", []).map(func(p): return p.id)
	t.eq(ids.call(zone), [here], "their zone's spill")
	t.eq(ids.call(other), [there], "")
	t.eq(ids.call(Staff.ANYWHERE).size(), 2, "Anywhere: both")
