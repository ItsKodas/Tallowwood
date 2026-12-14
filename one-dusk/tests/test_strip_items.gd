extends "res://tests/pages_kit.gd"

# A page of rows and buttons, turned into icons to choose from.


func items(page: Dictionary, view := view_in()) -> Array:
	return StripItems.from(page, view)

func button(text: String, ask := "stir", icon := "") -> Dictionary:
	var out := {"text": text, "do": {"ask": ask, "args": {}}}
	return out if icon == "" else out.merged({"icon": icon})

func row_of(buttons: Array, key := "thing", name := "Hill tomatoes, hot", detail := "Enough for 8 plates.") -> Dictionary:
	return {"key": key, "name": name, "detail": detail, "buttons": buttons}

func page_of(rows: Array) -> Dictionary:
	return {"title": "Things", "lines": [], "rows": rows}


func test_a_choice_is_named_by_its_button(t):
	var one: Dictionary = items(page_of([row_of([button("Stir it")], "stir", "", "Keeps it from catching.")]))[0]
	t.eq([one.key, one.icon, one.name, one.detail], ["stir", "spoon", "Stir it", "Keeps it from catching."], "stir")
	t.eq([one.main.do.ask, one.second], ["stir", {}], "one action")

func test_a_thing_keeps_its_name_short_and_the_rest_for_later(t):
	var one: Dictionary = items(page_of([row_of([button("Pick up", "take"), button("Taste", "taste")])]))[0]
	t.eq([one.name, one.detail], ["Hill tomatoes", "Hot. Enough for 8 plates."], "the rest is in the explanation")
	t.eq([one.main.text, one.main.icon, one.second.text, one.second.icon], ["Pick up", "pick_up", "Taste", "taste"], "two actions")

func test_a_thing_you_cannot_use_says_why_at_once(t):
	var one: Dictionary = items(page_of([row_of([], "dry_gum", "Dry gum, none left"), row_of([button("Put one on", "feed")])]))[0]
	t.eq([one.name, one.main, one.second], ["Dry gum, none left", {}, {}], "no action")

func test_a_third_button_gets_its_own_icon(t):
	var found := items(page_of([row_of([button("Take it", "take_plate"), button("Taste", "taste"), button("Scrap", "scrap_plate")], "plate:3", "A parmy, hot")]))
	t.eq(found.map(func(one): return one.name), ["A parmy", "Scrap"], "two things to point at")
	t.eq([found[1].icon, found[1].main.do.ask, found[1].detail], ["bin", "scrap_plate", "A parmy, hot."], "and it says which plate")
	t.ok(found[0].key != found[1].key, "told apart")

func test_a_page_with_nothing_to_press_is_only_words(t):
	var page := {"title": "The radio", "lines": ["Storm tonight.", "Plenty of trucks."], "rows": [row_of([], "tell", "Only you heard that.", "Tell the others.")]}
	t.eq(items(page), [], "no icons")
	t.eq(StripItems.words(page), "Storm tonight.\nPlenty of trucks.\nOnly you heard that. Tell the others.", "all of it at once")

func test_an_explanation_has_what_the_page_knows_too(t):
	var page := page_of([row_of([button("Stir it")], "stir", "", "Keeps it from catching.")]).merged({"lines": ["Hill tomato sauce.", "Tall flame."], "detail": "One more thing."}, true)
	t.eq(StripItems.explain(page, items(page)[0]), "Hill tomato sauce. Tall flame.\nKeeps it from catching.\nOne more thing.", "short lines together")

func test_a_page_with_parts_missing_still_works(t):
	var found := items({"title": "Bare", "rows": [{"key": "a", "buttons": [{"text": "Go", "do": {"ask": "bell", "args": {}}}]}]})
	t.eq([found[0].name, found[0].icon, found[0].detail], ["Go", "bell", ""], "no name, no detail, no icon, no lines")

func test_every_kitchen_page_names_things_in_a_few_words(t):
	for view in [full_view(), full_view("dusk", 3)]:
		for page in every_page(view):
			for one in items(page, view):
				# Two vehicles that look the same take more telling apart.
				t.ok(one.name.split(" ").size() <= (7 if one.group == "tickets" else 4), "%s: '%s'" % [page.title, one.name])

func test_a_row_can_say_more_about_itself(t):
	var one: Dictionary = items(page_of([row_of([button("Make it", "plate")], "parmy", "Parmy, big").merged({"label": "Make a parmy, big", "group": "dishes", "makes": true})]))[0]
	t.eq([one.name, one.detail, one.group, one.makes, one.is_on, one.at_once], ["Make a parmy, big", "Enough for 8 plates.", "dishes", true, false, false], "its own words, whole")

# Choosing well takes the forecast, and what fine and chunky do.
func test_the_board_and_the_chopping_say_it_all_straight_away(t):
	var view := view_in("pause")
	var board := BoardPage.page(view, "Sam")
	for one in items(board, view):
		t.ok(one.at_once, "%s doesn't wait for me to rest on it" % one.name)
	t.ok(StripItems.explain(board, items(board, view)[0]).contains(ForecastWords.lines(view)[0]), "and the forecast comes with it")
	view.phase = "prep"
	add(view, 41, "tomato", "held:Sam")
	for one in items(ChopPage.page(view, "Sam"), view):
		t.ok(one.at_once, "%s too" % one.name)
