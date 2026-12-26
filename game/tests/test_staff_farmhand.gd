extends "res://tests/stocking_land.gd"

# Farmhands: staff who water the gardens in their zone and carry the harvest to storage.

const PATCH := Vector2i(34, 14)
const FAR_PATCH := Vector2i(44, 22)


# A farmhand (8 to 16) here already, and a clear day, so the rain waters nothing. Gives their walker.
func farmhand(name := "Fern", works_in := Staff.ANYWHERE, at := Vector2(30.5, 5.5)) -> Dictionary:
	_staffed += 1
	var look := 900 + _staffed
	land.change({"do": "staff", "name": name, "by": SAM, "staff": {"look": look, "job": "farmhand", "works_in": works_in, "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.staff.arrived({"staff": name, "id": look, "door": at})
	var walker := land.staff.walker_of(name)
	walker.wait = 0.0
	walker.plan_in = 0.0
	return walker


func farm(names := [SAM]) -> void:
	shop(names)
	land.state.forced_weather = {"what": "clear", "from": 0.0, "day": land.state.day}


# A crop growing there, watered yesterday so it's dry today, or ripe.
func crop(cell: Vector2i, is_ripe := false, what := "radishes") -> void:
	var day: int = land.state.day
	var soil := Garden.plant(what, day - 1)
	soil.watered = day - 1
	soil.ready = day if is_ripe else day + 5
	land.change({"do": "soil", "cell": cell, "soil": soil})


func tank(cell: Vector2i, water: int) -> int:
	return put("tank", cell, {"water": water})


func loaded(walker: Dictionary, item: String) -> int:
	return walker.get("loads", []).reduce(func(sum, load): return sum + (load.many if load.item == item else 0), 0)


# Every storage there is full of stone.
func fill_everything() -> void:
	for id: int in land.state.builds:
		var build: Dictionary = land.state.builds[id]
		if build.has("slots") and not Things.is_loose(build.what):
			var slots: Array = Bag.empty(build.slots.size())
			for i in slots.size():
				slots[i] = {"item": "stone", "count": Bag.stack_of("stone")}
			land.set_build(id, {"slots": slots})


func test_its_a_job(t):
	t.ok("farmhand" in Staff.JOBS, "")
	t.eq(Staff.POSTS.farmhand, [], "no post: they go where the gardens are")
	farm()
	stocker()
	t.eq(land.request(SAM, "staff_set", {"name": "Mo", "fields": {"job": "farmhand"}}), "", "")
	t.eq([land.state.staff.Mo.job, land.state.staff.Mo.post], ["farmhand", 0], "")


func test_a_farmhand_waters_a_dry_crop(t):
	farm()
	var water := tank(Vector2i(36, 4), 50)
	crop(PATCH)
	t.ok(Water.needs_water(land.state, PATCH), "dry")
	farmhand()
	drive_quiet(60.0)
	t.ok(not Water.needs_water(land.state, PATCH), "watered")
	t.eq(land.state.soil[PATCH].watered, land.state.day, "")
	t.ok(land.state.builds[water].water < 50, "their can was filled at the tank")


func test_with_nowhere_to_fill_up_nothing_is_watered(t):
	farm()
	crop(PATCH)
	farmhand()
	drive_quiet(30.0)
	t.ok(Water.needs_water(land.state, PATCH), "no tank, no pond")


func test_a_farmhand_harvests_into_storage_set_up_for_it(t):
	# Pumpkins, as the shop has no use for them.
	farm()
	var open := out_back(Vector2i(32, 17))
	var set_up := out_back(Vector2i(42, 18))
	land.set_build(set_up, {"takes": {"tags": [], "items": ["pumpkins"]}})
	crop(PATCH, true, "pumpkins")
	crop(PATCH + Vector2i(1, 0), true, "pumpkins")
	var gathered: int = land.today.gathered.get("pumpkins", 0)
	var walker := farmhand()
	drive_quiet(90.0)
	t.eq([land.state.soil[PATCH], land.state.soil[PATCH + Vector2i(1, 0)]], [Garden.BARE, Garden.BARE], "both picked")
	var gives: int = Things.CROPS.pumpkins.gives * 2
	t.eq(count(set_up, "pumpkins"), gives, "into the crate set up for pumpkins")
	t.eq([count(open, "pumpkins"), count(crate_in, "pumpkins"), loaded(walker, "pumpkins")], [0, 0, 0], "not the nearer one")
	t.eq(land.today.gathered.get("pumpkins", 0), gathered + gives, "counted as gathered")


func test_with_nothing_set_up_the_nearest_with_room(t):
	farm()
	var near := out_back(Vector2i(32, 17))
	out_back(Vector2i(50, 30))
	crop(PATCH, true, "pumpkins")
	farmhand()
	drive_quiet(60.0)
	t.eq(count(near, "pumpkins"), Things.CROPS.pumpkins.gives, "")


func test_a_farmhand_keeps_to_their_zone(t):
	farm()
	t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": PATCH, "to": PATCH, "is_on": true}), "", "")
	t.eq([Zones.zone_at(land.state, PATCH), Zones.zone_at(land.state, FAR_PATCH)], [zone, 0], "")
	tank(Vector2i(36, 4), 50)
	crop(PATCH)
	crop(FAR_PATCH)
	crop(FAR_PATCH + Vector2i(0, 2), true)
	farmhand("Fern", zone)
	drive_quiet(90.0)
	t.ok(not Water.needs_water(land.state, PATCH), "theirs watered")
	t.ok(Water.needs_water(land.state, FAR_PATCH), "the back store's left alone")
	t.ok(Garden.is_ripe(land.state.soil[FAR_PATCH + Vector2i(0, 2)], land.state.day), "and not picked")


func test_off_shift_a_farmhand_does_nothing(t):
	farm()
	tank(Vector2i(36, 4), 50)
	crop(PATCH)
	crop(PATCH + Vector2i(2, 0), true)
	farmhand()
	land.state.hour = 20.0
	drive_quiet(60.0)
	t.ok(Water.needs_water(land.state, PATCH), "not watered")
	t.ok(Garden.is_ripe(land.state.soil[PATCH + Vector2i(2, 0)], land.state.day), "not picked")
	t.eq(land.state.builds.values().filter(func(b): return b.what == "tank")[0].water, 50, "")


func test_with_no_room_they_hold_the_harvest_and_try_again(t):
	farm()
	var crate := out_back(Vector2i(32, 17))
	fill_everything()
	crop(PATCH, true)
	var walker := farmhand()
	drive_quiet(60.0)
	var gives: int = Things.CROPS.radishes.gives
	t.eq(land.state.soil[PATCH], Garden.BARE, "picked")
	t.eq(loaded(walker, "radishes"), gives, "held, not lost")
	t.eq(land.state.builds.values().filter(func(b): return Things.is_loose(b.what)).size(), 0, "and not put down anywhere")
	fill(crate, {})
	drive_quiet(60.0)
	t.eq(count(crate, "radishes"), gives, "in once there's room")
	t.eq(loaded(walker, "radishes"), 0, "")


func test_the_harvest_is_put_away_when_they_go_home(t):
	farm()
	fill_everything()
	crop(PATCH, true)
	var walker := farmhand()
	drive_quiet(40.0)
	var gives: int = Things.CROPS.radishes.gives
	t.eq(loaded(walker, "radishes"), gives, "")
	land.state.hour = 16.5
	drive_quiet(1.0)
	t.eq(loaded(walker, "radishes"), 0, "nothing goes home with them")
	var piled: Array = land.state.builds.values().filter(func(b): return Things.is_pile(b.what))
	t.eq(piled.reduce(func(sum, b): return sum + Bag.count(b.slots, "radishes"), 0), gives, "on a pile, none lost")


func test_a_new_job_puts_the_harvest_down(t):
	farm()
	fill_everything()
	crop(PATCH, true)
	var walker := farmhand()
	drive_quiet(40.0)
	t.eq(land.request(SAM, "staff_set", {"name": "Fern", "fields": {"job": "stocker"}}), "", "")
	drive_quiet(1.0)
	t.eq([loaded(walker, "radishes"), walker.has("farm")], [0, false], "")
	t.eq(everywhere("radishes"), Things.CROPS.radishes.gives, "not lost")


func test_two_farmhands_share_the_work(t):
	farm()
	tank(Vector2i(36, 4), 50)
	for x in 6:
		crop(PATCH + Vector2i(x, 0))
	farmhand("Fern")
	farmhand("Ash", Staff.ANYWHERE, Vector2(31.5, 5.5))
	drive_quiet(90.0)
	for x in 6:
		t.ok(not Water.needs_water(land.state, PATCH + Vector2i(x, 0)), "watered %d" % x)


func test_they_draw_only_what_the_dry_crops_need(t):
	farm()
	var water := tank(Vector2i(36, 4), 50)
	crop(PATCH)
	crop(PATCH + Vector2i(2, 0))
	farmhand()
	drive_quiet(60.0)
	t.ok(not Water.needs_water(land.state, PATCH) and not Water.needs_water(land.state, PATCH + Vector2i(2, 0)), "both watered")
	t.eq(land.state.builds[water].water, 48, "two tiles, two from the tank")


# Until their can's filled. Gives whether it was.
func until_filled(walker: Dictionary) -> bool:
	for i in 1200:
		drive_quiet(0.05)
		if walker.get("water", 0) > 0:
			return true
	return false


func test_tank_water_goes_back_when_they_stop(t):
	farm()
	var water := tank(Vector2i(36, 4), 50)
	for x in 3:
		crop(PATCH + Vector2i(x, 0))
	var walker := farmhand()
	t.ok(until_filled(walker), "")
	t.eq([walker.water, land.state.builds[water].water], [3, 47], "")
	t.eq(land.request(SAM, "staff_set", {"name": "Fern", "fields": {"job": "stocker"}}), "", "")
	drive_quiet(1.0)
	t.eq([walker.get("water", 0), land.state.builds[water].water], [0, 50], "back in the tank")


func test_a_save_has_their_tank_water_back_in_the_tank(t):
	farm()
	var water := tank(Vector2i(36, 4), 50)
	crop(PATCH)
	var walker := farmhand()
	t.ok(until_filled(walker), "")
	var saved: Dictionary = land.saved().state
	t.eq(saved.builds[water].water, 50, "in the save")
	t.eq([walker.water, land.state.builds[water].water], [1, 49], "and they carry on with it here")


func test_at_bedtime_tank_water_goes_back(t):
	farm()
	var water := tank(Vector2i(36, 4), 50)
	crop(PATCH)
	var walker := farmhand()
	t.ok(until_filled(walker), "")
	land.staff.put_goods_away()
	t.eq(land.state.builds[water].water, 50, "")


func test_a_shop_crate_open_to_anything_gets_what_the_shop_uses(t):
	farm()
	t.ok(Zones.zone_of(land.state, crate_in) != 0 and Storing.wants(land.state.builds[crate_in], "pumpkins"), "a shop crate open to anything")
	crop(PATCH, true)
	crop(PATCH + Vector2i(1, 0), true, "pumpkins")
	farmhand()
	drive_quiet(90.0)
	t.eq([count(fridge, "radishes"), count(crate_in, "radishes"), count(back, "radishes")], [Things.CROPS.radishes.gives, 0, 0], "radishes for the salads, in the kitchen's fridge")
	t.eq([count(crate_in, "pumpkins"), count(back, "pumpkins")], [0, Things.CROPS.pumpkins.gives], "pumpkins out back")


func test_a_shop_crate_set_up_for_it_gets_the_harvest(t):
	farm()
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["radishes"]}})
	crop(PATCH, true)
	farmhand()
	drive_quiet(90.0)
	t.eq([count(crate_in, "radishes"), count(back, "radishes")], [Things.CROPS.radishes.gives, 0], "")


func test_going_home_the_harvest_goes_in_the_back_store(t):
	farm()
	fill_everything()
	crop(PATCH, true)
	var walker := farmhand()
	drive_quiet(40.0)
	var gives: int = Things.CROPS.radishes.gives
	t.eq(loaded(walker, "radishes"), gives, "held")
	fill(back, {})
	land.state.hour = 16.5
	drive_quiet(0.05)
	t.eq([loaded(walker, "radishes"), count(back, "radishes")], [0, gives], "in the crate out back")
	t.eq(land.state.builds.values().filter(func(b): return Things.is_loose(b.what)).size(), 0, "no pile")


func test_rain_means_no_watering(t):
	farm()
	land.state.forced_weather = {"what": "showers", "from": 0.0, "day": land.state.day}
	var water := tank(Vector2i(36, 4), 50)
	crop(PATCH)
	var walker := farmhand()
	drive_quiet(30.0)
	t.eq(land.state.soil[PATCH].watered, land.state.day - 1, "the rain's done it")
	t.eq([land.state.builds[water].water, walker.get("water", 0)], [50, 0], "")


func test_one_of_us_picking_it_first(t):
	farm()
	crop(PATCH, true)
	var walker := farmhand()
	for i in 400:
		drive_quiet(0.05)
		if walker.get("farm", {}).get("cell") == PATCH:
			break
	t.eq(walker.get("farm", {}).get("cell"), PATCH, "on their way")
	var gathered: int = land.today.gathered.get("radishes", 0)
	land.stand(SAM, Vector2(34.5, 15.5))
	t.eq(land.request(SAM, "tend", {"cell": PATCH, "slot": 0}), "", "")
	drive_quiet(30.0)
	var gives: int = Things.CROPS.radishes.gives
	t.eq(land.today.gathered.get("radishes", 0), gathered + gives, "picked once")
	t.eq([land.state.soil[PATCH], loaded(walker, "radishes"), everywhere("radishes")], [Garden.BARE, 0, 0], "nothing for them")
