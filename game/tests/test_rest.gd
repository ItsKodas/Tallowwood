extends "res://tests/helper.gd"


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# A sign with the REST AREA board up, a bench, and a fire in front of it, late at night. Gives the bench's id.
func rest_stop(with_fire := true) -> int:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 21.0
	var sign := build(SAM, "sign", Vector2i(20, 1))
	t_ok = land.request(SAM, "rest_board", {"id": sign, "is_up": true}) == ""
	var bench := build(SAM, "bench", Vector2i(22, 6))
	if with_fire:
		build(SAM, "campfire", Vector2i(22, 8))
	return bench


var t_ok := false


func resting() -> Dictionary:
	var car := land.traffic.add(true, "car")
	car.rests = true
	return car


func visitor() -> Dictionary:
	return land.traffic.shoppers[0] if not land.traffic.shoppers.is_empty() else {}


func put(what: String, cell: Vector2i) -> void:
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}})


func test_what_makes_a_good_spot(t):
	start()
	clear_land()
	var at := Vector2(23.0, 6.5)
	t.eq(Rest.score(land.state, at, 21.0), 0.0, "nothing about")
	put("campfire", Vector2i(22, 8))
	t.near(Rest.score(land.state, at, 21.0), 1.0, "a fire after dark")
	t.near(Rest.score(land.state, at, 12.0), 0.3, "and less by day")
	put("campfire", Vector2i(24, 8))
	put("campfire", Vector2i(20, 8))
	t.near(Rest.score(land.state, at, 21.0), 1.3, "a second counts a little and a third not at all")
	put("lantern", Vector2i(25, 6))
	t.near(Rest.score(land.state, at, 21.0), 1.9, "something different counts in full")
	t.near(Rest.score(land.state, Vector2(23.0, 20.5), 21.0), 0.0, "and none of it from far off")


func test_someone_stops_for_a_rest_and_sits_by_the_fire(t):
	var bench := rest_stop()
	t.ok(t_ok, "the board's up")
	land.traffic.step(1.1)
	t.eq(land.state.rest_open, true, "it's a promise while there's a good free seat")
	resting()
	drive(40.0)
	t.eq(visitor().get("doing", ""), "sitting", "sitting down")
	t.eq(land.state.visitors_on.keys(), [bench], "on the bench")
	t.eq(land.request(SAM, "take_down", {"id": bench}), Homestead.SITTING, "nobody takes it from under them")
	drive(120.0)
	t.eq([land.traffic.shoppers.size(), land.state.visitors_on], [0, {}], "and gone after a while")


func test_nobody_stops_without_somewhere_nice(t):
	rest_stop(false)
	land.traffic.step(1.1)
	t.eq(land.state.rest_open, false, "a bench with nothing about isn't worth it")
	resting()
	drive(40.0)
	t.eq(land.today.stopped, 0, "so nobody stops")


func test_our_seat_comes_first(t):
	var bench := rest_stop()
	resting()
	drive(40.0)
	var place: int = visitor().seat.place
	land._spots[SAM] = Vector2(23.0, 7.0)
	t.eq(land.request(SAM, "sit", {"id": bench, "place": place}), "", "")
	t.ok(land.state.people[SAM].seat.place != place, "the other end, not their place")
	land._spots[JO] = Vector2(23.0, 7.0)
	t.eq(land.request(JO, "sit", {"id": bench, "place": 0}), Homestead.NO_SEATS, "and then it's full")


func test_a_seat_just_for_us(t):
	var bench := rest_stop()
	t.eq(land.request(SAM, "private", {"id": bench, "is_private": true}), "", "")
	land.traffic.step(1.1)
	t.eq(land.state.rest_open, false, "no good seat that's not ours")


func test_the_donation_box(t):
	rest_stop()
	var box := build(SAM, "donation_box", Vector2i(25, 6))
	t.eq(land.request(SAM, "empty_box", {"id": box}), Homestead.EMPTY_BOX, "")
	for i in 3:
		resting()
		drive(150.0)
	var coins: int = land.state.builds[box].coins
	t.ok(coins >= 3 and coins <= 15, "a few coins from each: %d" % coins)
	var money: int = land.state.money
	t.eq(land.request(SAM, "empty_box", {"id": box}), "", "")
	t.eq([land.state.money, land.state.builds[box].coins], [money + coins, 0], "into the wallet")


func test_a_remark_is_about_what_is_there(t):
	start()
	clear_land()
	var luck := RandomNumberGenerator.new()
	var at := Vector2(23.0, 6.5)
	for i in 20:
		t.ok(Rest.remark(land.state, at, 21.0, luck) in ["Bit dark out here, isn't it?", "Cold one tonight. A fire'd go down well."], "a hint in the dark")
	build(SAM, "campfire", Vector2i(22, 8))
	var said := {}
	for i in 30:
		said[Rest.remark(land.state, at, 21.0, luck)] = true
	t.ok(said.keys().all(func(words): return words in Rest.PRAISE.campfire or "Sam" in words), "about the fire, or who built it: %s" % [said.keys()])
	t.ok(said.keys().any(func(words): return "Sam" in words), "sometimes by name")
