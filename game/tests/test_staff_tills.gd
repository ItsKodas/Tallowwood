extends "res://tests/stocking_land.gd"

# One staff member per till, and who could come and serve it.

const AWAY := Vector2(5.5, 30.5)


func drive(seconds: float) -> void:
	drive_staff(seconds)


func test_a_knocked_out_player_could_not_serve(t):
	shop()
	land._spots[SAM] = Plot.middle_of(land.state.builds[counter]) + Vector2(1.0, 0.0)
	t.ok(land.traffic.could_serve(counter), "")
	land.state.people[SAM].out = {"since": 0.0}
	t.ok(not land.traffic.could_serve(counter), "knocked out")
	land.state.people[SAM].out = {}
	land._spots.erase(SAM)
	t.ok(not land.traffic.could_serve(counter), "no spot, and no error")


func test_a_hungry_driver_while_sam_has_no_spot(t):
	shop()
	land._spots.erase(SAM)
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	land.take_changes()
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 180.0), "a ticket")
	t.ok(drive_until(func(): return land.take_changes().any(func(c): return c.do == "bell"), 30.0), "and the bell")


func test_whatevers_needed_in_the_zone_could_serve(t):
	shop()
	land._spots[SAM] = AWAY
	var ash := handy("Ash")
	t.ok(land.traffic.could_serve(counter), "Anywhere covers every zone's tills")
	var other := Zones.zone_of(land.state, till_selling(["pumpkins"], Vector2i(44, 4)))
	land.request(SAM, "staff_set", {"name": "Ash", "fields": {"works_in": other}})
	t.ok(not land.traffic.could_serve(counter), "works in another zone")
	land.request(SAM, "staff_set", {"name": "Ash", "fields": {"works_in": zone}})
	t.ok(land.traffic.could_serve(counter), "")
	ash.carries = "garden_salad"
	t.ok(not land.traffic.could_serve(counter), "carrying a plate")
	ash.carries = ""
	land.change({"do": "prepping", "name": "Ash", "job": {"id": table, "dish": "garden_salad", "left": 30.0, "of": 45.0}})
	t.ok(not land.traffic.could_serve(counter), "in the middle of a lot")
	land.change({"do": "prepping", "name": "Ash", "job": {}})
	ash.till = 999
	t.ok(not land.traffic.could_serve(counter), "working another till")
	ash.erase("till")
	land.state.hour = 20.0
	t.ok(not land.traffic.could_serve(counter), "off shift")


func test_a_till_someone_is_working_is_taken(t):
	shop()
	land._spots[SAM] = AWAY
	var ash := handy("Ash")
	var bo := handy("Bo")
	ash.till = counter
	t.eq([land.staff.works(ash, counter), land.staff.works(bo, counter)], [true, false], "")
	t.ok(Staff.covers(land.state, land.state.staff.Bo, counter), "Bo could, but it's Ash's")


func test_two_counter_hands_at_one_till_one_serves(t):
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.else_roll = 0.9
	var kim := worker("counter", counter, "Kim")
	var lee := worker("counter", counter, "Lee")
	t.eq([land.staff.works(kim, counter), land.staff.works(lee, counter)], [true, false], "the first hired")
	t.eq([Staff.shares_post(land.state, "Lee"), Staff.shares_post(land.state, "Kim")], ["Kim", ""], "")
	drive(5.0)
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	var lee_behind := 0
	for i in int(180.0 / 0.05):
		drive(0.05)
		if Dishes.is_behind(land.state, land.state.builds[counter], lee.at):
			lee_behind += 1
		if land.state.money > 0:
			break
	t.eq([land.state.money, land.state.builds[counter].served_by], [16, "Kim"], "")
	t.eq(lee_behind, 0, "Lee never works it from behind")


func test_no_bell_for_a_till_a_hand_is_coming_to(t):
	shop()
	land._spots[SAM] = AWAY
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	var ash := handy("Ash")
	land.take_changes()
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return land.state.builds[counter].get("waiting", 0) > 0, 180.0), "a queue")
	ash.till = counter
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 180.0), "")
	t.ok(not land.take_changes().any(func(c): return c.do == "bell"), "Ash is on it")


func test_a_plate_goes_back_when_the_till_changes_hands(t):
	shop()
	land._spots[SAM] = AWAY
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	var kim := worker("counter", counter, "Kim")
	var lee := worker("counter", counter, "Lee")
	# Kim's shift starts at 13; until then Lee has the till alone.
	land.state.staff.Kim.start = 13
	land.state.staff.Kim.end = 21
	t.eq(Staff.keeper_of(land.state, counter, land.staff.walkers), "Lee", "Lee alone")
	lee.carries = "garden_salad"
	land.state.hour = 13.5
	t.eq(Staff.keeper_of(land.state, counter, land.staff.walkers), "Kim", "Kim keeps it now")
	drive_quiet(3.0)
	t.eq(lee.carries, "", "Lee's plate is put back")
