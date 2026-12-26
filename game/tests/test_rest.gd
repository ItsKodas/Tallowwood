extends "res://tests/helper.gd"


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# A road sign, a bench, and a fire in front of it, late at night. Gives the bench's id.
func rest_stop(with_fire := true) -> int:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 21.0
	t_ok = build(SAM, "sign", Vector2i(20, 1)) != 0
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
	t.ok(t_ok, "the sign's up")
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


# Every line in one of the lists people speak from, whatever has to be true for it.
func every(lines: Variant) -> Array:
	return Said._with_when(lines).map(func(one): return one[1])


func test_a_remark_is_about_what_is_there(t):
	start()
	clear_land()
	var luck := RandomNumberGenerator.new()
	var at := Vector2(23.0, 6.5)
	for i in 20:
		t.ok(Rest.remark(land.state, at, 21.0, luck) in every(SeatLines.HINTS.dark) + every(SeatLines.HINTS.fire), "a hint in the dark")
	build(SAM, "campfire", Vector2i(22, 8))
	var said := {}
	for i in 30:
		said[Rest.remark(land.state, at, 21.0, luck)] = true
	t.ok(said.keys().all(func(words): return words in every(SeatLines.PRAISE.campfire) or "Sam" in words), "about the fire, or who built it: %s" % [said.keys()])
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
	t.ok(lines.all(func(line): return line.who in [Chats.ME, RestTalk.name_of(land.state, one.id)]), "it's the two of us")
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
	var facts := [TrueNow.facts(land.state, one.at, ["car"])]
	var luck := RandomNumberGenerator.new()
	var heard := []
	var fitting := (TalkLines.TOPICS + StoryLines.STORIES).filter(func(one): return TrueNow.fits(one.when, facts[0]))
	for i in fitting.size():
		var said := RestTalk.chat(land.state, facts, one.id, SAM, heard, true, luck)
		t.ok(not said.topic in heard, "%s is new" % said.topic)
		heard.append(said.topic)


func test_every_piece_is_written_right(t):
	var moods := Moods.ALL.keys()
	var check := func(lines: Array, check: Callable) -> bool:
		for line in lines:
			if line.has("choices"):
				if not line.choices.all(func(one): return one.mood in moods and check.call(one.get("then", []), check)):
					return false
			elif not (line.who in ["me", "them"] and line.mood in moods and line.says.length() < 120):
				return false
		return true
	for piece in TalkLines.OPENINGS + TalkLines.TOPICS + TalkLines.GOODBYES + StoryLines.STORIES + StoryLines.AGAIN:
		t.ok(check.call(piece.lines, check), piece.id)
		t.eq(TrueNow.why_not(piece.get("when", "")), "", piece.id)
	for when: String in TalkLines.REMARKS:
		t.eq(TrueNow.why_not(when), "", when)
		t.ok(TalkLines.REMARKS[when].all(func(line): return line.length() < 120), when)


func test_the_same_traveller_looks_the_same(t):
	t.eq(RestTalk.look_of(1234), RestTalk.look_of(1234), "")
	t.eq(RestTalk.name_of({}, 1234), RestTalk.name_of({}, 1234), "")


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
	land.state.regulars = {one.id: {"topic": "t_story_wedding", "day": land.state.day - 10, "kind": "car"}}
	land._changes.clear()
	t.eq(land.request(SAM, "chat", {"id": one.id}), "", "")
	var said: Dictionary = land._changes.filter(func(change): return change.do == "chat")[0]
	t.eq([said.topic, said.is_back], ["a_wedding", true], "picks up where we left off")
	t.eq(land.state.regulars, {}, "and that's the end of it")


func test_who_comes_back(t):
	start()
	land.state.regulars = {77: {"topic": "t_story_wedding", "day": land.state.day - 10, "kind": "caravan"}}
	var car := {"id": 5, "kind": "car"}
	land.traffic._bring_back(car)
	t.eq(car, {"id": 77, "kind": "caravan"}, "same face, same car")


# Chat lines fit who's saying them.

const FARMING := ["cattle", "paddock", "molasses", "pickers", "big red", "crop"]
const TRADES := ["client", "deck", "sparky"]


# Everything a piece has anyone say, in lower case.
func _all_said(piece: Variant) -> String:
	if piece is Dictionary:
		var out := str(piece.get("says", ""))
		for field in ["lines", "choices", "then"]:
			out += " " + _all_said(piece.get(field, []))
		return out.to_lower()
	if piece is Array:
		return " ".join(piece.map(func(one): return _all_said(one)))
	return ""


# A piece's when, or for a follow-up, the when of the topic it follows.
func _when_of(piece: Dictionary) -> String:
	if piece.has("after"):
		for topic in TalkLines.TOPICS + StoryLines.STORIES:
			if topic.id == piece.after:
				return topic.when
	return piece.when


func test_lines_fit_the_kind(t):
	var car := RegEx.create_from_string("\\bcar\\b")
	var remarks := []
	for when: String in TalkLines.REMARKS:
		for line: String in TalkLines.REMARKS[when]:
			remarks.append({"id": line, "when": when, "lines": [{"who": "them", "says": line}]})
	for list in [TalkLines.OPENINGS, TalkLines.TOPICS, StoryLines.STORIES, TalkLines.GOODBYES, remarks, StoryLines.AGAIN]:
		for piece: Dictionary in list:
			var said := _all_said(piece)
			var when := _when_of(piece)
			if FARMING.any(func(word): return word in said):
				t.ok("farmer" in when.split(" "), "%s: farming" % piece.id)
			if TRADES.any(func(word): return word in said):
				t.ok("tradie" in when.split(" "), "%s: a trade" % piece.id)
			if car.search(said) != null:
				t.ok(not TrueNow.fits(_only_who(when), {"semi": true, "trucker": true}), "%s: a car" % piece.id)


# What a when asks about whoever's speaking, and nothing else.
func _only_who(when: String) -> String:
	return " ".join(Array(when.split(" ", false)).filter(func(any): return Array(any.trim_prefix("!").split("|")).all(func(word): return word in TrueNow.WHO)))


func test_a_trucker_never_says_the_car(t):
	start()
	var car := RegEx.create_from_string("\\bcar\\b")
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i in 300:
		land.state.hour = float(i % 24)
		var said := RestTalk.chat(land.state, [TrueNow.facts(land.state, Vector2(20.5, 5.5), ["semi", "trucker"])], 100 + i, SAM, [], i % 2 == 0, luck)
		var text := _all_said(said.lines)
		if car.search(text) != null:
			t.ok(false, "said: %s" % text)
			return
	t.ok(true, "never")


func test_everyone_has_something_to_say(t):
	start()
	var at := Vector2(20.5, 5.5)
	for vehicle_kind: String in Kinds.IN:
		for kind: String in Kinds.IN[vehicle_kind]:
			for hour in [2.0, 7.0, 13.0, 21.0]:
				land.state.hour = hour
				for met: String in ["first", "back"]:
					for doing: String in ["sitting", "waiting", "eating"]:
						var are := TrueNow.facts(land.state, at, [vehicle_kind, kind, met, doing])
						var fit := func(piece: Dictionary) -> bool: return TrueNow.fits(piece.when, are)
						var lists := {"OPENINGS": TalkLines.OPENINGS, "TOPICS": TalkLines.TOPICS, "GOODBYES": TalkLines.GOODBYES}
						for list: String in lists:
							t.ok(lists[list].any(fit), "%s off a %s at %d, %s and %s: %s" % [kind, vehicle_kind, hour, met, doing, list])


# A line only says who it's for so it fits; that never makes it come up more often.
func test_tags_dont_change_odds(t):
	var plain := {"id": "plain", "when": ""}
	var tagged := {"id": "tagged", "when": "!semi farmer"}
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var tags := 0
	for i in 4000:
		tags += 1 if Said.choose({}, 0.0, [plain, tagged], [{"farmer": true}], luck).id == "tagged" else 0
	t.ok(tags > 1800 and tags < 2200, "%d of 4000" % tags)


func _hints_at(at: Vector2, hour: float) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var said := {}
	for i in 200:
		said[Rest.remark(land.state, at, hour, luck)] = true
	return said


# Whether any of these was a hint of this kind.
func says(said: Dictionary, hint: String) -> bool:
	return every(SeatLines.HINTS[hint]).any(func(line): return said.has(line))


func test_an_awning_quiets_the_sun(t):
	# A bench on bare ground at noon, with no tree: over 200 lucks, remark gives one of SeatLines.HINTS.sun at least once. With a
	# canvas_awning 1 tile from the seat: never HINTS.sun, and Rest.score is unchanged. With it 3 tiles away: HINTS.sun
	# comes again.
	start([SAM])
	clear_land()
	put("bench", Vector2i(22, 6))
	var seat: Vector2 = Rest.seats(land.state, true)[0].at
	var said := _hints_at(seat, 12.0)
	t.ok(says(said, "sun"), "the sun's fierce: %s" % [said.keys()])
	t.ok(said.keys().all(func(words): return words in every(SeatLines.HINTS.colour) + every(SeatLines.HINTS.sun) + every(SeatLines.HINTS.water)), "%s" % [said.keys()])
	var score := Rest.score(land.state, seat, 12.0)
	var awning: int = land.state.next_id
	land.change({"do": "build", "id": awning, "build": {"what": "canvas_awning", "cell": Vector2i(22, 7), "turn": 0, "left": 0, "by": ""}})
	var far := Plot.far_from(seat, Plot.area(land.state.builds[awning]))
	t.ok(far <= Rest.AWNING_SHADES, "within a tile: %s" % far)
	said = _hints_at(seat, 12.0)
	t.ok(not says(said, "sun"), "never the sun: %s" % [said.keys()])
	t.ok(says(said, "colour") and says(said, "water"), "the other hints still come: %s" % [said.keys()])
	t.near(Rest.score(land.state, seat, 12.0), score, "and it counts for nothing")
	land.change({"do": "build", "id": awning, "build": null})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "canvas_awning", "cell": Vector2i(22, 9), "turn": 0, "left": 0, "by": ""}})
	far = Plot.far_from(seat, Plot.area(land.state.builds[land.state.next_id - 1]))
	t.ok(far > Rest.AWNING_SHADES + 1.0, "3 tiles off: %s" % far)
	t.ok(says(_hints_at(seat, 12.0), "sun"), "the sun again")
