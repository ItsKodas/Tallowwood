# The lines that say who came and went, and what changed about me on the way in.

func players(here: Dictionary) -> Dictionary:
	var out := {}
	for player in here:
		out[player] = {"connected": here[player]}
	return out


func test_coming_and_going_in_the_lobby(t):
	t.eq(NewsWords.came_and_went(["Sam"], ["Sam", "Jo"], "Sam"), ["Jo's here."], "in")
	t.eq(NewsWords.came_and_went(["Sam", "Jo", "Kit"], ["Sam"], "Sam"), ["Jo's gone.", "Kit's gone."], "out")
	t.eq(NewsWords.came_and_went([], ["Sam", "Jo"], "Jo"), [], "nothing about whoever was here before me")

func test_dropping_out_and_coming_back_during_a_day(t):
	t.eq(NewsWords.dropped_and_back(players({"Sam": true, "Jo": true}), players({"Sam": true, "Jo": false})), ["Jo dropped out. They can come back any time."], "out")
	t.eq(NewsWords.dropped_and_back(players({"Sam": true, "Jo": false}), players({"Sam": true, "Jo": true})), ["Jo's back."], "back")
	t.eq(NewsWords.dropped_and_back({}, players({"Sam": true, "Jo": false})), [], "nothing on the first view")

func test_what_changed_about_me(t):
	var asked := {"name": "Sam", "color": "red", "hat": "cap", "pronoun": "he"}
	t.eq(NewsWords.about_me(asked, asked), [], "nothing")
	t.eq(NewsWords.about_me(asked, asked.merged({"color": "blue"}, true)), ["Someone's in red already, so you're in blue."], "color")
	t.eq(NewsWords.about_me(asked, asked.merged({"name": "Sam 2"}, true)), ["There's a Sam here already, so you're Sam 2."], "name")
