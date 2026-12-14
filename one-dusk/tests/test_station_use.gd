extends "res://tests/pages_kit.gd"

# What E does at each station, for me, Sam.


func use(station: String, view: Dictionary) -> Dictionary:
	return StationUse.at(station, view, "Sam")

func asks(deed: Dictionary) -> Array:
	return [deed.get("ask"), deed.get("args")]

func opens(deed: Dictionary, view: Dictionary) -> String:
	return deed.open.call(view, "Sam").get("title", "") if deed.has("open") else "nothing"


func test_one_press_jobs(t):
	var view := view_in()
	t.eq(asks(use("hill", view)), ["pick", {"bed": "hill"}], "hill bed")
	t.eq(asks(use("creek", view)), ["pick", {"bed": "creek"}], "creek bed")
	add(view, 40, "beef", "ground")
	t.eq(asks(use("crate:40", view)), ["take", {"crate": 40}], "off the ground")
	t.eq(use("crate:41", view), {}, "already gone")
	add(view, 42, "cheese", "road")
	t.eq(asks(use("drop", view)), ["take", {"crate": 42}], "the last delivery")
	add(view, 43, "bread", "held:Sam")
	t.eq(asks(use("shelves", view)), ["put", {"spot": "shelf"}], "onto the shelves")

func test_pots_in_one_press(t):
	var view := view_in()
	add(view, 40, "tomato", "held:Sam")
	t.eq(asks(use("sauce_pot", view)), ["load_pot", {"pot": "sauce"}], "in it goes")
	t.eq(asks(use("meat_pot", view)), ["load_pot", {"pot": "meat"}], "the wrong pot, and the host says why")
	in_pot(view, 41, "sauce")
	view.pots.sauce.says = Lines.CATCHING
	t.eq(asks(use("sauce_pot", view)), ["stir", {"pot": "sauce"}], "stir it, even with full hands")
	view.pots.sauce.says = ""
	t.eq(opens(use("sauce_pot", view), view), "Sauce pot", "a real choice")

func test_choices_open_a_panel(t):
	var view := view_in()
	for crate in [[40, "bread", "road"], [41, "beef", "road"], [42, "pickle", "shelf"]]:
		add(view, crate[0], crate[1], crate[2])
	view.rack = [{"id": 60, "heat": "coals", "label": "BEEF"}]
	in_pot(view, 43, "meat")
	var titles := {"drop": "Deliveries", "shelves": "Shelves", "meat_pot": "Meat pot", "sauce_fire": "Sauce fire", "meat_fire": "Meat fire", "rack": "Laid fires", "wood": "Wood pile"}
	for station in titles:
		t.eq(opens(use(station, view), view), titles[station], station)
	add(view, 44, "tomato", "held:Sam")
	t.eq(opens(use("chopping_board", view), view), "Chopping board", "with tomatoes")

# Money belongs to everyone, so nobody spends it by pressing E once too often.
func test_planks_are_never_bought_in_one_press(t):
	var view := view_in()
	t.eq(opens(use("drop", view), view), "Deliveries", "nothing else there")
	view.today.planks_bought = true
	t.eq(asks(use("drop", view)), ["buy", {"item": "planks"}], "none left, and the host says so")

func test_nothing_to_use_says_what_is_missing(t):
	var view := view_in()
	for station in ["sauce_pot", "meat_pot", "shelves", "rack", "chopping_board"]:
		t.ok(use(station, view).get("say", "") != "", station)

# Whatever the rules would refuse, the host says why.
func test_the_host_explains_what_cannot_be_chopped(t):
	for changes in [["beef", {}], ["tomato", {"cut": "fine"}], ["tomato", {"cooked": true}]]:
		var view := view_in()
		add(view, 40, changes[0], "held:Sam", changes[1])
		t.eq(use("chopping_board", view).get("ask"), "chop", str(changes))
		t.ok(not use("chopping_board", view).still.call(view, "Sam"), "so no time is spent on it")

func test_the_next_tasks_stations_do_nothing(t):
	var view := view_in("dusk")
	view.yard.vehicles = [{"id": 7, "kind": "semi", "squares": 3, "col": false, "loose": true, "square": 1, "seconds_left": 30.0}]
	for station in ["pass", "radio", "sign", "vehicle:7", Stations.BUILD_AREA, ""]:
		t.eq(use(station, view), {}, station)

func test_the_prompt_says_what_e_does(t):
	var view := view_in()
	add(view, 40, "tomato", "held:Sam")
	t.eq(StationWords.prompt("shelves", view, "Sam"), "E: put it on the shelves", "full hands at the shelves")
	t.eq(StationWords.prompt("sauce_pot", view, "Sam"), "E: put it in the sauce pot", "an empty pot")
	in_pot(view, 41, "sauce")
	view.pots.sauce.says = Lines.CATCHING
	t.eq(StationWords.prompt("sauce_pot", view, "Sam"), Lines.CATCHING + "\nE: stir it", "catching")
	view.pots.sauce.says = ""
	t.eq(StationWords.prompt("sauce_pot", view, "Sam"), "E: use the sauce pot", "a choice")
