extends "res://tests/pages_kit.gd"

# Where the arrow points for a goal.


func station(ask: String, args := {}, view := view_in()) -> String:
	return AskPlaces.station_for({"who": "Cook", "text": "", "ask": ask, "args": args}, view)


func test_every_action_belongs_somewhere(t):
	var view := full_view("dusk", 3)
	add(view, 41, "bread", "ground")
	view.yard.vehicles = [{"id": 7, "kind": "semi", "squares": 3, "col": false, "loose": true, "square": 1, "seconds_left": 30.0}]
	view.yard.diners = [{"id": 20, "vehicle": 7, "says": "", "bench": false, "patience": 60.0, "served": false}]
	var args := {"bed": "hill", "crate": 41, "pot": "meat", "vehicle": 7, "diner": 20}
	for action in World._actions().keys() + Kitchen.actions().keys() + Yard.actions().keys() + Building.actions().keys():
		var found := station(action, args, view)
		t.eq(found != "", action != "ready", "%s: '%s'" % [action, found])
		if found != "":
			t.ok(Stations.places(view).has(found) or found == Stations.BUILD_AREA, "%s is a real station" % found)

func test_the_right_one(t):
	var view := view_in()
	add(view, 41, "bread", "shelf")
	add(view, 42, "bread", "road")
	add(view, 43, "bread", "ground")
	t.eq([station("take", {"crate": 41}, view), station("take", {"crate": 42}, view), station("take", {"crate": 43}, view)], ["shelves", "drop", "crate:43"], "wherever the crate is")
	t.eq([station("pick", {"bed": "creek"}), station("stir", {"pot": "sauce"}), station("feed", {"pot": "meat"})], ["creek", "sauce_pot", "meat_fire"], "which bed, pot and fire")
	t.eq([station("plate"), station("buy"), station("open_crock"), station("set_board")], ["pass", "drop", "shelves", "pass"], "the rest")

func test_a_goal_can_name_its_own_station(t):
	t.eq(AskPlaces.station_for({"ask": "plate", "args": {}, "station": "shelves"}, view_in()), "shelves", "its own comes first")
	t.eq(AskPlaces.station_for({"ask": "plate", "args": {}, "station": ""}, view_in()), "pass", "or its ask")
	t.eq(AskPlaces.station_for({"ask": "", "args": {}}, view_in()), "", "or nowhere")

func test_things_that_have_gone(t):
	for one in [["take", {"crate": 99}], ["serve", {"diner": 99}], ["take", {}], ["flibbet", {}]]:
		t.eq(station(one[0], one[1]), "", str(one))

# Bots play both evenings, and every goal that can be started has somewhere to point.
func test_every_real_goal_points_somewhere(t):
	var looks := {"count": 0}
	var check := func(world: World):
		looks.count += 1
		if looks.count % 40 != 0:
			return
		var view := world.view_for_players()
		for player in view.players:
			var goal := Goals.goal(view, player)
			if not goal.ask in ["", "ready"]:
				var found := AskPlaces.station_for(goal, view)
				t.ok(Stations.places(view).has(found) or found == Stations.BUILD_AREA, "%s: '%s'" % [goal.text, found])
				t.ok(Icons.for_goal(goal, view) != "", goal.text)
	BotEvening.play(1, 5, Callable(), check)
	BotEvening.play(2, 2, Callable(), check)

# A truck's people can be sitting at a bench across the yard from it.
func test_fixing_points_at_the_truck_and_serving_at_its_people(t):
	var view := view_in()
	view.yard.vehicles = [{"id": 7, "kind": "semi", "squares": 3, "col": false, "loose": true, "square": 1, "seconds_left": 30.0}]
	view.yard.diners = [{"id": 20, "vehicle": 7, "says": "", "bench": true, "patience": 60.0, "served": false}]
	var truck: Vector2 = Stations.places(view)["vehicle:7"].get_center()
	var seat := Vector3i(12, 8, 0)
	var seats := {7: [seat]}
	var theirs := YardSpots.seat_spot(seat)
	for one in [["patch", truck], ["park", truck], ["serve", theirs]]:
		var above: Vector3 = StationTops.above_goal({"ask": one[0], "args": {"vehicle": 7, "diner": 20}}, view, seats, theirs)
		t.eq(Vector2(above.x, above.z), one[1], one[0])
	t.eq(StationTops.above_goal({"ask": "ready", "args": {}}, view, seats, theirs), null, "nowhere")
