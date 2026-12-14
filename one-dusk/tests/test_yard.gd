const CREW := {"Sam": "cook", "Alex": "fire", "Jo": "grower", "Kit": "yard", "Robin": "builder"}
const FOUR_PINE := ["dry_pine", "dry_pine", "dry_pine", "dry_pine"]
const NONSENSE := "That didn't make sense. Give it another go."
const PARMY_TAKES := "A parmy takes chicken, cheese and cooked tomato."
const WANTS := ["smoky", "hearty", "mild", "light"]
const DISH_FOR := {"mild": "parmy", "hearty": "roll", "smoky": "roll", "light": "salad"}
const HIDDEN := ["want", "wants", "coming", "removed_job", "crowd", "radio", "from_sign", "number", "by", "parts_by", "saved_by"]


func everyone_ready(w: World) -> void:
	for player in w.state.players:
		w.request(player, "ready", {"phase": w.state.phase})

func prep() -> World:
	var w := World.start(1, CREW)
	everyone_ready(w)
	return w

func to_dusk(w: World) -> World:
	for press in 3:
		if w.state.phase != "dusk":
			everyone_ready(w)
	return w

func dusk() -> World:
	return to_dusk(World.start(1, CREW))

func dusk_with_sign(line: String, board: Array) -> World:
	var w := World.start(1, CREW)
	w.request("Robin", "set_sign", {"line": line})
	w.request("Robin", "set_board", {"dishes": board})
	return to_dusk(w)

# Dusk ends early once nobody's left to come (R34), so this keeps it going to the last second.
func keep_dusk_going(w: World) -> void:
	w.state.yard.coming.append(Evenings.day(1, 1, 5).vehicles.back().merged({"arrives": 239.0, "number": 99, "col": false, "from_sign": false, "loose": false}, true))

func end_dusk(w: World) -> void:
	w.tick(Tuning.DUSK_SECONDS - w.state.clock)

func refused(t, w: World, player: String, action: String, args: Variant, why: String, note: String) -> void:
	var before := w.snapshot()
	t.eq(w.request(player, action, args), {"ok": false, "why": why}, note)
	t.eq(w.state, before, note + " changes nothing")

func accepted(t, w: World, player: String, action: String, args: Dictionary, note: String) -> void:
	t.eq(w.request(player, action, args), {"ok": true, "why": ""}, note)

func events_of(w: World, type: String) -> Array:
	return w.take_events().filter(func(e): return e.type == type)

func ids_of(things: Array) -> Array:
	return things.map(func(thing): return thing.id)

func a_planned(kind: String) -> Dictionary:
	return dusk().state.yard.coming.filter(func(v): return v.kind == kind)[0].merged({"loose": false}, true)

# Makes this the only vehicle still to come, parks it, and returns whoever got out.
func park_only(w: World, planned: Dictionary, square := 1) -> Array:
	planned.arrives = w.state.clock
	w.state.yard.coming = [planned]
	w.tick(0.25)
	var id: int = w.state.yard.vehicles.back().id
	w.request("Kit", "park", {"vehicle": id, "square": square})
	return w.state.yard.diners.filter(func(d): return d.vehicle == id)

func park_ute(w: World, wants: Array, square := 1) -> Array:
	var ute := a_planned("ute")
	ute.wants = wants
	return park_only(w, ute, square)

func crate(w: World, kind: String, changes := {}) -> int:
	var made := Food.make(kind, changes.get("bed", "creek"))
	made.merge(changes, true)
	return Kitchen.add_crate(w, made, "shelf")

func sauce(w: World, changes := {}) -> int:
	var good := {"bed": "hill", "kg": 2.0, "sweet": 10.0, "sharp": 8.0, "cooked": true, "hot_until": w.state.now + 60.0}
	return crate(w, "tomato", good.merged(changes, true))

func beef(w: World, changes := {}) -> int:
	var good := {"kg": 2.0, "cooked": true, "hot_until": w.state.now + 60.0}
	return crate(w, "beef", good.merged(changes, true))

func parmy_with(w: World, sauce_changes: Dictionary) -> Array:
	return [crate(w, "chicken"), crate(w, "cheese"), sauce(w, sauce_changes)]

func heavy_parmy(w: World) -> Array:
	return parmy_with(w, {"sharp": 4.0})

func parts_for(w: World, want: String) -> Array:
	match want:
		"mild":
			return parmy_with(w, {})
		"hearty":
			return [beef(w), crate(w, "bread"), crate(w, "pickle")]
		"smoky":
			return [beef(w, {"bitter": 4.0, "smoke_bitter": 4.0}), crate(w, "bread"), sauce(w)]
	return [crate(w, "tomato"), crate(w, "pickle"), crate(w, "bread")]

func plate_up(w: World, player: String, dish: String, crates: Array, splash: Variant = null) -> int:
	if not w.state.board.has(dish):
		w.state.board = [dish, "roll"]
	w.request(player, "plate", {"dish": dish, "crates": crates, "splash": splash})
	return w.state.players[player].holding.id

func plate_for(w: World, player: String, want: String) -> int:
	return plate_up(w, player, DISH_FOR[want], parts_for(w, want))

func serve(w: World, player: String, diner: int) -> Dictionary:
	w.take_events()
	w.request(player, "serve", {"diner": diner})
	return events_of(w, "served")[0]

# Takes the order, plates what this want likes, and serves it.
func feed(w: World, want: String, diner: int) -> Dictionary:
	w.request("Sam", "take_order", {"diner": diner})
	plate_for(w, "Sam", want)
	return serve(w, "Sam", diner)

func tastes(t, w: World, player: String, plate: int, line: String) -> void:
	var before := w.snapshot()
	t.eq(w.request(player, "taste", {"plate": plate}), {"ok": true, "why": line}, line)
	t.eq(w.state, before, "tasting changes nothing")


# Who comes, and parking.

func test_everyone_arrives(t):
	var w := dusk()
	w.state.yard.squares = 40
	var vehicles := {}
	var diners := {}
	var wants := {"smoky": 0, "hearty": 0, "mild": 0, "light": 0}
	var square := 1
	for i in 170 * 4:
		w.tick(0.25)
		for vehicle in w.state.yard.vehicles:
			if not vehicles.has(vehicle.id):
				vehicles[vehicle.id] = true
				accepted(t, w, "Kit", "park", {"vehicle": vehicle.id, "square": square}, "park")
				square += vehicle.squares
		for diner in w.state.yard.diners:
			if not diners.has(diner.id):
				diners[diner.id] = true
				wants[diner.want] += 1
	t.near(w.state.clock, 170.0, "clock")
	t.eq(vehicles.size(), 5, "vehicles"); t.eq(diners.size(), 8, "diners")
	t.eq(wants, {"smoky": 1, "hearty": 4, "mild": 3, "light": 0}, "the real crowd")
	t.eq(w.state.yard.coming, [], "nobody left to come")

func test_vehicles_arrive_on_time(t):
	var w := dusk()
	t.eq(w.state.yard.vehicles, [], "nobody before dusk gets going")
	w.tick(1.0)
	t.eq(w.state.yard.vehicles.size(), 1, "the first at once"); t.eq(w.state.yard.vehicles[0].square, 0, "on the road")
	w.request("Kit", "park", {"vehicle": w.state.yard.vehicles[0].id, "square": 1})
	w.tick(41.0)
	t.eq(w.state.yard.vehicles.size(), 1, "42 s")
	w.tick(1.0)
	t.eq(w.state.yard.vehicles.size(), 2, "43 s")

func test_every_crew_size_gets_a_dusk(t):
	var sizes := {1: 6, 2: 6, 3: 8, 4: 10, 5: 12, 6: 14, 8: 14}
	var first_day := {1: 4, 2: 4, 3: 6, 4: 6, 5: 8, 6: 10, 8: 10}
	for players in sizes:
		var crew := {}
		for i in players:
			crew["P%d" % i] = ""
		var w := World.start(1, crew)
		for day in 3:
			to_dusk(w)
			var diners := 0
			for vehicle in w.state.yard.coming:
				diners += vehicle.wants.size()
			t.eq(diners, first_day[players] if day == 0 else sizes[players], "%d players, day %d" % [players, day + 1])
			end_dusk(w)

func test_the_crowd_counts_who_is_here_when_the_day_starts(t):
	var w := World.start(1, CREW)
	t.eq(w.state.forecast.guess, {"smoky": 3, "hearty": 2, "mild": 3, "light": 0}, "guess for five")
	w.set_connected("Robin", false)
	everyone_ready(w)
	t.eq(w.state.phase, "prep", "started without Robin")
	t.eq(w.state.forecast.guess, {"smoky": 2, "hearty": 2, "mild": 2, "light": 0}, "guess for four")
	w.set_connected("Robin", true)
	to_dusk(w)
	t.eq(w.state.yard.coming.size(), 4, "the day keeps its crowd")

func test_the_pause_waits_a_minute_for_someone_who_dropped_out(t):
	var w := World.start(1, {"Sam": "cook", "Alex": "grower"})
	w.set_connected("Alex", false)
	w.await_back("Alex", 60.0)
	w.request("Sam", "ready", {"phase": "pause"})
	w.tick(59.0)
	t.eq([w.state.phase, w.view_for_players().awaited], ["pause", ["Alex"]], "still waiting")
	w.tick(1.0)
	w.tick(0.1)
	t.eq([w.state.phase, w.view_for_players().awaited], ["prep", []], "long enough")
	w.await_back("Alex", 60.0)
	w.request("Sam", "ready", {"phase": "prep"})
	t.eq(w.state.phase, "dusk", "only the pause waits")
	w = World.start(1, {"Sam": "cook", "Alex": "grower"})
	w.set_connected("Alex", false)
	w.await_back("Alex", 60.0)
	w.request("Sam", "ready", {"phase": "pause"})
	w.set_connected("Alex", true)
	w.tick(0.1)
	t.eq([w.state.phase, w.view_for_players().awaited], ["pause", []], "back, but not ready")
	w.request("Alex", "ready", {"phase": "pause"})
	t.eq([w.state.phase, w.state.yard.coming.reduce(func(sum, v): return sum + v.wants.size(), 0)], ["prep", World.start(1, {"Sam": "cook", "Alex": "grower"}).state.forecast.crowd.values().reduce(func(a, b): return a + b, 0)], "a crowd for two")

func test_semi_needs_three_squares(t):
	var w := dusk()
	w.tick(1.0)
	var semi: Dictionary = w.state.yard.vehicles[0]
	t.eq(semi.kind, "semi", "semi first")
	for square in [7, 8, 9, 0, -1, 9223372036854775807, -9223372036854775807]:
		refused(t, w, "Kit", "park", {"vehicle": semi.id, "square": square}, "It won't fit there.", "square %d" % square)
	accepted(t, w, "Kit", "park", {"vehicle": semi.id, "square": 6}, "the last three")
	t.eq(w.state.yard.vehicles[0].square, 6, "lowest square"); t.eq(w.state.yard.diners.size(), 1, "the driver gets out")
	refused(t, w, "Kit", "park", {"vehicle": semi.id, "square": 1}, "They're already parked.", "twice")
	refused(t, w, "Kit", "park", {"vehicle": 9999, "square": 1}, "They've gone.", "unknown")

func test_two_vehicles_cannot_overlap(t):
	for side in [1, 6]:
		var w := dusk()
		park_only(w, a_planned("semi"), 3)
		w.state.yard.coming = [a_planned("caravan")]
		w.state.yard.coming[0].arrives = w.state.clock
		w.tick(0.25)
		var id: int = w.state.yard.vehicles.back().id
		for square in [2, 3, 4, 5]:
			refused(t, w, "Jo", "park", {"vehicle": id, "square": square}, "There's already someone there.", "square %d" % square)
		refused(t, w, "Jo", "park", {"vehicle": id, "square": 8}, "It won't fit there.", "off the end")
		accepted(t, w, "Jo", "park", {"vehicle": id, "square": side}, "right beside it")

func test_drives_on_when_ignored(t):
	var w := dusk()
	w.state.yard.coming = [w.state.yard.coming[0]]
	keep_dusk_going(w)
	w.tick(39.75)
	t.eq(w.state.yard.vehicles.size(), 1, "still waiting"); t.eq(events_of(w, "drove_on"), [], "not yet")
	var id: int = w.state.yard.vehicles[0].id
	w.tick(0.5)
	var events := events_of(w, "drove_on")
	t.eq(events.size(), 1, "drove on"); t.eq(events[0].vehicle, id, "which")
	t.eq(w.state.yard.vehicles, [], "gone")
	refused(t, w, "Kit", "park", {"vehicle": id, "square": 1}, "They've gone.", "too late")
	w.tick(60.0)
	t.eq(w.state.yard.diners, [], "nobody got out"); t.eq(w.take_events(), [], "not counted twice")
	end_dusk(w)
	t.eq(w.state.last_night.drove_on, [{"vehicle": "semi", "col": true, "diners": 1}], "last night")


# Waiting and leaving.

func test_patience_runs_out(t):
	var w := dusk()
	var diners := park_ute(w, ["mild", "light"])
	keep_dusk_going(w)
	w.request("Jo", "take_order", {"diner": diners[0].id})
	t.near(diners[0].patience, 90.0, "starts when parked")
	w.tick(89.75)
	t.eq(events_of(w, "left_hungry"), [], "just about")
	t.eq(w.state.yard.orders, [diners[0].id], "on the rail")
	w.tick(0.25)
	t.eq(events_of(w, "left_hungry").map(func(e): return e.diner), ids_of(diners), "both, once each")
	t.eq(w.state.yard.orders, [], "off the rail")
	refused(t, w, "Jo", "take_order", {"diner": diners[1].id}, "They've given up waiting.", "order")
	plate_for(w, "Sam", "mild")
	refused(t, w, "Sam", "serve", {"diner": diners[0].id}, "They've given up waiting.", "serve")
	w.tick(44.75)
	t.eq(w.state.yard.vehicles.size(), 1, "packing up")
	w.tick(0.25)
	t.eq(w.state.yard.vehicles, [], "gone after 45 s"); t.eq(w.state.yard.diners, [], "diners too")
	t.eq(events_of(w, "left_hungry"), [], "no second goodbye")
	refused(t, w, "Sam", "serve", {"diner": diners[0].id}, "They've gone.", "serve nobody")

func test_vehicle_leaves_45_seconds_after_its_last_diner(t):
	var w := dusk()
	var diners := park_ute(w, ["hearty", "mild"])
	keep_dusk_going(w)
	feed(w, "hearty", diners[0].id)
	w.tick(60.0)
	t.eq(w.state.yard.vehicles.size(), 1, "waits for the second")
	feed(w, "mild", diners[1].id)
	w.tick(44.75)
	t.eq(w.state.yard.vehicles.size(), 1, "still here")
	w.tick(0.25)
	t.eq(w.state.yard.vehicles, [], "off they go")
	t.eq(park_only(w, a_planned("semi")).size(), 1, "their squares are free")

func test_the_yard_empties_when_dusk_ends(t):
	var w := dusk()
	w.tick(200.0)
	var diners := park_ute(w, ["hearty", "mild"])
	feed(w, "hearty", diners[0].id)
	w.request("Jo", "take_order", {"diner": diners[1].id})
	var order: String = diners[1].says
	w.request("Jo", "bell")
	end_dusk(w)
	t.eq(w.state.phase, "pause", "dusk is over")
	t.eq(events_of(w, "left_hungry").map(func(e): return e.diner), [diners[1].id], "unserved")
	for key in ["vehicles", "diners", "orders"]:
		t.eq(w.state.yard[key], [], key)
	t.eq(w.state.yard.bell, {"hold_left": 0.0, "wait_left": 0.0, "held": []}, "bell")
	t.eq(w.state.last_night.left_hungry, [{"vehicle": "ute", "col": false, "order": order}], "who left hungry")
	t.eq(w.state.last_night.plates.size(), 1, "plates"); t.eq(w.state.last_night.takings, 16, "takings")
	t.eq(w.state.tonight, {"takings": 0, "plates": [], "drove_on": [], "left_hungry": [], "patches": []}, "a fresh page")


# Orders and the bell.

func test_order_shows_words_not_the_want(t):
	var w := dusk()
	var id: int = park_ute(w, ["mild", "light"])[0].id
	var seen: Dictionary = w.view_for_players().yard.diners[0]
	t.eq(seen.has("want"), false, "no want"); t.eq(seen.says, "", "nothing said yet")
	accepted(t, w, "Jo", "take_order", {"diner": id}, "take order")
	var view: Dictionary = w.view_for_players()
	t.eq(view.yard.diners[0].has("want"), false, "still no want")
	t.ok(Lines.ORDERS.mild.has(view.yard.diners[0].says), "words for it"); t.eq(view.yard.orders, [id], "on the rail")
	refused(t, w, "Sam", "take_order", {"diner": id}, "Their order's already in.", "twice")
	refused(t, w, "Sam", "take_order", {"diner": 9999}, "They've gone.", "unknown")

func test_lines_hint_without_naming(t):
	for want in WANTS:
		var lines: Array = Lines.ORDERS[want]
		t.ok(lines.size() >= 3, want + " has enough lines")
		for line: String in lines:
			t.eq(lines.count(line), 1, "no repeats")
			for word in WANTS + DISH_FOR.values() + ["smok", "heart"]:
				t.eq(line.to_lower().contains(word), false, "%s names %s" % [line, word])

func test_orders_are_the_same_every_run(t):
	var said := []
	for laid_a_fire in [false, true]:
		var w := dusk()
		if laid_a_fire:
			w.request("Alex", "lay_fire", {"logs": FOUR_PINE, "label": ""})
		w.tick(1.0)
		w.request("Kit", "park", {"vehicle": w.state.yard.vehicles[0].id, "square": 1})
		w.tick(44.0)
		w.request("Kit", "park", {"vehicle": w.state.yard.vehicles[1].id, "square": 4})
		for diner in w.state.yard.diners:
			w.request("Kit", "take_order", {"diner": diner.id})
		said.append(w.state.yard.diners.map(func(d): return d.says))
	t.eq(said[0].size(), 3, "three orders"); t.eq(said[0].has(""), false, "all said"); t.eq(said[0], said[1], "same words")

func test_bell_holds_new_orders(t):
	var w := dusk()
	var diners := park_ute(w, ["mild", "light"])
	w.request("Jo", "take_order", {"diner": diners[0].id})
	accepted(t, w, "Sam", "bell", {}, "ring")
	accepted(t, w, "Jo", "take_order", {"diner": diners[1].id}, "order during the hold")
	refused(t, w, "Kit", "take_order", {"diner": diners[1].id}, "Their order's already in.", "still only once")
	t.eq(w.state.yard.orders, [diners[0].id], "off the rail"); t.eq(diners[1].says, "", "no words yet")
	t.eq(w.view_for_players().yard.bell.held, [diners[1].id], "the crew can see one is waiting")
	w.tick(30.0)
	t.near(diners[0].patience, 60.0, "on the rail, still waiting"); t.near(diners[1].patience, 90.0, "held, patience waits")
	accepted(t, w, "Alex", "bell", {}, "ring again")
	t.eq(w.state.yard.orders, ids_of(diners), "sent"); t.ok(Lines.ORDERS.light.has(diners[1].says), "words now")
	w.tick(10.0)
	t.near(diners[1].patience, 80.0, "patience runs again")
	refused(t, w, "Sam", "bell", {}, "Give the bell a rest for a bit.", "too soon")
	w.tick(49.75)
	refused(t, w, "Sam", "bell", {}, "Give the bell a rest for a bit.", "nearly")
	w.tick(0.25)
	accepted(t, w, "Sam", "bell", {}, "after a minute")

func test_a_hold_ends_by_itself(t):
	var w := dusk()
	var diners := park_ute(w, ["mild", "light"])
	w.request("Sam", "bell")
	w.request("Jo", "take_order", {"diner": diners[1].id}); w.request("Jo", "take_order", {"diner": diners[0].id})
	w.tick(59.75)
	t.eq(w.state.yard.orders, [], "still held")
	w.tick(0.25)
	t.eq(w.state.yard.orders, [diners[1].id, diners[0].id], "in the order they were taken")
	refused(t, w, "Sam", "bell", {}, "Give the bell a rest for a bit.", "straight after")
	w.tick(59.75)
	refused(t, w, "Sam", "bell", {}, "Give the bell a rest for a bit.", "nearly")
	w.tick(0.25)
	accepted(t, w, "Sam", "bell", {}, "a minute after the hold ended")

func test_a_hold_does_not_pause_orders_nobody_took(t):
	var w := dusk()
	var diners := park_ute(w, ["mild", "light"])
	w.request("Sam", "bell")
	w.tick(30.0)
	t.near(diners[0].patience, 60.0, "still waiting to order")

func test_a_held_diner_can_still_be_served(t):
	var w := dusk()
	var diners := park_ute(w, ["mild", "light"])
	w.request("Sam", "bell")
	t.eq(feed(w, "mild", diners[0].id).result, "hit", "served")
	w.request("Sam", "bell")
	t.eq(w.state.yard.orders, [], "a served order never reaches the rail")


# Plates.

func test_plate_uses_one_portion_each(t):
	var w := dusk()
	var parts := parts_for(w, "mild")
	var bread := crate(w, "bread")
	refused(t, w, "Sam", "plate", {"dish": "parmy", "crates": parts + [bread]}, PARMY_TAKES, "a fourth part")
	accepted(t, w, "Sam", "plate", {"dish": "parmy", "crates": parts}, "three parts, no splash")
	for id in parts:
		t.eq(w.state.crates[id].portions, 7, "one portion")
	t.eq(w.state.crates[bread].portions, 8, "bread untouched")
	var id: int = w.state.players.Sam.holding.id
	t.eq(w.state.players.Sam.holding, {"what": "plate", "id": id}, "in hand")
	t.eq(w.state.plates[id].where, "held:Sam", "where"); t.eq(w.state.plates[id].dish, "parmy", "dish")
	refused(t, w, "Sam", "plate", {"dish": "parmy", "crates": parts}, "Your hands are full.", "two at once")
	refused(t, w, "Sam", "put", {"spot": "shelf"}, "You're not carrying a crate.", "plates don't go on the shelf")
	refused(t, w, "Sam", "pick", {"bed": "hill"}, "Your hands are full.", "pick")

func test_plates_must_fit_the_dish(t):
	var w := dusk()
	var chicken := crate(w, "chicken")
	var cheese := crate(w, "cheese")
	var raw := crate(w, "tomato")
	for crates in [[chicken, cheese, raw], [chicken, cheese, cheese], [chicken, cheese], []]:
		refused(t, w, "Sam", "plate", {"dish": "parmy", "crates": crates}, PARMY_TAKES, "parmy %s" % [crates])
	refused(t, w, "Sam", "plate", {"dish": "roll", "crates": [crate(w, "beef"), crate(w, "bread"), crate(w, "pickle")]},
		"A roll takes cooked beef, bread, and cooked tomato or pickle.", "raw beef")
	var salad := {"dish": "salad", "crates": [raw, crate(w, "bread"), crate(w, "pickle")]}
	refused(t, w, "Sam", "plate", salad, "That's not on tonight's board.", "off the board")
	refused(t, w, "Sam", "plate", {"dish": "lasagne", "crates": []}, "That's not on tonight's board.", "unknown")
	w.state.board = ["salad", "roll"]
	refused(t, w, "Sam", "plate", {"dish": "salad", "crates": [sauce(w), crate(w, "bread"), crate(w, "pickle")]},
		"A salad takes whole raw creek tomato, pickle and bread.", "cooked tomato")
	refused(t, w, "Sam", "plate", salad.merged({"splash": cheese}), "Only pickle works as a splash.", "cheese splash")
	accepted(t, w, "Sam", "plate", salad, "salad")

func test_parts_come_from_the_shelf(t):
	var w := dusk()
	var parts := parts_for(w, "mild")
	var args := {"dish": "parmy", "crates": parts}
	for where in ["road", "ground"]:
		w.state.crates[parts[0]].where = where
		refused(t, w, "Sam", "plate", args, "Get it onto the shelf first.", where)
	w.state.crates[parts[0]].where = "shelf"
	w.request("Alex", "take", {"crate": parts[2]})
	refused(t, w, "Sam", "plate", args, "Alex's got that one.", "in someone's hands")
	w.request("Alex", "load_pot", {"pot": "sauce"})
	refused(t, w, "Sam", "plate", args, "That one's in the pot.", "in the pot")
	refused(t, w, "Sam", "plate", {"dish": "parmy", "crates": [parts[0], parts[1], 9999]}, "There's none of that one left.", "unknown")

func test_empty_crates_are_cleared_away(t):
	var w := dusk()
	var parts := parts_for(w, "hearty")
	var jar: int = parts[2]
	w.state.crates[parts[0]].portions = 1
	w.state.crates[jar].portions = 1
	var args := {"dish": "roll", "crates": parts, "splash": jar}
	refused(t, w, "Sam", "plate", args, "There isn't enough of that one left.", "one portion can't be both")
	w.state.crates[jar].portions = 2
	accepted(t, w, "Sam", "plate", args, "part and splash from one jar")
	t.eq(w.state.crates.has(jar), false, "empty jar"); t.eq(w.state.crates.has(parts[0]), false, "empty beef")
	t.eq(w.state.crates[parts[1]].portions, 7, "bread stays")

func test_plates_change_hands_on_the_pass(t):
	var w := dusk()
	var diner: int = park_ute(w, ["hearty"])[0].id
	w.request("Jo", "take_order", {"diner": diner})
	var id := plate_for(w, "Sam", "hearty")
	refused(t, w, "Jo", "take_plate", {"plate": id}, "Sam's got that one.", "out of Sam's hands")
	refused(t, w, "Jo", "scrap_plate", {"plate": id}, "Sam's got that one.", "bin Sam's")
	refused(t, w, "Sam", "take_plate", {"plate": id}, "You've already got that one.", "own")
	refused(t, w, "Jo", "leave_plate", {}, "You're not carrying a plate.", "nothing to leave")
	accepted(t, w, "Sam", "leave_plate", {}, "leave it")
	t.eq(w.state.players.Sam.holding, null, "hands free"); t.eq(w.state.plates[id].where, "pass", "on the pass")
	var second := plate_for(w, "Sam", "hearty")
	refused(t, w, "Sam", "take_plate", {"plate": id}, "Your hands are full.", "full")
	accepted(t, w, "Jo", "take_plate", {"plate": id}, "Jo picks it up")
	refused(t, w, "Kit", "take_plate", {"plate": id}, "Jo's got that one.", "one plate, one pair of hands")
	t.eq(serve(w, "Jo", diner).parts_by, ["Sam"], "Jo serves Sam's plate")
	t.eq(w.state.players.Jo.holding, null, "served"); t.eq(w.state.plates.keys(), [second], "plate's gone")

func test_scrapping_a_plate(t):
	var w := dusk()
	var id := plate_for(w, "Sam", "hearty")
	accepted(t, w, "Sam", "scrap_plate", {"plate": id}, "bin your own")
	t.eq(w.state.players.Sam.holding, null, "hands free"); t.eq(w.state.plates, {}, "gone")
	refused(t, w, "Sam", "scrap_plate", {"plate": id}, "That plate's gone.", "twice")
	refused(t, w, "Sam", "take_plate", {"plate": id}, "That plate's gone.", "take")
	id = plate_for(w, "Sam", "hearty")
	w.request("Sam", "leave_plate")
	accepted(t, w, "Kit", "scrap_plate", {"plate": id}, "bin one off the pass")
	t.eq(w.state.plates, {}, "gone too")

func test_plates_are_scrapped_overnight(t):
	var w := dusk()
	plate_for(w, "Sam", "hearty"); w.request("Sam", "leave_plate")
	plate_for(w, "Alex", "hearty")
	w.request("Jo", "pick", {"bed": "creek"})
	end_dusk(w)
	t.eq(w.state.plates, {}, "plates"); t.eq(w.state.players.Alex.holding, null, "hands")
	t.ok(w.state.players.Jo.holding != null, "crates stay in hand")

func test_taste_says_what_is_wrong(t):
	var flaws := {
		"That's heavy. Needs something sharp.": {"sharp": 2.0},
		"Harsh. Needs something sweet.": {"bitter": 6.0},
		"Gone cold.": {"hot_until": -1.0},
	}
	for line in flaws:
		var w := dusk()
		tastes(t, w, "Sam", plate_up(w, "Sam", "parmy", parmy_with(w, flaws[line])), line)
	var w := dusk()
	var weak := [beef(w, {"rich": 4.0, "savoury": 4.0}), crate(w, "bread"), sauce(w, {"sharp": 2.0, "sweet": 2.0})]
	tastes(t, w, "Sam", plate_up(w, "Sam", "roll", weak), "A bit watery.")

func test_taste_never_says_who_would_like_it(t):
	for want in WANTS:
		var w := dusk()
		var answer := w.request("Sam", "taste", {"plate": plate_for(w, "Sam", want)})
		t.eq(answer.ok, true, want)
		for word in WANTS:
			t.eq(answer.why.to_lower().contains(word), false, "%s says %s" % [answer.why, word])
	var w := dusk()
	tastes(t, w, "Sam", plate_for(w, "Sam", "mild"), "Tastes very sweet, very rich, quite sharp, quite savoury.")

func test_whatever_gets_a_plate_refused_can_be_tasted(t):
	for case in [[0.9, "hit", ""], [1.0, "refused", ", a hint of bitter"]]:
		var w := dusk()
		var diner: int = park_ute(w, ["mild"])[0].id
		w.request("Sam", "take_order", {"diner": diner})
		var id := plate_up(w, "Sam", "parmy", parmy_with(w, {"bitter": case[0]}))
		tastes(t, w, "Sam", id, "Tastes very sweet, very rich, quite sharp, quite savoury%s." % case[2])
		t.eq(serve(w, "Sam", diner).result, case[1], "bitter %s in 2 kg" % case[0])

func test_who_can_taste_a_plate(t):
	var w := dusk()
	var id := plate_for(w, "Sam", "mild")
	refused(t, w, "Jo", "taste", {"plate": id}, "Sam's got that one.", "in Sam's hands")
	w.request("Sam", "leave_plate")
	t.eq(w.request("Jo", "taste", {"plate": id}).ok, true, "on the pass")
	refused(t, w, "Jo", "taste", {"plate": 9999}, "That plate's gone.", "unknown")


# Serving.

func test_serving_pays_and_is_remembered(t):
	for want in WANTS:
		var w := dusk()
		var diner: Dictionary = park_ute(w, [want])[0]
		plate_for(w, "Sam", want)
		refused(t, w, "Sam", "serve", {"diner": diner.id}, "Take their order first.", "no order")
		refused(t, w, "Jo", "serve", {"diner": diner.id}, "You're not carrying a plate.", "no plate")
		refused(t, w, "Sam", "serve", {"diner": 9999}, "They've gone.", "nobody")
		w.request("Jo", "take_order", {"diner": diner.id})
		var served := serve(w, "Sam", diner.id)
		t.eq([served.diner, served.dish, served.result, served.flaw, served.pay], [diner.id, DISH_FOR[want], "hit", "", 16], want)
		t.ok(served.says != "", "says something"); t.eq(served.saved_by, "", "nothing needed saving")
		t.eq(w.state.money, 56, "money"); t.eq(diner.served, true, "served"); t.eq(w.state.yard.orders, [], "off the rail")
		plate_for(w, "Sam", want)
		refused(t, w, "Sam", "serve", {"diner": diner.id}, "They've already eaten.", "seconds")
		refused(t, w, "Sam", "take_order", {"diner": diner.id}, "They've already eaten.", "order again")
		end_dusk(w)
		t.eq(w.state.last_night.left_hungry, [], "nobody hungry")
		for key in ["dish", "result", "flaw", "pay", "says", "parts_by", "saved_by"]:
			t.eq(w.state.last_night.plates[0][key], served[key], key)

func test_a_plate_goes_cold_in_your_hands(t):
	var w := dusk()
	var diner: int = park_ute(w, ["mild"])[0].id
	w.request("Sam", "take_order", {"diner": diner})
	var id := plate_for(w, "Sam", "mild")
	w.tick(61.0)
	tastes(t, w, "Sam", id, "Gone cold.")
	var served := serve(w, "Sam", diner)
	t.eq([served.result, served.flaw, served.pay, served.says], ["flawed", "cold", 4, "Gone cold, mate."], "cold")

func test_reheating_a_crate_does_not_warm_a_plate(t):
	var w := dusk()
	var parts := parts_for(w, "mild")
	var id := plate_up(w, "Sam", "parmy", parts)
	w.tick(61.0)
	w.state.crates[parts[2]].hot_until = w.state.now + 60.0
	tastes(t, w, "Sam", id, "Gone cold.")

func test_a_refused_plate_pays_nothing_and_ends_it(t):
	var w := dusk()
	var diner: int = park_ute(w, ["mild"])[0].id
	w.request("Sam", "take_order", {"diner": diner})
	plate_up(w, "Sam", "parmy", parmy_with(w, {"bitter": 2.0, "smoke_bitter": 2.0}))
	var served := serve(w, "Sam", diner)
	t.eq([served.result, served.pay, served.says], ["refused", 0, "Bit smoky, that."], "refused")
	t.eq(w.state.money, 40, "no money")
	plate_for(w, "Sam", "mild")
	refused(t, w, "Sam", "serve", {"diner": diner}, "They've already eaten.", "no second go")

# [want, dish, what's done to the sauce, result, pay, line]
func test_diners_say_what_was_wrong(t):
	for case in [
		["mild", "parmy", {"bitter": 2.0}, "refused", 0, "Bit burnt, that."],
		["light", "parmy", {}, "refused", 0, "Too rich for me."],
		["hearty", "parmy", {}, "miss", 4, "Could've done with a bit more to it."],
		["hearty", "parmy", {"bitter": 2.0, "smoke_bitter": 2.0}, "miss", 4, "Bit smoky, that."],
		["smoky", "parmy", {}, "miss", 4, "Couldn't taste any smoke in it."],
		["mild", "parmy", {"sweet": 4.0}, "miss", 4, "Could've been sweeter, that."],
		["hearty", "parmy", {"sharp": 2.0}, "flawed", 4, "Sits heavy."],
		["hearty", "parmy", {"bitter": 6.0}, "flawed", 4, "Leaves a bitter taste, that."],
	]:
		var w := dusk()
		var diner: int = park_ute(w, [case[0]])[0].id
		w.request("Sam", "take_order", {"diner": diner})
		plate_up(w, "Sam", case[1], parmy_with(w, case[2]))
		var served := serve(w, "Sam", diner)
		t.eq([served.result, served.pay, served.says], case.slice(3), "%s %s" % [case[0], case[2]])

# Each line a diner can say about a plate that let them down, and when it's true.
func is_true(line: String, dish: String, taste: Dictionary) -> bool:
	match line:
		"Gone cold, mate.":
			return dish != "salad"
		"Sits heavy.":
			return taste.rich >= 2.99 and taste.sharp < taste.rich / 2.0
		"Leaves a bitter taste, that.":
			return taste.bitter >= 1.99 and taste.sweet < taste.bitter * 1.75
		"Bit watery, mate.":
			return Tuning.TASTES.all(func(name): return taste[name] < 3.0)
		"Too rich for me.":
			return taste.rich >= 2.99
		"Bit smoky, that.":
			return taste.bitter >= 0.49 and taste.smoke_bitter >= 0.25
		"Bit burnt, that.":
			return taste.bitter >= 0.49 and taste.burnt >= 0.25
		"Could've done with more smoke.":
			return taste.smoke_bitter >= 0.49 and taste.smoke_bitter < 2.0
		"Couldn't taste any smoke in it.":
			return taste.smoke_bitter < 0.5
		"Could've done with a bit more to it.":
			return taste.savoury < 4.0 or taste.rich < 3.0
		"Could've been sweeter, that.":
			return taste.sweet < 4.0
		"Was after something gentler.":
			return taste.savoury >= 3.99
		"Good and sweet, but I was after something cheesier.":
			return taste.sweet >= 3.99 and dish != "parmy"
		"Wanted something fresher.":
			return dish != "salad"
	return false

func cooked_ways(raw: Dictionary) -> Array:
	var out := []
	for seconds in [10.0, 20.0, 30.0, 45.0, 60.0, 80.0, 120.0]:
		out.append(Food.cook(raw, "flame", seconds, false, true))
		out.append(Food.cook(raw, "flame", seconds, false, false))
		out.append(Food.cook(raw, "smoke", seconds))
	out.append(Food.cook(raw, "coals", 40.0))
	out.append(Food.cook(Food.cook(raw, "smoke", 15.0), "flame", 5.0, false, false))
	for crate in out:
		crate.hot_until = 100.0
	return out

func plates_people_make() -> Array:
	var sauces := []
	for tomato in [["hill", 1], ["hill", 2], ["hill", 4], ["hill", 5], ["creek", 2], ["creek", 5]]:
		sauces.append_array(cooked_ways(Food.make("tomato", tomato[0], tomato[1])))
	var plates := [["salad", [Food.make("tomato", "creek", 1), Food.make("pickle"), Food.make("bread")]]]
	for each in sauces:
		plates.append(["parmy", [Food.make("chicken"), Food.make("cheese"), each]])
	for meat in cooked_ways(Food.make("beef")):
		plates.append(["roll", [meat, Food.make("bread"), Food.make("pickle")]])
		for i in range(0, sauces.size(), 3):
			plates.append(["roll", [meat, Food.make("bread"), sauces[i]]])
	return plates

func test_diners_give_true_reasons(t):
	var heard := {}
	var wrong := {}
	for plate in plates_people_make():
		for splash in [null, Food.make("pickle")]:
			var taste := Food.plate_strength(plate[1], splash)
			for want in WANTS:
				var verdict := Food.judge(plate[0], plate[1], splash, want, 0.0)
				if verdict.result == "hit":
					continue
				var line := Lines.after(verdict, want, taste)
				heard[line] = true
				if not is_true(line, plate[0], taste):
					wrong["%s said of a %s by a %s diner" % [line, plate[0], want]] = taste
	t.eq(wrong, {}, "false reasons")
	for line in ["Could've done with more smoke.", "Couldn't taste any smoke in it.",
			"Could've done with a bit more to it.", "Could've been sweeter, that.", "Was after something gentler.",
			"Good and sweet, but I was after something cheesier.", "Wanted something fresher.", "Bit smoky, that.", "Bit burnt, that."]:
		t.ok(heard.has(line), "somebody says: " + line)

func test_bitterness_is_blamed_on_the_stronger_cause(t):
	var sauce_burnt := {"bitter": 1.2}
	var beef_smoked := {"bitter": 0.8, "smoke_bitter": 0.8}
	var w := dusk()
	var diner: int = park_ute(w, ["hearty"])[0].id
	w.request("Sam", "take_order", {"diner": diner})
	plate_up(w, "Sam", "roll", [beef(w, beef_smoked), crate(w, "bread"), sauce(w, sauce_burnt)])
	t.eq(serve(w, "Sam", diner).says, "Bit burnt, that.", "0.6 burnt, 0.4 smoked")

func test_smoking_the_sauce_gives_a_smoky_diner_nothing(t):
	var w := dusk()
	var diner: int = park_ute(w, ["smoky"])[0].id
	w.request("Sam", "take_order", {"diner": diner})
	var smoked := Food.cook(Food.make("tomato", "hill", 2), "smoke", 80.0)
	smoked.hot_until = w.state.now + 60.0
	plate_up(w, "Sam", "parmy", [crate(w, "chicken"), crate(w, "cheese"), Kitchen.add_crate(w, smoked, "shelf")])
	var served := serve(w, "Sam", diner)
	t.eq([served.result, served.says], ["miss", "Couldn't taste any smoke in it."], "80 s on a smoke fire")

# Day 3, done by hand: a ripe hill sauce boiled for 15 s is too soft for the cheese without pickle.
func test_saved_by(t):
	var w := dusk()
	end_dusk(w); to_dusk(w); end_dusk(w)
	everyone_ready(w)
	accepted(t, w, "Jo", "open_crock", {}, "crock")
	accepted(t, w, "Jo", "pick", {"bed": "hill"}, "pick"); w.request("Jo", "put", {"spot": "shelf"})
	to_dusk(w)
	var first := func(test: Callable) -> int: return w.state.crates.values().filter(test)[0].id
	var tomato: int = first.call(func(c): return c.kind == "tomato")
	var jar: int = first.call(func(c): return c.kind == "pickle" and c.by == ["Jo"])
	var parts := [tomato]
	for kind in ["chicken", "cheese"]:
		parts.append(first.call(func(c): return c.kind == kind))
		w.request("Kit", "take", {"crate": parts.back()}); w.request("Kit", "put", {"spot": "shelf"})
	var diners := park_ute(w, ["mild", "mild"])
	for diner in diners:
		w.request("Robin", "take_order", {"diner": diner.id})
	w.request("Alex", "lay_fire", {"logs": FOUR_PINE, "label": ""}); w.request("Alex", "light", {"pot": "sauce", "fire": w.state.rack[0].id})
	w.request("Sam", "take", {"crate": tomato}); w.request("Sam", "load_pot", {"pot": "sauce"})
	w.request("Sam", "stir", {"pot": "sauce"}); w.tick(10.0); w.request("Sam", "stir", {"pot": "sauce"}); w.tick(5.0)
	w.request("Sam", "pull_pot", {"pot": "sauce"}); w.request("Sam", "put", {"spot": "shelf"})
	accepted(t, w, "Kit", "plate", {"dish": "parmy", "crates": parts}, "without")
	var plain := serve(w, "Kit", diners[0].id)
	accepted(t, w, "Kit", "plate", {"dish": "parmy", "crates": parts, "splash": jar}, "with")
	var splashed := serve(w, "Kit", diners[1].id)
	t.eq([plain.flaw, plain.pay, plain.saved_by], ["heavy", 4, ""], "heavy")
	t.eq([splashed.result, splashed.pay, splashed.saved_by], ["hit", 16, "Jo"], "Jo opened the pickle")
	t.eq(splashed.parts_by, ["Jo", "Sam", "Alex", "Kit"], "everyone whose work is on it, once")

func test_the_starting_jar_credits_whoever_plated(t):
	var w := dusk()
	var diner: int = park_ute(w, ["mild"])[0].id
	w.request("Jo", "take_order", {"diner": diner})
	var jar: int = w.state.crates.values().filter(func(c): return c.kind == "pickle")[0].id
	var id := plate_up(w, "Sam", "parmy", heavy_parmy(w), jar)
	w.request("Sam", "leave_plate"); w.request("Jo", "take_plate", {"plate": id})
	t.eq(serve(w, "Jo", diner).saved_by, "Sam", "not the one who served")

func test_a_splash_that_changes_nothing_saves_nothing(t):
	var w := dusk()
	var diners := park_ute(w, ["mild", "mild"])
	for diner in diners:
		w.request("Jo", "take_order", {"diner": diner.id})
	plate_up(w, "Sam", "parmy", parts_for(w, "mild"), crate(w, "pickle", {"by": ["Jo"]}))
	t.eq(serve(w, "Sam", diners[0].id).saved_by, "", "it was fine already")
	plate_up(w, "Sam", "parmy", parmy_with(w, {"sharp": 4.0, "hot_until": -1.0}), crate(w, "pickle", {"by": ["Jo"]}))
	t.eq(serve(w, "Sam", diners[1].id).saved_by, "", "still cold, so not saved")


# The Sign.

func test_sign_only_lights_for_the_board(t):
	for case in [["FRESH SALAD", ["parmy", "roll"], false], ["FRESH SALAD", ["salad", "roll"], true],
			["SMOKED BEEF", ["parmy", "roll"], true], ["GOOD FOR KIDS", ["salad", "roll"], false], ["", ["parmy", "roll"], false]]:
		var w := dusk_with_sign(case[0], case[1])
		t.eq(w.state.yard.sign, {"line": case[0], "lit": case[2]}, "%s %s" % [case[0], case[1]])
		t.eq(w.state.yard.coming.size(), 6 if case[2] else 5, "vehicles")

func test_the_sign_brings_two_more(t):
	var w := dusk_with_sign("HEARTY FEEDS", ["parmy", "roll"])
	w.state.yard.coming = [w.state.yard.coming.back()]
	w.tick(99.75)
	t.eq(w.state.yard.vehicles, [], "not yet")
	w.tick(0.25)
	var ute: Dictionary = w.state.yard.vehicles[0]
	t.eq(ute.kind, "ute", "ute"); t.eq(ute.wants, ["hearty", "hearty"], "wants"); t.eq(ute.col, false, "not Col")

func test_sign_diners_pay_only_for_what_they_came_for(t):
	var w := dusk_with_sign("HEARTY FEEDS", ["parmy", "roll"])
	var diners := park_only(w, w.state.yard.coming.back())
	var happy := feed(w, "hearty", diners[0].id)
	t.eq([happy.result, happy.pay], ["hit", 16], "got it")
	w.request("Sam", "take_order", {"diner": diners[1].id})
	plate_for(w, "Sam", "mild")
	var cross := serve(w, "Sam", diners[1].id)
	t.eq([cross.result, cross.pay, cross.says], ["miss", 0, "That's not what the Sign said."], "didn't")
	t.eq(w.state.money, 56, "money"); t.eq(w.state.tonight.takings, 16, "takings")

# [what's on the plate, result, pay, line] for diners who came for HEARTY FEEDS
func test_sign_diners_pay_for_the_right_dish_with_a_flaw(t):
	for case in [
		["cold roll", "flawed", 4, "Gone cold, mate."],
		["cold parmy", "flawed", 0, "That's not what the Sign said."],
		["smoky roll", "miss", 0, "Bit smoky, that. The Sign promised better."],
	]:
		var w := dusk_with_sign("HEARTY FEEDS", ["parmy", "roll"])
		var diner: int = park_only(w, w.state.yard.coming.back())[0].id
		w.request("Sam", "take_order", {"diner": diner})
		match case[0]:
			"cold roll":
				plate_up(w, "Sam", "roll", [beef(w, {"hot_until": -1.0}), crate(w, "bread"), crate(w, "pickle")])
			"cold parmy":
				plate_up(w, "Sam", "parmy", parmy_with(w, {"hot_until": -1.0}))
			"smoky roll":
				plate_up(w, "Sam", "roll", [beef(w, {"bitter": 2.0, "smoke_bitter": 2.0}), crate(w, "bread"), crate(w, "pickle")])
		var served := serve(w, "Sam", diner)
		t.eq([served.result, served.pay, served.says], case.slice(1), case[0])
		t.eq(w.state.money, 40 + case[2], case[0] + " money")

func test_sign_diners_refuse_for_nothing(t):
	var w := dusk_with_sign("GOOD FOR KIDS", ["parmy", "roll"])
	var diner: int = park_only(w, w.state.yard.coming.back())[0].id
	w.request("Sam", "take_order", {"diner": diner})
	plate_up(w, "Sam", "parmy", parmy_with(w, {"bitter": 2.0}))
	var served := serve(w, "Sam", diner)
	t.eq([served.result, served.pay, served.says], ["refused", 0, "Bit burnt, that."], "refused")

func test_sign_rules(t):
	var w := World.start(1, CREW)
	refused(t, w, "Robin", "set_sign", {"line": "FREE BEER"}, "The Sign can't say that.", "unknown line")
	for line in ["SMOKED BEEF", "", "SMOKED BEEF"]:
		accepted(t, w, "Robin", "set_sign", {"line": line}, "set " + line)
	everyone_ready(w)
	refused(t, w, "Robin", "set_sign", {"line": ""}, "Not just now.", "prep")
	t.eq(w.state.yard.sign, {"line": "SMOKED BEEF", "lit": false}, "kept, not lit yet")
	to_dusk(w)
	t.eq(w.state.yard.sign.lit, true, "lit")
	end_dusk(w)
	t.eq(w.state.yard.sign, {"line": "", "lit": false}, "blank in the next pause")
	to_dusk(w)
	t.eq(w.state.yard.sign.lit, false, "and the next dusk")


# Dusk ends early once there's nothing left to do (R34).

# Parks one ute as the last to come, with one diner who has ordered.
func one_diner_left() -> Dictionary:
	var w := dusk()
	var diner: Dictionary = park_ute(w, ["mild"])[0]
	w.request("Robin", "take_order", {"diner": diner.id})
	return {"w": w, "diner": diner.id}

func test_dusk_ends_once_the_last_diner_is_served(t):
	var left := one_diner_left()
	var w: World = left.w
	w.tick(5.0)
	t.eq(w.state.phase, "dusk", "still one to feed")
	plate_up(w, "Sam", "parmy", parmy_with(w, {}))
	serve(w, "Sam", left.diner)
	w.tick(0.25)
	t.eq(w.state.phase, "pause", "done, though the ute is still parked"); t.eq(w.state.day, 2, "on to the next day")
	t.eq(w.state.last_night.takings, 16, "the night counts"); t.ok(w.state.now < 10.0, "well before 240 s")

func test_dusk_ends_once_the_last_diner_gives_up(t):
	var left := one_diner_left()
	var w: World = left.w
	w.tick(89.0)
	t.eq(w.state.phase, "dusk", "still waiting")
	w.tick(2.0)
	t.eq(w.state.phase, "pause", "nobody left"); t.eq(w.state.last_night.left_hungry.size(), 1, "one went hungry")

func test_dusk_waits_for_vehicles_still_to_come(t):
	var left := one_diner_left()
	var w: World = left.w
	var late := a_planned("ute")
	late.arrives = 50.0
	w.state.yard.coming = [late]
	plate_up(w, "Sam", "parmy", parmy_with(w, {}))
	serve(w, "Sam", left.diner)
	w.tick(45.0)
	t.eq(w.state.phase, "dusk", "one on the way")
	w.tick(40.0)
	t.eq(w.state.phase, "dusk", "one on the road, waiting for a spot")
	w.tick(10.0)
	t.eq(w.state.phase, "pause", "they drove on"); t.eq(w.state.last_night.drove_on.size(), 1, "recorded")

func test_dusk_still_stops_at_240_seconds(t):
	var left := one_diner_left()
	var w: World = left.w
	w.state.yard.diners[0].patience = 999.0
	w.tick(239.5)
	t.eq(w.state.phase, "dusk", "to the end")
	w.tick(0.5)
	t.eq(w.state.phase, "pause", "time's up")

func test_diners_on_hold_keep_dusk_going(t):
	var w := dusk()
	w.request("Robin", "bell")
	var diner: Dictionary = park_ute(w, ["mild"])[0]
	w.request("Robin", "take_order", {"diner": diner.id})
	w.tick(5.0)
	t.eq(w.state.phase, "dusk", "held, not forgotten")


# The radio and Col.

func test_radio_timing(t):
	var w := World.start(1, CREW)
	refused(t, w, "Alex", "answer_radio", {}, "Nothing moves until everyone's ready.", "pause")
	everyone_ready(w)
	t.eq(w.request("Alex", "answer_radio"), {"ok": true, "why": Evenings.DAYS[[1, 1]].radio}, "the news, from the start")
	refused(t, w, "Jo", "answer_radio", {}, "Alex already caught the news.", "only for whoever caught it")
	var before := w.snapshot()
	t.eq(w.request("Alex", "answer_radio"), {"ok": true, "why": Evenings.DAYS[[1, 1]].radio}, "who can hear it again")
	t.eq(w.state, before, "hearing it again changes nothing")
	to_dusk(w)
	refused(t, w, "Jo", "answer_radio", {}, "Too late for that, it's dusk.", "dusk")
	end_dusk(w); everyone_ready(w)
	t.eq(w.request("Jo", "answer_radio"), {"ok": true, "why": Evenings.DAYS[[1, 2]].radio}, "new day, new news")

func cols_diner(w: World, want: String) -> int:
	var semi: Dictionary = w.state.yard.coming.filter(func(v): return v.col)[0]
	semi.wants = [want]
	return park_only(w, semi)[0].id

func remembers(served: Dictionary) -> bool:
	return served.says.contains("You remembered.")

func test_col_drives_the_first_semi(t):
	var w := World.start(1, CREW)
	for day in 3:
		to_dusk(w)
		var semis: Array = w.state.yard.coming.filter(func(v): return v.kind == "semi")
		t.eq(w.state.yard.coming.filter(func(v): return v.col), [semis[0]], "only the first semi")
		if day == 0:
			t.eq(semis[0].wants, ["hearty"], "hearty on day 1")
		end_dusk(w)

func test_col_notices_the_same_dish(t):
	var w := dusk()
	t.eq(remembers(feed(w, "hearty", cols_diner(w, "hearty"))), false, "nothing to remember")
	end_dusk(w); to_dusk(w)
	t.eq(feed(w, "hearty", cols_diner(w, "hearty")).says, "You remembered.", "a roll again")
	t.eq(remembers(feed(w, "hearty", park_ute(w, ["hearty"], 5)[0].id)), false, "only Col")
	end_dusk(w); to_dusk(w)
	t.eq(remembers(feed(w, "mild", cols_diner(w, "mild"))), false, "a different dish")

func test_col_still_says_what_was_wrong(t):
	var w := dusk()
	feed(w, "hearty", cols_diner(w, "hearty"))
	end_dusk(w); to_dusk(w)
	var id := cols_diner(w, "hearty")
	w.request("Sam", "take_order", {"diner": id})
	plate_for(w, "Sam", "hearty"); w.tick(61.0)
	t.eq(serve(w, "Sam", id).says, "You remembered. Gone cold, mate.", "same dish, cold")

func test_col_only_remembers_the_day_before(t):
	var w := dusk()
	feed(w, "hearty", cols_diner(w, "hearty"))
	end_dusk(w); to_dusk(w); end_dusk(w); to_dusk(w)
	t.eq(remembers(feed(w, "hearty", cols_diner(w, "hearty"))), false, "he missed out yesterday")

func test_a_dish_col_sent_back_does_not_count(t):
	var w := dusk()
	var id := cols_diner(w, "mild")
	w.request("Sam", "take_order", {"diner": id})
	plate_up(w, "Sam", "parmy", parmy_with(w, {"bitter": 2.0}))
	t.eq(serve(w, "Sam", id).result, "refused", "sent back")
	end_dusk(w); to_dusk(w)
	t.eq(remembers(feed(w, "mild", cols_diner(w, "mild"))), false, "he never ate it")

func test_col_says_nothing_kind_about_a_dish_he_sends_back(t):
	var w := dusk()
	feed(w, "mild", cols_diner(w, "mild"))
	end_dusk(w); to_dusk(w)
	var id := cols_diner(w, "mild")
	w.request("Sam", "take_order", {"diner": id})
	plate_up(w, "Sam", "parmy", parmy_with(w, {"bitter": 2.0}))
	t.eq(serve(w, "Sam", id).says, "Bit burnt, that.", "same dish, sent back")

func test_col_does_not_remember_other_peoples_dinners(t):
	var w := dusk()
	feed(w, "hearty", park_ute(w, ["hearty"])[0].id)
	end_dusk(w); to_dusk(w)
	t.eq(remembers(feed(w, "hearty", cols_diner(w, "hearty"))), false, "someone else had the roll")


# What players are sent.

func all_keys(value: Variant, found := {}) -> Dictionary:
	if value is Dictionary:
		for key in value:
			found[key] = true
			all_keys(value[key], found)
	elif value is Array:
		for item in value:
			all_keys(item, found)
	return found

func busy_dusk() -> World:
	var w := World.start(2, CREW, "cook")
	make_busy(w)
	return w

# From a pause to 26 s into dusk, leaving credit everywhere it can be:
# crates, rack, fire, the pass, hands, events and tonight's page.
func make_busy(w: World) -> void:
	w.request("Robin", "set_sign", {"line": "HEARTY FEEDS"})
	everyone_ready(w)
	w.tick(60.0)
	w.request("Alex", "answer_radio")
	w.request("Alex", "lay_fire", {"logs": FOUR_PINE, "label": "flame"})
	w.request("Jo", "pick", {"bed": "creek"}); w.request("Jo", "put", {"spot": "shelf"})
	to_dusk(w)
	w.request("Alex", "feed", {"pot": "sauce", "log": "dry_gum"})
	w.tick(25.0)
	w.request("Kit", "park", {"vehicle": w.state.yard.vehicles[0].id, "square": 1})
	w.request("Kit", "park", {"vehicle": w.state.yard.vehicles[1].id, "square": 4})
	w.request("Robin", "build", {"what": "bench", "cell": Vector2i(10, 10)})
	w.request("Kit", "patch", {"vehicle": w.state.yard.vehicles[1].id})
	var diners: Array = w.state.yard.diners
	w.request("Jo", "take_order", {"diner": diners[0].id})
	plate_up(w, "Sam", "parmy", heavy_parmy(w), crate(w, "pickle", {"by": ["Jo"]}))
	w.request("Sam", "serve", {"diner": diners[0].id})
	w.request("Jo", "bell"); w.request("Jo", "take_order", {"diner": diners[1].id})
	plate_for(w, "Sam", "hearty"); w.request("Sam", "leave_plate")
	plate_for(w, "Sam", "hearty")
	w.tick(1.0)

func check_secrets(t, w: World, note: String) -> void:
	var view: Dictionary = w.view_for_players()
	var keys := all_keys(view)
	for key in HIDDEN:
		t.eq(keys.has(key), false, "%s: %s" % [note, key])
	var text := var_to_str(view)
	for day in Evenings.DAYS.values():
		t.eq(text.contains(day.radio.get_slice("\n", 0)), false, note + ": the news")

func test_view_keeps_secrets(t):
	check_secrets(t, World.start(1, CREW, "cook"), "first pause")
	var w := busy_dusk()
	var all := all_keys(w.state)
	for key in HIDDEN:
		t.ok(all.has(key), "the world itself has " + key)
	t.eq(w.state.tonight.patches.size(), 1, "a patch-up to hide"); t.eq(w.state.builds.size(), 1, "a build to hide")
	check_secrets(t, w, "dusk")
	w.tick(80.0)
	t.ok(w.state.yard.vehicles.any(func(v): return v.from_sign), "the Sign's ute is here")
	check_secrets(t, w, "after the Sign's ute")
	var shapes := {}
	for vehicle in w.view_for_players().yard.vehicles:
		shapes[vehicle.keys()] = true
	t.eq(shapes.size(), 1, "nothing marks the Sign's ute")
	end_dusk(w)
	check_secrets(t, w, "next pause")

func test_the_pots_and_cuts_show_but_never_who(t):
	var w := World.start(1, CREW)
	everyone_ready(w)
	w.request("Jo", "pick", {"bed": "creek"}); w.request("Jo", "chop", {"style": "fine"}); w.request("Jo", "load_pot", {"pot": "sauce"})
	var beef: int = w.state.crates.values().filter(func(c): return c.kind == "beef")[0].id
	w.request("Sam", "take", {"crate": beef}); w.request("Sam", "load_pot", {"pot": "meat"})
	for pot in ["sauce", "meat"]:
		w.request("Alex", "feed", {"pot": pot, "log": "green_gum"})
	w.tick(1.0)
	var view := w.view_for_players()
	t.eq(view.crates[view.pots.sauce.crate].cut, "fine", "the cut")
	t.eq(view.pots.sauce.says, "Too wet to take the smoke.", "what the pot says")
	for pot in view.pots:
		t.eq(w.state.pots[pot].fire.by, ["Alex"], pot + ": the host knows")
		t.eq(view.pots[pot].fire.keys(), ["heat", "seconds_left"], pot + " fire")
		t.eq(view.pots[pot].keys(), w.state.pots[pot].keys(), pot + " is whole")
	t.eq(all_keys(view).has("by"), false, "nobody's name")
	w.tick(50.0)
	var out := events_of(w, "fire_out")
	t.eq(out.map(func(e): return w.event_for_players(e).pot), ["sauce", "meat"], "which fire went out")

func test_view_keeps_what_players_need(t):
	var w := busy_dusk()
	var view: Dictionary = w.view_for_players()
	t.eq(view.forecast.guess, w.state.forecast.guess, "guess"); t.eq(view.forecast.weather, "clear", "weather")
	t.eq(view.players, w.state.players, "players"); t.eq(view.crates.size(), w.state.crates.size(), "crates")
	t.eq(view.yard.vehicles.size(), 2, "vehicles"); t.eq(view.plates.size(), 2, "plates")
	t.eq(view.tonight.plates[0].dish, "parmy", "tonight so far")

func test_view_is_a_copy(t):
	var w := busy_dusk()
	var before := w.snapshot()
	var view: Dictionary = w.view_for_players()
	view.players.clear(); view.yard.vehicles[0].square = 99; view.yard.diners.clear()
	view.plates.values()[0].parts.clear(); view.crates.clear(); view.forecast.guess.clear(); view.tonight.plates[0].clear()
	t.eq(w.state, before, "world")

func test_events_keep_secrets(t):
	var w := busy_dusk()
	var served: Dictionary = events_of(w, "served")[0]
	t.eq(served.saved_by, "Jo", "the world knows")
	var sent: Dictionary = w.event_for_players(served)
	t.eq(sent.has("parts_by") or sent.has("saved_by"), false, "no credit")
	t.eq(sent.size(), served.size() - 2, "everything else stays"); t.eq(sent.says, served.says, "says")
	sent.says = "changed"
	t.ok(served.says != "changed", "a copy"); t.ok(served.has("parts_by"), "the original keeps its credit")

func test_credit_comes_out_on_the_bonus_day(t):
	var event := {"id": 1, "type": "served", "parts_by": ["Jo"], "saved_by": "Jo"}
	for evening in [1, 2]:
		var w := World.start(evening, CREW, "cook")
		for day in 2:
			to_dusk(w); end_dusk(w)
		make_busy(w)
		end_dusk(w)
		t.ok(all_keys(w.state).has("parts_by"), "day 3 left some credit to hide")
		check_credit(t, w, event, false, "evening %d is over" % evening)
		w.state.last_day = 4
		w.state.over = false
		check_credit(t, w, event, false, "evening %d, the pause before day 4" % evening)
		var begun := World.from_snapshot(w.snapshot())
		everyone_ready(begun)
		t.eq(begun.state.phase, "prep", "day 4 begins")
		check_credit(t, begun, event, evening == 2, "evening %d, day 4 prep" % evening)
		make_busy(w)
		check_credit(t, w, event, evening == 2, "evening %d, day 4" % evening)
		end_dusk(w)
		check_credit(t, w, event, evening == 2, "evening %d, the pause after" % evening)
		t.eq(w.state.over, true, "done"); t.eq(w.state.yard.coming, [], "no day 5")

func check_credit(t, w: World, event: Dictionary, shown: bool, note: String) -> void:
	var keys := all_keys(w.view_for_players())
	for key in ["by", "parts_by", "saved_by"]:
		t.eq(keys.has(key), shown, "%s %s" % [note, key])
	t.eq(w.event_for_players(event) == event, shown, note + " event")
	for key in ["removed_job", "want", "wants", "coming", "crowd", "radio"]:
		t.eq(keys.has(key), false, "%s: %s stays secret" % [note, key])

func test_no_forecast_once_the_evening_is_over(t):
	for evening in [1, 2]:
		var w := World.start(evening, CREW)
		for day in 3:
			var forecast: Dictionary = w.view_for_players().forecast
			t.ok(forecast.has("weather") and forecast.has("guess"), "before day %d" % (day + 1))
			to_dusk(w); end_dusk(w)
		t.eq(w.state.over, true, "over")
		var keys := all_keys(w.view_for_players())
		t.eq(keys.has("weather") or keys.has("guess"), false, "evening %d, nothing about a day 4" % evening)
		w.state.last_day = 4
		w.state.over = false
		t.eq(w.view_for_players().forecast.guess, w.state.forecast.guess, "back once day 4 is on")

func test_odd_player_names_survive_the_view(t):
	var w := World.start(1, {"by": "cook", "want": "fire", "parts_by": ""})
	t.eq(w.view_for_players().players.keys(), ["by", "want", "parts_by"], "players")


# Requests from other people's PCs, and copies of the state.

func test_bad_yard_requests_are_refused(t):
	var w := busy_dusk()
	var junk := [null, 1.5, NAN, "x", 3, true, [], {}]
	var good := {TYPE_INT: 1, TYPE_STRING: "parmy", TYPE_ARRAY: []}
	var wants := {
		"park": {"vehicle": TYPE_INT, "square": TYPE_INT}, "take_order": {"diner": TYPE_INT}, "serve": {"diner": TYPE_INT},
		"plate": {"dish": TYPE_STRING, "crates": TYPE_ARRAY}, "taste": {"plate": TYPE_INT},
		"take_plate": {"plate": TYPE_INT}, "scrap_plate": {"plate": TYPE_INT}, "set_sign": {"line": TYPE_STRING},
	}
	for action in wants:
		refused(t, w, "Jo", action, {}, NONSENSE, action + " with nothing")
		for bad in wants[action]:
			for value in junk:
				if typeof(value) == wants[action][bad]:
					continue
				var args := {}
				for name in wants[action]:
					args[name] = good[wants[action][name]]
				args[bad] = value
				refused(t, w, "Jo", action, args, NONSENSE, "%s with %s %s" % [action, bad, value])
	for value in junk:
		if typeof(value) == TYPE_INT:
			continue
		refused(t, w, "Jo", "plate", {"dish": "parmy", "crates": [value]}, NONSENSE, "a crate that's %s" % [value])
		if value != null:
			refused(t, w, "Jo", "plate", {"dish": "parmy", "crates": [1], "splash": value}, NONSENSE, "a splash that's %s" % [value])

func test_odd_lists_of_parts(t):
	var w := dusk()
	var endless := []
	endless.resize(100000)
	endless.fill(9999)
	refused(t, w, "Sam", "plate", {"dish": "parmy", "crates": endless}, PARMY_TAKES, "a very long list")
	var typed: Array[int] = []
	typed.assign(heavy_parmy(w))
	refused(t, w, "Sam", "plate", {"dish": "parmy", "crates": typed, "splash": "jar"}, NONSENSE, "a typed list and a bad splash")
	accepted(t, w, "Sam", "plate", {"dish": "parmy", "crates": typed, "splash": crate(w, "pickle")}, "a typed list")
	var words: Array[String] = ["a", "b"]
	refused(t, w, "Jo", "plate", {"dish": "parmy", "crates": words, "splash": 1}, NONSENSE, "a list of words")

# The test runner fails a test that logs any engine error, so these also show that nothing is logged.
func test_typed_requests_log_nothing(t):
	var w := prep()
	var numbers: Dictionary[int, int] = {1: 2}
	var lists: Dictionary[Array, Array] = {[1]: [2]}
	var flags: Dictionary[bool, String] = {true: "hill"}
	for args in [numbers, lists, flags]:
		for action in ["pick", "take", "lay_fire", "set_board", "plate", "ready", "open_crock"]:
			var why: String = "The crock isn't ready until day 3." if action == "open_crock" else NONSENSE
			refused(t, w, "Sam", action, args, why, "%s with %s" % [action, args])
	var ints: Array[int] = [1, 2, 3, 4]
	var two: Array[int] = [1, 2]
	refused(t, w, "Sam", "lay_fire", {"logs": ints, "label": "x"},
		"Those won't burn together. Use four dry gum, four dry pine, or two dry pine and two green gum.", "numbered logs")
	refused(t, w, "Sam", "set_board", {"dishes": two}, "We can only do the parmy, the roll or the salad.", "numbered dishes")
	var good: Dictionary[String, String] = {"bed": "hill"}
	accepted(t, w, "Sam", "pick", good, "a typed dictionary that makes sense")

func test_yard_actions_wait_for_dusk(t):
	var w := prep()
	var tries := {"park": {"vehicle": 1, "square": 1}, "take_order": {"diner": 1}, "serve": {"diner": 1}, "bell": {}}
	for action in tries:
		refused(t, w, "Jo", action, tries[action], "Not just now.", action)

func test_no_plates_before_dusk(t):
	var w := prep()
	var args := {"dish": "roll", "crates": parts_for(w, "hearty")}
	refused(t, w, "Sam", "plate", args, "Too early to plate up. Wait for dusk.", "prep")
	w.state.phase = "practice"
	accepted(t, w, "Sam", "plate", args, "practice")
	w.request("Sam", "leave_plate")
	w.state.phase = "dusk"
	accepted(t, w, "Sam", "plate", args, "dusk")

func test_dusk_survives_being_sent(t):
	var w := busy_dusk()
	w.take_events()
	var diner: int = w.state.yard.diners[1].id
	var sent: Dictionary = bytes_to_var(var_to_bytes(w.state))
	t.eq(sent, w.state, "equal")
	var copy := World.from_snapshot(sent)
	for each: World in [w, copy]:
		each.tick(50.0)
		each.request("Sam", "serve", {"diner": diner})
		each.tick(200.0)
	t.eq(w.state.last_night.plates.size(), 2, "the second plate was served")
	t.eq(copy.state, w.state, "carries on the same"); t.eq(copy.take_events(), w.take_events(), "same events")
	t.eq(bytes_to_var(var_to_bytes(w.view_for_players())), w.view_for_players(), "the view too")

func test_small_and_big_ticks_make_the_same_dusk(t):
	var big := busy_dusk()
	var small := World.from_snapshot(big.snapshot())
	big.take_events()
	big.tick(150.0)
	for i in 1500:
		small.tick(0.1)
	t.eq(ids_of(small.state.yard.vehicles), ids_of(big.state.yard.vehicles), "vehicles")
	t.eq(small.state.tonight, big.state.tonight, "tonight"); t.eq(small.take_events(), big.take_events(), "events")

func odd_keys(value: Variant) -> Array:
	var found := []
	if value is Dictionary:
		for key in value:
			if not typeof(key) in [TYPE_STRING, TYPE_INT]:
				found.append(key)
			found.append_array(odd_keys(value[key]))
	elif value is Array:
		for item in value:
			found.append_array(odd_keys(item))
	return found

func test_state_has_plain_keys(t):
	var w := busy_dusk()
	end_dusk(w)
	make_busy(w)
	t.eq(odd_keys(w.state), [], "strings and ids only")
