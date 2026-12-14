const UP := -PI / 2.0
const DOWN := PI / 2.0


func view_with(changes := {}) -> Dictionary:
	var view := World.start(1, {"Sam": "cook", "Alex": "grower"}).view_for_players()
	view.merge(changes, true)
	return view

func with_vehicles(vehicles: Array, diners := []) -> Dictionary:
	var view := view_with({"phase": "dusk"})
	view.yard.vehicles = vehicles
	view.yard.diners = diners
	return view

func vehicle(id: int, square: int, kind := "semi", squares := 3) -> Dictionary:
	return {"id": id, "kind": kind, "squares": squares, "col": false, "loose": false, "square": square, "seconds_left": 30.0}

func diner(id: int, vehicle_id: int) -> Dictionary:
	return {"id": id, "vehicle": vehicle_id, "says": "", "bench": false, "patience": 60.0, "served": false}


func test_every_station_can_be_used_from_beside_it(t):
	var view := view_with()
	var blocked := Walking.blocked_cells(view)
	var open := Walking.open_ground(blocked)
	for name in Layout.STATIONS:
		var rect: Rect2i = Layout.STATIONS[name]
		var found := false
		for cell: Vector2i in open:
			if not rect.grow(1).has_point(cell):
				continue
			var spot := Vector2(cell) + Vector2.ONE / 2.0
			found = found or Stations.near(spot, (Vector2(rect.get_center()) - spot).angle(), view) == name
		t.ok(found, name)

func test_too_far_is_nothing(t):
	var view := view_with()
	t.eq(Stations.near(Vector2(20.5, 7.5), UP, view), "", "open ground")
	t.eq(Stations.near(Vector2(21.5, 2.0 + Stations.REACH - 0.05), UP, view), "radio", "just in reach")
	t.eq(Stations.near(Vector2(21.5, 2.0 + Stations.REACH + 0.05), UP, view), "", "just out of reach")

# One row reaches both pots, so it depends which way you look.
func test_facing_picks_between_two_pots(t):
	var view := view_with()
	t.eq(Stations.near(Vector2(10.0, 6.5), UP, view), "sauce_pot", "looking up the map")
	t.eq(Stations.near(Vector2(10.0, 6.5), DOWN, view), "meat_pot", "looking down the map")
	t.eq(Stations.near(Vector2(8.0, 6.5), DOWN, view), "meat_fire", "and the fires")

func test_vehicles_are_stations_too(t):
	var view := with_vehicles([vehicle(7, 1), vehicle(9, 0)])
	t.eq(Stations.near(Vector2(3.5, 13.5), DOWN, view), "vehicle:7", "parked")
	t.eq(Stations.number_in("vehicle:7"), 7, "its id")
	t.eq(Stations.number_in("rack"), 0, "a station has none")
	var waiting := YardSpots.vehicle_rect(view.yard.vehicles[1], view.yard.vehicles)
	t.eq(Stations.near(Vector2(waiting.get_center().x, 15.7), DOWN, with_vehicles([vehicle(9, 0)])), "vehicle:9", "waiting on the road")

func test_the_build_area_only_when_nothing_else_is_near(t):
	var view := view_with()
	t.eq(Stations.near(Vector2(15.5, 10.5), UP, view), Stations.BUILD_AREA, "in the middle of it")
	t.eq(Stations.near(Vector2(10.0, 9.5), UP, view), "meat_pot", "the pot comes first")

func test_crates_on_the_ground(t):
	var view := view_with()
	view.crates[40] = Food.make("beef").merged({"id": 40, "where": "ground", "position": Vector2(20.0, 7.0)}, true)
	t.eq(Stations.near(Vector2(20.4, 7.2), UP, view), "crate:40", "dropped by someone who left")

func test_words_for_every_station(t):
	var view := view_with({"phase": "prep"})
	for name in Layout.STATIONS.keys() + [Stations.BUILD_AREA]:
		t.ok(StationWords.prompt(name, view) != "", name)
	t.ok(StationWords.prompt("creek", view).ends_with("\nE: pick creek tomatoes"), "creek")
	t.eq(StationWords.prompt("", view), "", "nowhere")

func test_words_follow_what_is_going_on(t):
	var view := view_with({"phase": "prep"})
	t.eq(StationWords.prompt("sauce_fire", view), "E: light the sauce fire", "out")
	view.pots.sauce.fire.heat = "flame"
	t.ok(StationWords.prompt("sauce_fire", view).ends_with("\nE: feed the sauce fire"), "burning")
	view.pots.meat.merge({"says": Lines.SMOKY_ENOUGH, "crate": 50}, true)
	t.eq(StationWords.prompt("meat_pot", view), "Smoky enough.\nE: use the meat pot", "what the pot says")
	view.beds.hill.crates = 0
	t.eq(StationWords.prompt("hill", view), "All picked", "nothing to press")
	t.eq(StationWords.prompt("radio", view), "E: answer the radio", "calling")
	view.forecast.heard_by = "Alex"
	t.eq(StationWords.prompt("radio", view), "Alex caught the news", "answered")

func test_words_for_vehicles(t):
	var view := with_vehicles([vehicle(7, 0), vehicle(8, 4, "caravan", 2), vehicle(9, 1, "ute", 1)], [diner(20, 8)])
	t.eq(StationWords.prompt("vehicle:7", view), "E: park the semi", "waiting")
	t.eq(StationWords.prompt("vehicle:8", view), "E: take an order", "nobody has asked them")
	view.yard.orders = [20]
	t.ok(not StationWords.prompt("vehicle:8", view).contains("E: "), "ordered, and there's no plate in my hands")
	view.yard.vehicles[1].loose = true
	t.eq(StationWords.prompt("vehicle:8", view, "Sam"), "E: fix their tray board", "empty hands")
	view.players.Sam.holding = {"what": "plate", "id": 50}
	t.eq(StationWords.prompt("vehicle:8", view, "Sam"), "E: serve them", "with a plate in hand")
	view.yard.vehicles[1].loose = false
	view.yard.diners[0].served = true
	t.eq(StationWords.prompt("vehicle:8", view), "They're all done", "fed")
	view.yard.vehicles[2].loose = true
	t.eq(StationWords.prompt("vehicle:9", view), "E: fix their tray board", "loose board")
	t.eq(StationWords.prompt("vehicle:99", view), "", "already gone")
	t.eq(StationWords.prompt("crate:99", view), "", "already taken")

func has_number(words: String) -> bool:
	return range(10).any(func(digit): return words.contains(str(digit)))

func test_beds_say_how_ripe_they_are(t):
	var view := view_with({"phase": "prep"})
	var seen := []
	for ripeness in range(Tuning.RIPENESS_MIN, Tuning.RIPENESS_MAX + 1):
		view.beds.hill.ripeness = ripeness
		var words := StationWords.prompt("hill", view)
		t.ok(not has_number(words), "no numbers in '%s'" % words)
		t.ok(not seen.has(words), "'%s' isn't used twice" % words)
		seen.append(words)
	t.eq(seen[0], "Still green.\nE: pick hill tomatoes", "the least ripe")

func test_fires_say_what_kind_they_are(t):
	var view := view_with({"phase": "prep"})
	var seen := []
	for heat in Tuning.FIRE_SECONDS_PER_KG:
		view.pots.meat.fire = {"heat": heat, "seconds_left": 60.0}
		var words := StationWords.prompt("meat_fire", view)
		t.ok(words.to_lower().contains(heat), "'%s' uses the word %s" % [words, heat])
		t.ok(not has_number(words), "no numbers in '%s'" % words)
		t.ok(not seen.has(words), "'%s' isn't used twice" % words)
		seen.append(words)


# Vehicle 8's diner sits at a bench right by the meat pot, far from the vehicle.
const SEAT := Vector3i(11, 9, 0)
const BY_THE_BENCH := Vector2(10.7, 9.7)

func bench_view() -> Dictionary:
	var view := with_vehicles([vehicle(8, 4, "caravan", 2)], [diner(20, 8)])
	view.builds = [{"what": "bench", "cell": Vector2i(11, 9)}]
	return view

func test_a_seated_diner_stands_for_their_vehicle(t):
	var view := bench_view()
	t.eq(Stations.near(BY_THE_BENCH, 0.0, view, {8: [SEAT]}), "vehicle:8", "beside them")
	t.eq(Stations.near(BY_THE_BENCH, 0.0, view), "meat_pot", "nobody sitting there")
	t.eq(Stations.near(Vector2(10.4, 6.5), DOWN, view, {8: [SEAT]}), "meat_pot", "too far to reach")

func test_a_plate_in_hand_means_the_diner_and_not_the_pot(t):
	var view := bench_view()
	var by_the_pot := Vector2(10.5, 9.2)
	t.eq(Stations.near(by_the_pot, UP, view, {8: [SEAT]}), "meat_pot", "empty hands, looking at the pot")
	t.eq(Stations.near(by_the_pot, UP, view, {8: [SEAT]}, true), "vehicle:8", "with a plate")
	t.eq(Stations.near(by_the_pot, UP, view, {}, true), "meat_pot", "nobody to give it to")
	t.eq(Stations.near(Vector2(6.5, 13.4), DOWN, view, {8: [SEAT]}, true), "vehicle:8", "at their vehicle")

# Someone served stays by their vehicle, and shouldn't draw a plate away from someone who's still hungry.
func test_a_plate_goes_to_whoever_is_still_waiting(t):
	var view := with_vehicles([vehicle(7, 1), vehicle(8, 4, "ute", 1)], [diner(20, 7), diner(21, 8)])
	var between := Vector2(4.9, 13.4)
	t.eq(Stations.near(between, DOWN, view, {}, true), "vehicle:7", "both are waiting, and this one's nearer")
	view.yard.diners[0].served = true
	t.eq(Stations.near(between, DOWN, view, {}, true), "vehicle:8", "that one has eaten")
	view.yard.diners[1].patience = 0.0
	t.eq(Stations.near(between, DOWN, view, {}, true), "vehicle:7", "nobody's waiting, so it's back to the nearest")
