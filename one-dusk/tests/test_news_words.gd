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
	var asked := {"name": "Sam", "color": "red", "hat": "cap", "gender": "male"}
	t.eq(NewsWords.about_me(asked, asked), [], "nothing")
	t.eq(NewsWords.about_me(asked, asked.merged({"color": "blue"}, true)), ["Someone's in red already, so you're in blue."], "color")
	t.eq(NewsWords.about_me(asked, asked.merged({"name": "Sam 2"}, true)), ["There's a Sam here already, so you're Sam 2."], "name")

# A fact for the two people it could matter to, while it still can. What to do about it is theirs.
func test_the_news_matters_to_the_cook_and_fire(t):
	var view := World.start(1, {"Sam": "cook", "Jo": "fire", "Kit": "yard_boss", "Alex": "builder"}).view_for_players()
	view.phase = "prep"
	var after := view.duplicate(true)
	after.forecast.heard_by = "Kit"
	t.eq(NewsWords.heard_the_news(view, after, "Sam"), ["Kit's heard tonight's news. You can still change the board."], "the Cook")
	t.eq(NewsWords.heard_the_news(view, after, "Jo"), ["Kit's heard tonight's news. It might change your fire."], "Fire")
	t.eq(NewsWords.heard_the_news(view, after, "Alex"), [], "nothing for the Builder")
	t.eq(NewsWords.heard_the_news(view, after, "Kit"), [], "or for Kit")
	t.eq(NewsWords.heard_the_news(after, after, "Sam"), [], "only once")
	t.eq(NewsWords.heard_the_news({}, after, "Sam"), [], "and not on the way back in")
	after.pots.meat.merge({"crate": 41, "fire": {"heat": "smoke", "seconds_left": 100.0}}, true)
	t.eq(NewsWords.heard_the_news(view, after, "Jo"), [], "too late for the beef")
	after.forecast.heard_by = "Jo"
	t.eq(NewsWords.heard_the_news(view, after, "Jo"), [], "Jo heard it")
