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


func sat_visitor() -> Dictionary:
	rest_stop()
	resting()
	drive(40.0)
	land._spots[SAM] = visitor().at + Vector2(1.0, 0.5)
	land._spots[JO] = visitor().at + Vector2(-1.0, 0.5)
	return visitor()


func test_a_chat_by_the_fire(t):
	var one := sat_visitor()
	land._changes.clear()
	t.eq(land.request(SAM, "chat", {"id": one.id}), "", "")
	var heard := land._changes.filter(func(change): return change.do == "chat")
	t.eq(heard.size(), 1, "")
	var lines: Array = heard[0].lines
	t.ok(lines.size() >= 4, "an opening, a topic and a goodbye: %d lines" % lines.size())
	t.ok(not "{me}" in str(lines) and not "{name}" in str(lines), "names all put in")
	t.ok(lines.all(func(line): return line.who in [Chats.ME, RestTalk.name_of(one.id)]), "it's the two of us")
	t.eq(land.request(JO, "chat", {"id": one.id}), RestTalk.TALKING, "one at a time")
	t.ok(one.wait >= RestTalk.LONGEST_CHAT, "they stay for the chat")
	t.eq(land.state.heard.get(JO, []), [heard[0].topic], "Jo was listening")
	land.request(SAM, "chat_over", {"id": one.id})
	t.ok(one.wait < 30.0 and one.chatting == "", "and then they finish up")


func test_too_far_to_chat(t):
	var one := sat_visitor()
	land._spots[SAM] = one.at + Vector2(5.0, 0.0)
	t.eq(land.request(SAM, "chat", {"id": one.id}), Homestead.TOO_FAR, "")


func test_nothing_heard_twice_while_there_is_more(t):
	var one := sat_visitor()
	var at: Vector2 = one.at
	var luck := RandomNumberGenerator.new()
	var heard := []
	var fitting := TalkLines.TOPICS.filter(func(one): return RestTalk.fits(one.get("when", {}), land.state, at, "car"))
	for i in fitting.size():
		var said := RestTalk.chat(land.state, one.at, "car", one.id, SAM, heard, true, luck)
		t.ok(not said.topic in heard, "%s is new" % said.topic)
		heard.append(said.topic)


func test_every_piece_is_written_right(t):
	var moods := ["plain", "happy", "laugh", "cheeky", "surprised", "thinking", "unsure", "sad", "angry"]
	var check := func(lines: Array, check: Callable) -> bool:
		for line in lines:
			if line.has("choices"):
				if not line.choices.all(func(one): return one.mood in moods and check.call(one.get("then", []), check)):
					return false
			elif not (line.who in ["me", "them"] and line.mood in moods and line.says.length() < 120):
				return false
		return true
	for piece in TalkLines.OPENINGS + TalkLines.TOPICS + TalkLines.GOODBYES + TalkLines.AGAIN:
		t.ok(check.call(piece.lines, check), piece.id)
	for piece in TalkLines.REMARKS:
		t.ok(piece.mood in moods and piece.says.length() < 120, piece.id)


func test_the_same_traveller_looks_the_same(t):
	t.eq(RestTalk.look_of(1234), RestTalk.look_of(1234), "")
	t.eq(RestTalk.name_of(1234), RestTalk.name_of(1234), "")


func test_a_picnic_table_seats_two_each_side_facing_in(t):
	start()
	clear_land()
	put("picnic_table", Vector2i(22, 6))
	var seats := Rest.seats(land.state)
	t.eq(seats.size(), 4, "")
	var middle := Vector2(23.0, 7.0)
	for seat in seats:
		t.ok(Vector2.from_angle(seat.facing).dot(middle - seat.at) > 0.0, "facing the table")
		t.ok(seat.front.distance_to(middle) > seat.at.distance_to(middle), "and they get on from behind")


func test_someone_comes_back_with_more(t):
	var one := sat_visitor()
	land.state.regulars = {one.id: {"topic": "t_story_wedding", "day": land.state.day - 1, "kind": "car"}}
	land._changes.clear()
	t.eq(land.request(SAM, "chat", {"id": one.id}), "", "")
	var said: Dictionary = land._changes.filter(func(change): return change.do == "chat")[0]
	t.eq([said.topic, said.is_back], ["a_wedding", true], "picks up where we left off")
	t.eq(land.state.regulars, {}, "and that's the end of it")


func test_who_comes_back(t):
	start()
	land.state.regulars = {77: {"topic": "t_story_wedding", "day": land.state.day - 1, "kind": "caravan"}}
	var car := {"id": 5, "kind": "car"}
	land.traffic._bring_back(car)
	t.eq(car, {"id": 77, "kind": "caravan"}, "same face, same car")
