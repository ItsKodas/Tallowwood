extends "res://tests/helper.gd"

# What the stop hears about Tallowwood: who went, what came back, what's new at Bert's, and drivers asking who found a find.

# Ten players with the longest names there can be, in the widest letters.
const LONG := ["WWWWWWWWWWWWWWWA", "WWWWWWWWWWWWWWWB", "WWWWWWWWWWWWWWWC", "WWWWWWWWWWWWWWWD", "WWWWWWWWWWWWWWWE",
	"WWWWWWWWWWWWWWWF", "WWWWWWWWWWWWWWWG", "WWWWWWWWWWWWWWWH", "WWWWWWWWWWWWWWWI", "WWWWWWWWWWWWWWWJ"]
# Three kinds with the longest names, each way, for the widest back lines.
const THREE_CARRIED := {"strawberry_runners": 20, "find_tractor_seat": 20, "find_water_bag": 20}
const THREE_COMING := {"board_roos": 1, "find_enamel_sign": 1, "pot_frangipani": 1}


func test_names_read_naturally(t):
	t.eq(TownWords.names([]), "")
	t.eq(TownWords.names(["Sam"]), "Sam")
	t.eq(TownWords.names(["Sam", "Jo"]), "Sam and Jo")
	t.eq(TownWords.names(["Sam", "Jo", "Kim"]), "Sam, Jo and Kim")
	t.eq(TownWords.names(["Sam", "Jo", "Kim", "Al"]), "Sam, Jo, Kim and 1 other")
	t.eq(TownWords.names(["A", "B", "C", "D", "E"]), "A, B, C and 2 others")
	t.eq(TownWords.names(LONG), "%s, %s, %s and 7 others" % LONG.slice(0, 3))


func test_back_from_town(t):
	t.eq(TownWords.back("Koda", {"carried": {"neon_star": 1}, "coming": {}}), "Koda's back from town with a neon star.")
	t.eq(TownWords.back("Koda", {"carried": {"neon_star": 1}, "coming": {"find_bowser": 1}}),
		"Koda's back from town with a neon star. An old bowser's coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {}}), "Koda's back from town.")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {"board_welcome": 1, "find_mile_post": 1}}),
		"Koda's back from town. A WELCOME board and an old mile post are coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": {"neon_leaf": 2, "neon_star": 1}, "coming": {}}),
		"Koda's back from town with 2 neon gum leaves and a neon star.")
	t.eq(TownWords.back("Koda", {"carried": {"neon_star": 1, "find_cream_can": 1, "find_kero_lamp": 1, "old_milk_crate": 2}, "coming": {}}),
		"Koda's back from town with a neon star, a cream can and 3 more things.")
	t.eq(TownWords.things({"old_milk_crate": 2, "old_enamel_jug": 2}), "2 milk crates and 2 enamel jugs")


# A cab home never says more than News shows: three buyers' lines at most, and one for everyone else, all named.
func test_a_full_cab_home_fits_the_news(t):
	var trips := {}
	for i in 5:
		trips[LONG[i * 2]] = {"carried": {"neon_star": 1}, "coming": {}}
	var lines := TownWords.home_lines(LONG, trips)
	t.ok(lines.size() <= News.MOST, "%d lines" % lines.size())
	for i in 3:
		t.ok(TownWords.back(LONG[i * 2], trips[LONG[i * 2]]) in lines, "%s's line" % LONG[i * 2])
	t.eq(lines[-1], "%s are back from town." % TownWords.names(LONG.filter(func(name): return not name in [LONG[0], LONG[2], LONG[4]])), "")
	# Everyone's named: the buyers in their own lines, and the rest, up to three of them by name, then how many others.
	t.eq(lines[-1].count(" and 4 others"), 1, "the other seven")
	t.eq(TownWords.home_lines([SAM, JO], {SAM: {"carried": {}, "coming": {"find_bowser": 1}}}), ["Sam's back from town. An old bowser's coming tomorrow.", "Jo's back from town."])
	t.eq(TownWords.home_lines([SAM, JO, "Kim"], {}), ["Sam, Jo and Kim are back from town."])
	t.eq(TownWords.home_lines([SAM], {}), ["Sam's back from town."])
	t.eq(TownWords.home_lines([], {}), [])


func test_whats_new_at_berts_and_the_town(t):
	t.eq(TownWords.at_berts(["find_bowser"]), "Bert's got a new thing in.")
	t.eq(TownWords.at_berts(["find_bowser", "find_cream_can"]), "Bert's got 2 new things in.")
	t.eq(TownWords.town_news(), "Wal's Cabs runs to Tallowwood now. Ring him from your phone.")
	t.eq(TownWords.join_note(["Sam", "Jo"], 10.0), "Sam and Jo are in town. Ring Wal's Cabs on your phone to join them.")
	t.eq(TownWords.join_note(["Sam", "Jo"], 16.0), "Sam and Jo are in town. It's too late to ring for a cab there today.")
	t.eq(TownWords.join_note(["Sam"], 16.0, false, Mine.IN_MINE), "Sam's at the mine. Ring Wal's Cabs on your phone to go too.", "the mine's later")
	t.eq(TownWords.join_note(["Sam"], 10.0), "Sam's in town. Ring Wal's Cabs on your phone to go too.")
	t.eq(TownWords.join_note([], 10.0), "")
	# With Wal's cab waiting already, ringing's refused, so the note says where it is.
	t.eq(TownWords.join_note(["Sam", "Jo"], 10.0, true), "Sam and Jo are in town. Wal's cab is waiting by the highway.")
	t.eq(TownWords.join_note(["Sam"], 10.0, true), "Sam's in town. Wal's cab is waiting by the highway.")
	t.eq(TownWords.join_note(["Sam"], 16.0, true), "Sam's in town. Wal's cab is waiting by the highway.", "after four too")


func test_found_by_and_the_pallet(t):
	var state := {"town": {"found": {"find_bowser": {"by": SAM, "day": 2}}}}
	t.eq(TownWords.found_by(state, "find_bowser"), "Found by Sam")
	t.eq(TownWords.found_by(state, "find_cream_can"), "", "nobody's found it")
	t.eq(TownWords.found_by(state, "neon_star"), "", "not a find")
	t.eq(TownWords.found_by(state, "bench"), "", "not from town at all")
	t.eq(TownWords.pallet([SAM, JO]), "From town: Sam and Jo")
	t.eq(TownWords.pallet([SAM]), "From town: Sam")


# Each line goes to the players it's about, wherever they are.
func test_who_hears_the_cab(t):
	var coming := {"do": "taxi", "what": "coming", "cab": "out", "by": SAM, "riders": []}
	t.eq(TownWords.taxi(coming, JO), "Sam rang Wal's Cabs for town. The cab's on its way.")
	t.eq(TownWords.taxi(coming, SAM), "", "Sam rang")
	t.eq(TownWords.taxi(coming, JO, Town.IN_TOWN), "", "only at the stop")
	var leaving := {"do": "taxi", "what": "leaving", "cab": "out", "by": SAM, "riders": [SAM]}
	t.eq(TownWords.taxi(leaving, JO), "Wal's leaving for town in 10 seconds.")
	t.eq(TownWords.taxi(leaving, SAM, Town.RIDING), "", "the strip tells the riders")
	t.eq(TownWords.taxi(leaving, "Kim", Town.IN_TOWN), "", "")
	t.eq(TownWords.taxi(leaving.merged({"cab": "home"}, true), JO, Town.IN_TOWN), "", "not for the cab home")
	var left := {"do": "taxi", "what": "left", "cab": "out", "by": SAM, "riders": [SAM, JO]}
	t.eq(TownWords.taxi(left, "Kim"), "Sam and Jo went to town.")
	t.eq(TownWords.taxi(left, "Kim", Town.IN_TOWN), "Sam and Jo went to town.", "wherever they are")
	t.eq(TownWords.taxi(left, JO, Town.RIDING), "", "apart from the riders")
	t.eq(TownWords.taxi(left.merged({"cab": "home"}, true), "Kim"), "", "a cab home has back()")
	for what in ["here", "in_town", "home"]:
		for me in [SAM, JO]:
			t.eq(TownWords.taxi({"do": "taxi", "what": what, "cab": "out", "by": SAM, "riders": [SAM]}, me), "", "%s has no line" % what)


# A finished find, set down near a bench.
func put_town(what: String, cell: Vector2i, left := 0) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": left, "by": ""}})
	return id


func made(what: String, cell: Vector2i, by: String) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": by}})
	return id


func found(item: String, by: String) -> void:
	var town: Dictionary = land.state.town.duplicate(true)
	town.found[item] = {"by": by, "day": land.state.day}
	land.change({"do": "town", "town": town})


func seat_of(id: int) -> Vector2:
	for seat in Rest.seats(land.state, true):
		if seat.id == id:
			return seat.at
	return Vector2.INF


# What's said about SAM's old bowser, or when nobody's known to have found it.
func find_lines(is_known := true) -> Array:
	return (SeatLines.FINDS + (SeatLines.FINDS_BY if is_known else [])).map(func(line): return line.replace("{the}", "the old bowser").replace("{a}", "an old bowser").replace("{by}", "Sam"))


# Every line in one of the lists people speak from, whatever has to be true for it.
func every(lines: Variant) -> Array:
	return Said._with_when(lines).map(func(one): return one[1])


func test_drivers_ask_who_found_it(t):
	# A finished find_bowser found by SAM beside a bench: find_remark is one of them, with "the old bowser" and "Sam".
	start([SAM, JO])
	clear_land()
	var seat := seat_of(made("bench", Vector2i(22, 6), JO))
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var choose := func(lines: Array) -> String: return lines[luck.randi() % lines.size()]
	t.eq(Rest.find_remark(land.state, seat, choose), "", "no find nearby")
	var bowser := put_town("find_bowser", Vector2i(25, 6))
	found("find_bowser", SAM)
	var said := {}
	for i in 300:
		said[Rest.find_remark(land.state, seat, choose)] = true
	t.eq(said.keys().filter(func(words): return not words in find_lines()), [], "only those")
	t.eq(said.size(), find_lines().size(), "each of them now and then: %s" % [said.keys()])
	# Found by someone who isn't known here any more: who found it is the question.
	found("find_bowser", "Zed")
	for i in 20:
		t.eq(Rest.find_remark(land.state, seat, choose) in find_lines(false), true, "never names someone unknown")
	t.ok(range(20).map(func(_i): return Rest.find_remark(land.state, seat, choose)).all(func(words): return not "Zed" in words), "")
	# Too far, or still being set up: nothing.
	land.change({"do": "build", "id": bowser, "build": null})
	put_town("find_bowser", Vector2i(22 + int(Rest.WITHIN) + 4, 6))
	t.eq(Rest.find_remark(land.state, seat, choose), "", "too far")
	put_town("find_cream_can", Vector2i(24, 6), 1)
	t.eq(Rest.find_remark(land.state, seat, choose), "", "not finished")
	# Lorna's things and ordinary pieces aren't finds.
	put_town("neon_star", Vector2i(24, 8))
	put_town("old_milk_crate", Vector2i(20, 8))
	t.eq(Rest.find_remark(land.state, seat, choose), "", "only finds")


# A road sign, SAM's bench and SAM's bowser beside it, at noon, with nobody coming.
func rest_stop() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 12.0
	land.state.is_closed = false
	build(SAM, "sign", Vector2i(20, 1))
	made("bench", Vector2i(22, 6), SAM)
	put_town("find_bowser", Vector2i(25, 6))
	found("find_bowser", SAM)


# A driver who's come for a rest, sitting on the bench, or {}.
func sat_down() -> Dictionary:
	land.traffic.step(1.1)
	var car := land.traffic.add(true, "car")
	car.rests = true
	for i in int(40.0 / 0.05):
		land.traffic.step(0.05)
	var sitting: Array = land.traffic.shoppers.filter(func(one): return one.doing == "sitting")
	return sitting[0] if not sitting.is_empty() else {}


# They get up this many times. Gives everything they said.
func get_up_often(shopper: Dictionary, times: int) -> Array:
	var sat: Dictionary = shopper.seat.duplicate(true)
	land.take_changes()
	var said := []
	for i in times:
		shopper.seat = sat.duplicate(true)
		shopper.doing = "sitting"
		shopper.rests = false
		land.traffic._get_up(shopper)
		for change in land.take_changes():
			if change.do == "says" and change.id == shopper.id:
				said.append(change.words)
	return said


func test_find_remarks_never_replace_praise(t):
	# JO's planted flower box and birdbath, and SAM's bowser, beside one bench: 200 visitors get up over one day. Praise for JO
	# still comes whenever it would. The bowser's noticed exactly once, after whatever else was said, never instead of it. The
	# next day it can be noticed again.
	rest_stop()
	made("planter", Vector2i(22, 8), JO)
	made("birdbath", Vector2i(20, 6), JO)
	var shopper := sat_down()
	t.ok(not shopper.is_empty(), "someone's sitting")
	if shopper.is_empty():
		return
	var said := get_up_often(shopper, 200)
	var is_praise := func(words: String) -> bool: return "Jo" in words or every(SeatLines.PRAISE.planter).any(func(line): return words.begins_with(line)) \
		or every(SeatLines.PRAISE.birdbath).any(func(line): return words.begins_with(line))
	var praise := said.filter(is_praise)
	t.ok(praise.size() > 20, "praise still comes: %d" % praise.size())
	var noticed := said.filter(func(words: String) -> bool: return find_lines().any(func(line): return words.ends_with(line)))
	t.eq(noticed.size(), 1, "noticed once: %s" % [noticed])
	t.eq(said.filter(func(words): return not is_praise.call(words) and not words in find_lines() and not every(SeatLines.ANY).any(func(line): return words.begins_with(line))), [], "anything else is praise, or small talk")
	t.eq(land.today.get("praised", {}), {JO: praise.size()}, "each praise is JO's, and the find adds none")
	t.eq(land.today.finds_noticed, ["find_bowser"], "")
	# A new day forgets what was noticed, so it can be noticed again, and the card never mentions it.
	land.state.hour = 23.0
	land.end_day()
	t.ok(not land.state.report.has("finds_noticed"), "not on the card")
	t.ok(not land.today.has("finds_noticed"), "forgotten overnight")


func test_finds_add_no_praise(t):
	# A visitor gets up beside the bowser 200 times: today.praised has no new entry from it, and once that day they say something
	# about it, as well as any hint. JO's fire, in the night, gets them to sit; then it's gone and it's noon.
	rest_stop()
	land.state.hour = 21.0
	var fire := made("campfire", Vector2i(22, 8), JO)
	var shopper := sat_down()
	t.ok(not shopper.is_empty(), "someone's sitting")
	if shopper.is_empty():
		return
	land.change({"do": "build", "id": fire, "build": null})
	land.state.hour = 12.0
	var said := get_up_often(shopper, 200)
	t.eq(land.today.get("praised", {}), {}, "no praise")
	var asked := said.filter(func(words: String) -> bool: return find_lines().any(func(line): return words.ends_with(line)))
	t.eq(asked.size(), 1, "someone says something about the bowser, once: %s" % [said])
	t.ok(said.size() > 1, "and other things besides: %d" % said.size())
	t.ok(said.all(func(words): return find_lines().any(func(line): return words.ends_with(line)) or not "bowser" in words), "")


# Every line, with ten 16-letter names, fits News on the smallest window: no wider than a note goes, and
# at most three lines, or four for the most anyone could bring back.
func test_every_town_line_fits(t):
	var root: Window = Engine.get_main_loop().root
	var was := [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	# Measured at once: a run with no screen puts its window back at the next frame.
	var long: String = LONG[0]
	var lines := [
		TownWords.taxi({"what": "coming", "cab": "out", "by": long, "riders": []}, LONG[1]),
		TownWords.taxi({"what": "leaving", "cab": "out", "by": long, "riders": LONG}, "x"),
		TownWords.taxi({"what": "left", "cab": "out", "by": long, "riders": LONG}, "x"),
		TownWords.back(long, {"carried": {"neon_kookaburra": 1, "find_tractor_seat": 1, "find_servo_clock": 1, "neon_open": 2},
			"coming": {"board_roos": 1, "find_enamel_sign": 1, "find_drum_planter": 1, "board_drive_safe": 1}}),
		TownWords.back(long, {"carried": {"strawberry_runners": 20, "pineapple_tops": 20, "seed_potatoes": 20, "lettuce_seeds": 20},
			"coming": {"canvas_awning": 1, "pot_frangipani": 1, "bunting": 1}}),
		# Three kinds each way, three and one, and one and three, with the longest names there are.
		TownWords.back(long, {"carried": THREE_CARRIED, "coming": THREE_COMING}),
		TownWords.back(long, {"carried": THREE_CARRIED, "coming": {"board_roos": 1}}),
		TownWords.back(long, {"carried": {"strawberry_runners": 20}, "coming": THREE_COMING}),
		TownWords.pallet(LONG) + ". Click the pallet by the highway to unpack it",
		TownWords.at_berts(["find_enamel_sign", "find_tractor_seat"]),
		TownWords.town_news(),
		TownWords.join_note(LONG, 10.0),
		TownWords.join_note(LONG, 16.5),
		TownWords.join_note(LONG, 10.0, true),
		TownWords.found_by({"town": {"found": {"find_bowser": {"by": long}}}}, "find_bowser"),
	]
	lines.append(TownWords.home_lines(LONG, {})[0])
	for words in find_lines():
		lines.append(words.replace("Sam", long))
	var one_line := Brush.words_size("W").y
	for line: String in lines:
		t.ok(line != "", "")
		var size := Brush.note_size(line, News.WIDEST)
		t.ok(size.x <= News.WIDEST + Brush.PAD.x * 2.0 + 1.0, "%s is %s wide" % [line, size.x])
		t.ok(size.y <= one_line * (4.0 if line.contains("back from town") else 3.0) + Brush.PAD.y * 2.0 + 4.0 * 3.0, "%s is %s high" % [line, size.y])
		t.ok(size.x <= UiSize.LEAST_ROOM.x - News.MARGIN * 2.0, "")
	root.size = was[0]
	root.content_scale_size = was[1]
	await Engine.get_main_loop().process_frame


func test_plural_kinds_are_some(t):
	# A plural kind is "some ..." whatever its count, never "2 radish seedses".
	t.eq(TownWords._some("radish_seeds", 2), "some radish seeds")
	t.eq(TownWords._some("tomato_seeds", 20), "some tomato seeds")
	t.eq(TownWords._some("bunting", 1), "some bunting flags")
	t.eq(TownWords._some("neon_star", 2), "2 neon stars")
	t.eq(TownWords.things({"radish_seeds": 2, "neon_star": 1}), "some radish seeds and a neon star")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {"bunting": 1}}), "Koda's back from town. Some bunting flags are coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {"find_bowser": 1}}), "Koda's back from town. An old bowser's coming tomorrow.")


func test_the_longest_joined_bubble_fits(t):
	# A driver's praise or hint, then a find line, joined with a space, as Traffic._get_up does. Names are 16 of the widest
	# letters. Measured on the smallest window, at once, as test_every_town_line_fits is.
	var root: Window = Engine.get_main_loop().root
	var was := [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	var by: String = LONG[0]
	var remarks := []
	for kind in SeatLines.PRAISE:
		remarks.append_array(every(SeatLines.PRAISE[kind]))
	for kind in SeatLines.PRAISE_BY:
		remarks.append_array(every(SeatLines.PRAISE_BY[kind]).map(func(line): return line.replace("{by}", by)))
	for kind in SeatLines.HINTS:
		remarks.append_array(every(SeatLines.HINTS[kind]))
	remarks.append_array(every(SeatLines.ANY))
	var finds := []
	for item in TownStock.FINDS:
		for line in SeatLines.FINDS + SeatLines.FINDS_BY:
			finds.append(line.replace("{the}", TownStock.the(item)).replace("{a}", TownStock.a(item)).replace("{by}", by))
	var longest := ""
	var most := 0.0
	for remark in remarks:
		for find in finds:
			var joined: String = remark + " " + find
			var high := Brush.note_size(joined, Overlay.SAYS_WIDTH).y
			if high > most:
				most = high
				longest = joined
	# Over a head in the middle of the screen it never runs off the top.
	t.ok(Brush.note_size(longest, Overlay.SAYS_WIDTH).y + 18.0 <= UiSize.LEAST_ROOM.y / 3.0, "%s: %s" % [most, longest])
	root.size = was[0]
	root.content_scale_size = was[1]
	await Engine.get_main_loop().process_frame


func test_back_from_town_with_phone_stock(t):
	t.eq(TownWords.things({"radish_seeds": 2, "wireless": 1}), "some radish seeds and a radio")
	t.eq(TownWords.back("Koda", {"carried": {"tomato_seeds": 5, "wireless": 1}, "coming": {"canvas_awning": 1}}),
		"Koda's back from town with some tomato seeds and a radio. A canvas awning's coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {"bunting": 1}}),
		"Koda's back from town. Some bunting flags are coming tomorrow.")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "tomato_seeds": 5}), "a radio, a day pack and some tomato seeds")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "tomato_seeds": 5, "radish_seeds": 3}), "a radio, a day pack and 2 more things")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "neon_star": 2}), "a radio, a day pack and 2 neon stars")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "neon_star": 1}), "a radio, a day pack and a neon star")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "tomato_seeds": 5, "neon_star": 2}), "a radio, a day pack and 3 more things")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {"canvas_awning": 2}}), "Koda's back from town. 2 canvas awnings are coming tomorrow.")
	t.eq(TownWords.home_lines([SAM, JO], {SAM: {"carried": {"wireless": 1}, "coming": {}}, JO: {"carried": {}, "coming": {}}}),
		["Sam's back from town with a radio.", "Jo's back from town."])


func test_three_kinds_each_way(t):
	# What's coming never names a kind left over, and with three kinds coming, nor does what's carried.
	t.eq(TownWords.back("Koda", {"carried": {"wireless": 1, "day_pack": 1, "tomato_seeds": 5}, "coming": {"board_roos": 1, "bunting": 1, "canvas_awning": 1}}),
		"Koda's back from town with a radio, a day pack and 1 more thing. A MIND THE ROOS board, some bunting flags and 1 more thing are coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": {"wireless": 1, "day_pack": 1, "tomato_seeds": 5}, "coming": {"board_roos": 1, "bunting": 1}}),
		"Koda's back from town with a radio, a day pack and some tomato seeds. A MIND THE ROOS board and some bunting flags are coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {"board_roos": 1, "bunting": 1, "canvas_awning": 2}}),
		"Koda's back from town. A MIND THE ROOS board, some bunting flags and 2 more things are coming tomorrow.")
