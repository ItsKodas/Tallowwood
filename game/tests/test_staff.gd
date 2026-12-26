extends "res://tests/kitchen_land.gd"


func drive_all(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)


# The end of the day, then the next one, by food's clock. Gives how many went rotten.
func night() -> int:
	Ages.set_clock(land.state)
	var rotted := land.kitchen.spoil()
	land.state.day += 1
	Ages.set_clock(land.state)
	return rotted


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func sign_up() -> int:
	return put("help_wanted", Vector2i(18, 7))


# Someone pulls in, waits by the sign and asks.
func applicant() -> Dictionary:
	land.staff._until_applicant = 0.0
	for i in 600:
		drive_all(0.5)
		if not land.state.get("applicant", {}).is_empty():
			return land.state.applicant
	return {}


func test_someone_asks_for_work(t):
	kitchen()
	sign_up()
	var app := applicant()
	t.ok(not app.is_empty(), "someone's waiting by the sign")
	t.ok(land._changes.any(func(one): return one.do == "says" and one.words in StaffLines.ASKS), "and asks")
	land._spots[SAM] = land.traffic.shopper(app.id).at
	t.eq(land.request(SAM, "chat", {"id": app.id}), "", "talk to them")
	var lines: Array = land._changes.filter(func(one): return one.do == "chat").back().lines
	t.ok(lines.back().choices.any(func(choice): return choice.get("does", "") == "hire"), "with a Hire choice")


func test_nobody_asks_without_a_sign(t):
	kitchen()
	land.staff._until_applicant = 0.0
	drive_all(60.0)
	t.eq(land.state.get("applicant", {}), {}, "")


# The sign is remembered between steps, so it must be seen as it goes up, is finished, moves and comes down.
func test_the_sign_is_seen_as_it_comes_and_goes(t):
	kitchen()
	var staff: Staff = land.staff
	t.eq(staff._sign(), 0, "no sign")
	var sign := sign_up()
	t.eq(staff._sign(), sign, "up")
	land.set_build(sign, {"left": 2})
	t.eq(staff._sign(), 0, "not finished")
	land.set_build(sign, {"left": 0})
	t.eq(staff._sign(), sign, "finished")
	land.set_build(sign, {"cell": Vector2i(20, 7)})
	t.eq(staff._sign(), sign, "moved")
	land.change({"do": "build", "id": sign, "build": null})
	t.eq(staff._sign(), 0, "taken down")
	var again := sign_up()
	t.eq(staff._sign(), again, "another")
	t.ok(not applicant().is_empty(), "and someone comes to it")


# _applicants looks for the sign every step. On a land of 6,000 builds with none, going through them all took about 1 ms a
# step; remembered, it's a few microseconds. The best of five, and a bar far above that, so a busy PC doesn't fail it.
func test_looking_for_the_sign_is_quick(t):
	kitchen()
	var state := land.state
	for i in 3000:
		state.builds[state.next_id + i] = {"what": "crate", "cell": Vector2i(-50, -50), "turn": 0, "left": 0, "slots": Bag.empty(4)}
	state.next_id += 3000
	Zones.builds_changed()
	land.staff._sign()
	var warm := 1 << 30
	for i in 5:
		var began := Time.get_ticks_usec()
		land.staff._applicants(0.05)
		warm = mini(warm, Time.get_ticks_usec() - began)
	print("  the Help Wanted look took %d us warm, %d builds" % [warm, state.builds.size()])
	t.ok(warm < 100, "warm under 100 us: %d us" % warm)


# Someone hired. New hires do Whatever's needed; unless that's the job asked for, they're then given it at the counter, so
# the Counter tests stay Counter tests.
func hired(job := "counter") -> String:
	var app := applicant()
	land._spots[SAM] = land.traffic.shopper(app.id).at
	t_hire = land.request(SAM, "hire", {"id": app.id})
	var name: String = land.state.staff.keys()[0] if not land.state.get("staff", {}).is_empty() else ""
	if name != "" and job != "needed":
		var why := land.request(SAM, "staff_set", {"name": name, "fields": {"job": job, "post": counter}})
		assert(why == "", why)
	return name


var t_hire := ""


func test_new_hires_do_whatevers_needed_anywhere(t):
	kitchen()
	sign_up()
	var name := hired("needed")
	t.eq(t_hire, "", "")
	var one: Dictionary = land.state.staff[name]
	t.eq([one.job, one.post, one.works_in, Staff.hours_of(one)], ["needed", 0, Staff.ANYWHERE, 8], "Whatever's needed, Anywhere, for eight hours")
	t.eq(land.state.applicant, {}, "nobody waiting now")
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	drive_all(20.0)
	land.traffic.add_hungry(["garden_salad"])
	for i in 2400:
		if land.today.sold.has("garden_salad"):
			break
		drive_all(0.05)
	t.ok(land.today.sold.has("garden_salad"), "a hungry driver's served")
	t.eq(land.state.builds[counter].served_by, name, "by them")


func test_staff_serve_from_the_fridge(t):
	kitchen()
	sign_up()
	var name := hired()
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	drive_all(20.0)
	var money: int = land.state.money
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive_all(90.0)
	t.eq(land.state.money, money + 8, "they served it")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 4, "")
	t.eq(land.state.builds[counter].served_by, name, "")


func test_staff_fetch_the_old_plate_first(t):
	kitchen()
	sign_up()
	hired()
	land._spots[SAM] = Vector2(30.0, 3.0)
	# One salad from yesterday and four made today.
	Ages.set_clock(land.state)
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	night()
	var slots: Array = land.state.builds[fridge].slots.duplicate(true)
	Bag.put(slots, "garden_salad", 4)
	land.set_build(fridge, {"slots": slots})
	drive_all(20.0)
	var money: int = land.state.money
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive_all(90.0)
	t.eq(land.state.money, money + 8, "they served one")
	t.eq(night(), 0, "yesterday's")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 4, "")
	_reset()


func test_staff_put_a_plate_back_as_old_as_it_was(t):
	kitchen()
	Ages.set_clock(land.state)
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	night()
	var walker := {"name": "Kim", "fridge": fridge, "dish": "garden_salad", "at": Vector2(21.0, 11.5), "facing": 0.0, "carries": "", "wait": 0.0}
	land.staff._take_plate(walker)
	t.eq([walker.carries, walker.plate.day < Ages.today, Bag.count(land.state.builds[fridge].slots, "garden_salad")], ["garden_salad", true, 0], "")
	land.staff._put_back(walker)
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 1, "")
	t.eq(night(), 1, "still yesterday's")
	_reset()


# Someone fetching a plate from the fridge, who has it in their hands.
func fetched(name: String) -> Dictionary:
	var walker := {"name": name, "fridge": fridge, "dish": "garden_salad", "at": Vector2(21.0, 11.5), "facing": 0.0, "carries": "", "wait": 0.0}
	land.staff.walkers.append(walker)
	land.staff._take_plate(walker)
	return walker


func rotted_tonight() -> int:
	land.take_changes()
	land.end_day()
	return land.take_changes().filter(func(one): return one.do == "morning").back().report.rotted


func test_plates_staff_carry_at_bedtime_go_back(t):
	kitchen()
	# One salad from yesterday and one made today, both in someone's hands.
	Ages.set_clock(land.state)
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	night()
	var slots: Array = land.state.builds[fridge].slots.duplicate(true)
	Bag.put(slots, "garden_salad", 1)
	land.set_build(fridge, {"slots": slots})
	t.eq([fetched("Kim").carries, fetched("Lee").carries], ["garden_salad", "garden_salad"], "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 0, "")
	t.eq(rotted_tonight(), 1, "yesterday's went back and rotten")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), Bag.count(land.state.builds[fridge].slots, Ages.ROTTEN)], [1, 1], "today's went back and keeps")
	_reset()


# It goes rotten where they are, as it would have tonight anyway, and it's on the card.
func test_a_plate_with_nowhere_to_go_at_bedtime_goes_rotten_beside_them(t):
	kitchen()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	var walker := fetched("Kim")
	land.change({"do": "build", "id": fridge, "build": null})
	t.eq(rotted_tonight(), 1, "")
	t.eq(walker.carries, "", "")
	var piles: Array = land.state.builds.values().filter(func(build): return build.what == "pile" and build.slots[0] != null and build.slots[0].item == Ages.ROTTEN)
	t.eq(piles.map(func(pile): return pile.slots[0].count), [1], "a pile of rotten food")
	if piles.size() == 1:
		t.ok(Plot.far_from(Vector2(21.0, 11.5), Plot.area(piles[0])) < 2.0, "beside where they stood")
	_reset()


func test_a_plate_with_nowhere_to_go_at_bedtime_goes_rotten_into_storage(t):
	kitchen()
	var crate := put("crate", Vector2i(34, 16))
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	fetched("Kim")
	land.change({"do": "build", "id": fridge, "build": null})
	t.eq(rotted_tonight(), 1, "")
	t.eq(Bag.count(land.state.builds[crate].slots, Ages.ROTTEN), 1, "in the crate, far as it is")
	t.ok(not land.state.builds.values().any(func(build): return build.what == "pile"), "no pile")
	_reset()


func test_players_come_first(t):
	kitchen()
	sign_up()
	var name := hired()
	land._spots[SAM] = Vector2(30.0, 3.0)
	drive_all(20.0)
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	drive_all(10.0)
	t.ok(not Dishes.is_behind(land.state, land.state.builds[counter], land.staff.spot_of(name)), "stepped aside")
	land._spots[SAM] = Vector2(30.0, 3.0)
	drive_all(15.0)
	t.ok(Dishes.is_behind(land.state, land.state.builds[counter], land.staff.spot_of(name)), "and back again")


func test_staff_make_whats_low(t):
	kitchen()
	sign_up()
	var name := hired()
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.request(SAM, "staff_set", {"name": name, "fields": {"job": "prep"}})
	t.eq(land.request(SAM, "staff_set", {"name": name, "fields": {"post": counter}}), Staff.WRONG_POST, "")
	t.eq(land.request(SAM, "staff_set", {"name": name, "fields": {"post": table}}), "", "")
	# What they make with is in the crate by the table.
	var crate := put("crate", Vector2i(19, 9))
	land.set_build(crate, {"slots": [{"item": "lettuces", "count": 4}, {"item": "tomatoes", "count": 4}, {"item": "radishes", "count": 4}, null]})
	drive_all(Dishes.PREP_SECONDS * Dishes.STAFF_SLOWER + 10.0)
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "a lot of salads, slower than us")
	t.eq(Bag.count(land.state.builds[crate].slots, "lettuces"), 3, "")


func test_hours(t):
	kitchen()
	sign_up()
	var name := hired()
	t.eq(land.request(SAM, "staff_set", {"name": name, "fields": {"start": 6, "end": 18}}), Staff.TOO_LONG, "")
	t.eq(land.request(SAM, "staff_set", {"name": name, "fields": {"start": 22, "end": 4}}), "", "overnight is fine")
	t.ok(Staff.is_on(land.state.staff[name], 23.5) and Staff.is_on(land.state.staff[name], 2.0) and not Staff.is_on(land.state.staff[name], 12.0), "")


func test_they_go_home_after_their_hours(t):
	kitchen()
	sign_up()
	var name := hired()
	land._spots[SAM] = Vector2(30.0, 3.0)
	drive_all(10.0)
	land.state.hour = float(land.state.staff[name].end) + 0.5
	drive_all(40.0)
	t.eq(land.staff.walkers.size(), 0, "gone home")
	t.ok(not land.traffic.vehicles.any(func(one): return one.get("staff", "") == name and one.doing == Traffic.PARKED), "their car left")


func test_wages_at_the_end_of_the_day(t):
	kitchen()
	sign_up()
	var name := hired()
	land.state.staff[name].worked = 3.0
	land.change({"do": "money", "money": 100})
	t.eq(land.staff.pay(), {"paid": 3 * Staff.WAGE, "left": []}, "")
	t.eq(land.state.money, 100 - 3 * Staff.WAGE, "")
	land.state.staff[name].worked = 3.0
	land.change({"do": "money", "money": 3 * Staff.WAGE - 1})
	t.eq(land.staff.pay().left.size(), 1, "can't pay, so they go")
	t.eq(land.state.get("staff", {}), {}, "")


func test_four_at_most(t):
	kitchen()
	sign_up()
	hired()
	for i in 3:
		land.change({"do": "staff", "name": "Other %d" % i, "staff": {"look": 5 + i, "job": "prep", "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.staff._until_applicant = 0.0
	drive_all(60.0)
	t.eq(land.state.get("applicant", {}), {}, "nobody else asks")
	land.state.applicant = {"id": 77, "name": "Late", "sign": 0}
	t.eq(land.staff.hire(SAM, 77), "There's four working here already.", "the fifth is turned away")
	t.eq(Staff.FULL, "There's four working here already.", "")


func test_let_go(t):
	kitchen()
	sign_up()
	var name := hired()
	t.eq(land.request(SAM, "let_go", {"name": name}), "", "")
	t.eq(land.state.get("staff", {}), {}, "")
	drive_all(30.0)
	t.eq(land.staff.walkers.size(), 0, "")


func test_turned_down_they_go_and_dont_come_back(t):
	kitchen()
	sign_up()
	var app := applicant()
	var shopper := land.traffic.shopper(app.id)
	shopper.wait = 0.0
	drive_all(60.0)
	t.eq(land.state.get("applicant", {}), {}, "gave up waiting")
	land.staff._until_applicant = 1e9
	drive_all(60.0)
	t.ok(land.traffic.shopper(app.id).is_empty(), "and didn't come back")


func test_hired_car_stops_applying(t):
	kitchen()
	sign_up()
	hired()
	t.ok(not land.traffic.vehicles.any(func(one): return one.has("applying")), "")


func test_we_take_over_the_prep_table(t):
	kitchen()
	sign_up()
	var name := hired()
	land.request(SAM, "staff_set", {"name": name, "fields": {"job": "prep", "post": table}})
	land._spots[SAM] = Vector2(30.0, 3.0)
	var crate := put("crate", Vector2i(19, 9))
	land.set_build(crate, {"slots": [{"item": "lettuces", "count": 8}, {"item": "tomatoes", "count": 8}, {"item": "radishes", "count": 8}, null]})
	for i in 60:
		drive_all(0.5)
		if land.state.prepping.has(name):
			break
	t.ok(land.state.prepping.has(name), "they're making some")
	land._spots[SAM] = Vector2(21.0, 8.6)
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "we come first")
	t.ok(not land.state.prepping.has(name), "")


func test_no_bell_while_staff_serve(t):
	kitchen()
	sign_up()
	hired()
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	drive_all(20.0)
	land.traffic.add_hungry(["garden_salad"])
	drive_all(60.0)
	t.ok(not land._changes.any(func(one): return one.do == "bell"), "")


func test_bell_when_staff_have_nothing_to_fetch(t):
	kitchen()
	sign_up()
	hired()
	land._spots[SAM] = Vector2(30.0, 3.0)
	drive_all(20.0)
	land.traffic.add_hungry(["garden_salad"])
	drive_all(60.0)
	t.ok(land._changes.any(func(one): return one.do == "bell"), "")


func test_a_reload_clears_the_counter(t):
	kitchen()
	land.set_build(counter, {"ticket": {"id": 5, "dish": "garden_salad"}, "waiting": 2, "served_by": SAM})
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq([land.state.builds[counter].get("ticket"), land.state.builds[counter].get("waiting", 0)], [null, 0], "")


func test_staff_still_wait_out_the_bar(t):
	kitchen()
	sign_up()
	var name := hired()
	land.request(SAM, "staff_set", {"name": name, "fields": {"job": "prep", "post": table}})
	land._spots[SAM] = Vector2(30.0, 3.0)
	var crate := put("crate", Vector2i(19, 9))
	land.set_build(crate, {"slots": [{"item": "lettuces", "count": 8}, {"item": "tomatoes", "count": 8}, {"item": "radishes", "count": 8}, null]})
	for i in 600:
		drive_all(0.05)
		if land.state.prepping.has(name):
			break
	var job: Dictionary = land.state.prepping.get(name, {})
	t.ok(job.has("left") and not job.get("by_hand", false), "on the bar")
	drive_all(Dishes.PREP_SECONDS * Dishes.STAFF_SLOWER + 0.2)
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "made on their own")


func test_we_take_over_by_hand(t):
	kitchen()
	sign_up()
	var name := hired()
	land.request(SAM, "staff_set", {"name": name, "fields": {"job": "prep", "post": table}})
	land._spots[SAM] = Vector2(30.0, 3.0)
	var crate := put("crate", Vector2i(19, 9))
	land.set_build(crate, {"slots": [{"item": "lettuces", "count": 8}, {"item": "tomatoes", "count": 8}, {"item": "radishes", "count": 8}, null]})
	for i in 60:
		drive_all(0.5)
		if land.state.prepping.has(name):
			break
	land._spots[SAM] = Vector2(21.0, 8.6)
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "")
	t.ok(land.state.prepping[SAM].get("by_hand", false), "ours is by hand")
	drive_all(5.0)
	t.ok(not land.state.prepping.has(name), "they've stepped aside")


# Parked cars along the strip, one every few tiles from `from` to `to`, to fill it.
func fill_strip(from: float, to: float) -> void:
	var at := from
	while at <= to:
		var car := land.traffic.add(true, "car")
		car.merge({"doing": Traffic.PARKED, "y": Plot.LAYBY, "x": at, "spot": at, "speed": 0.0, "rests": false, "wants": []}, true)
		at += 4.0


func a_hand_arriving() -> Dictionary:
	land.change({"do": "staff", "name": "Mo", "by": SAM, "is_new": true, "staff": {"look": 901, "job": "needed", "works_in": Staff.ANYWHERE, "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.state.hour = 9.0
	var car := land.traffic.add(true, "car")
	car.merge({"id": 901, "staff": "Mo", "rests": false, "wants": []}, true)
	return car


func test_a_hand_with_no_spot_near_parks_anywhere_by_the_road(t):
	kitchen()
	sign_up()
	var by: float = Plot.middle_of(land.state.builds[land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "help_wanted")[0]]).x
	fill_strip(by - 24.0, by + 24.0)
	var car := a_hand_arriving()
	t.eq(land.traffic.places_for(car, Vector2(by, 0.0), by), [], "nothing free near the sign")
	for i in 1200:
		land.traffic.step(0.05)
		if car.doing == Traffic.PARKED:
			break
	t.eq(car.doing, Traffic.PARKED, "the hand's car parked")
	t.ok(absf(car.spot - by) > 20.0 and car.bay == 0, "on a roadside spot further off (%.1f)" % car.spot)
	t.ok(not land.state.staff.Mo.has("no_park"), "so no complaint")


func test_a_hand_with_no_spot_anywhere_says_so_on_their_card(t):
	kitchen()
	sign_up()
	fill_strip(4.0, Plot.SIZE.x - 4.0)
	var car := a_hand_arriving()
	for i in 1200:
		land.traffic.step(0.05)
		if car.has("passes"):
			break
	t.ok(car.has("passes") and car.doing == Traffic.DRIVING, "the car drove on")
	t.eq(land.state.staff.Mo.get("no_park", false), true, "and the card knows")
