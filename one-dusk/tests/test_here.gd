extends "res://tests/pages_kit.gd"

# The E key, its icon and any few words beside the station I'm at.


func here(station: String, view: Dictionary) -> Dictionary:
	return Here.at(station, StationUse.at(station, view, "Sam"), view, "Sam")


func test_e_shows_what_it_will_do(t):
	var view := view_in()
	t.eq(here("hill", view), {"icon": "tomato", "words": "Barely ripe.", "is_warning": false}, "pick")
	t.eq(here("creek", view).icon, "creek_tomato", "the other bed")
	t.eq(here("wood", view).icon, "logs", "a choice shows what the station is for")
	add(view, 40, "tomato", "held:Sam")
	t.eq([here("shelves", view).icon, here("sauce_pot", view).icon, here("chopping_board", view).icon], ["put_down", "load", "knife"], "with tomatoes")

func test_a_pot_that_is_catching_is_a_warning(t):
	var view := view_in()
	in_pot(view, 41, "sauce")
	t.eq(here("sauce_pot", view), {"icon": "spoon", "words": "", "is_warning": false}, "nothing to say")
	view.pots.sauce.says = Lines.CATCHING
	t.eq(here("sauce_pot", view), {"icon": "spoon", "words": "Catching!", "is_warning": true}, "stir it")
	view.pots.sauce.says = Lines.BOILED_DOWN
	t.eq([here("sauce_pot", view).words, here("sauce_pot", view).is_warning], [Lines.BOILED_DOWN, false], "worth knowing")

func test_nothing_to_do_shows_no_key(t):
	var view := view_in()
	t.eq(here("sauce_pot", view).icon, "", "an empty pot and empty hands")
	t.eq(here("rack", view).icon, "", "an empty rack")
	view.beds.hill.crates = 0
	t.eq([here("hill", view).icon, here("hill", view).words], ["", "All picked"], "nothing left to pick")
	t.eq(Here.at("", {}, view, "Sam"), Here.NOTHING, "nowhere")
	t.eq(Here.at("pass", {}, view, "Sam").icon, "", "a station that does nothing yet")

func test_deliveries(t):
	var view := view_in()
	t.eq(here("drop", view).icon, "plank", "only planks to buy")
	add(view, 40, "bread", "road")
	t.eq(here("drop", view).icon, "bread", "the last crate")
	add(view, 41, "beef", "road")
	t.eq(here("drop", view).icon, "pick_up", "a choice")

func test_words_are_few(t):
	for view in [view_in(), full_view(), full_view("dusk", 3), view_in("pause")]:
		for station in Stations.places(view):
			var words: String = here(station, view).words
			t.ok(words.split(" ", false).size() <= 6 and not words.contains("E: "), "%s: %s" % [station, words])
