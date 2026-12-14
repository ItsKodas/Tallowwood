extends "res://tests/pages_kit.gd"

# One goal for each player, from the view alone. It can always be done right now.

const LOOKS_BETWEEN_CHECKS := 12


func goal_for(view: Dictionary, badge: String) -> Dictionary:
	view.players.Sam.badge = badge
	return Goals.goal(view, "Sam")

func check_text(t, goal: Dictionary, what: String) -> void:
	t.ok(goal.text.length() > 10 and goal.text.ends_with("."), what + " says something: " + goal.text)
	var words: PackedStringArray = goal.text.to_lower().trim_suffix(".").replace(",", "").split(" ")
	t.ok(not words.has("wait"), "%s is never told to wait: %s" % [what, goal.text])
	t.ok(goal.who != "", what + " says whose job it is")


func test_each_badge_starts_with_its_own_job(t):
	var view := view_in()
	add(view, 41, "beef", "shelf")
	add(view, 42, "bread", "road")
	add(view, 43, "tomato", "shelf", {"cut": "fine"})
	var firsts := {
		"grower": ["Grower", "pick"], "cook": ["Cook", "take"], "fire": ["Fire", "take"],
		"builder": ["Builder", "take"], "yard_boss": ["Yard Boss", "answer_radio"],
	}
	for badge in firsts:
		var goal := goal_for(view, badge)
		t.eq([goal.who, goal.ask], firsts[badge], "%s: %s" % [badge, goal.text])
	t.eq(goal_for(view, "grower").text, "Pick tomatoes for tonight's roll.", "for the dish that has none yet")
	t.eq(goal_for(view, "cook").args, {"crate": 43}, "the chopped ones")
	t.eq(goal_for(view, "fire").args, {"crate": 41}, "the beef")
	t.eq(goal_for(view, "builder").args, {"crate": 42}, "the delivery")

func test_dusk_jobs(t):
	var view := view_in("dusk")
	view.yard.vehicles = [
		{"id": 7, "kind": "semi", "squares": 3, "col": false, "loose": false, "square": 0, "seconds_left": 30.0},
		{"id": 8, "kind": "ute", "squares": 1, "col": false, "loose": true, "square": 1, "seconds_left": 30.0},
	]
	view.yard.diners = [{"id": 20, "vehicle": 8, "says": "", "bench": false, "patience": 60.0, "served": false}]
	t.eq(goal_for(view, "yard_boss").ask, "park", "park the semi")
	var builder := goal_for(view, "builder")
	t.eq([builder.ask, builder.text.contains("board")], ["take_order", true], "E takes their order first: " + builder.text)
	view.yard.orders = [20]
	t.eq(goal_for(view, "builder").ask, "patch", "then fix the board")
	view.yard.orders = []
	view.yard.squares = 3
	t.eq(goal_for(view, "yard_boss").ask, "take_order", "no room for it, so take an order")
	view.yard.orders = [20]
	for kind in ["chicken", "cheese"]:
		add(view, 50 if kind == "chicken" else 51, kind, "shelf")
	add(view, 52, "tomato", "shelf", {"cooked": true})
	view.yard.vehicles = [view.yard.vehicles[1].merged({"loose": false}, true)]
	var goal := goal_for(view, "yard_boss")
	t.eq([goal.ask, goal.args.dish], ["plate", "parmy"], "what can be made")
	t.ok(not goal.text.contains("parmy") and not goal.text.contains("roll"), "and it doesn't say which dish to make: " + goal.text)
	view.plates[80] = {"id": 80, "dish": "parmy", "parts": [], "splash": null, "where": "pass"}
	t.eq(goal_for(view, "yard_boss").ask, "take_plate", "take one out")
	view.plates[80].where = "held:Sam"
	view.players.Sam.holding = {"what": "plate", "id": 80}
	t.eq(goal_for(view, "yard_boss").ask, "serve", "in hand")

func test_pots_and_fires(t):
	var view := view_in()
	in_pot(view, 41, "sauce")
	t.eq([goal_for(view, "fire").ask, goal_for(view, "fire").args.pot], ["feed", "sauce"], "a cold pot")
	view.rack = [{"id": 60, "heat": "coals", "label": ""}]
	t.eq(goal_for(view, "fire").ask, "light", "one's ready on the rack")
	view.pots.sauce.merge({"fire": {"heat": "flame", "seconds_left": 60.0}, "says": Lines.CATCHING}, true)
	t.eq(goal_for(view, "cook").ask, "stir", "catching")
	view.pots.sauce.says = Lines.BOILED_DOWN
	t.eq(goal_for(view, "cook").ask, "pull_pot", "boiled down")
	view.pots.sauce.merge({"says": "", "fire": {"heat": "flame", "seconds_left": 5.0}}, true)
	t.eq(goal_for(view, "fire").ask, "feed", "nearly out")

func test_a_goal_says_where(t):
	var view := busy_yard()
	stock(view)
	t.eq(goal_for(view, "yard_boss").station, "vehicle:9", "the one on the road")
	add(view, 60, "tomato", "shelf")
	t.eq(goal_for(view, "cook").station, "shelves", "where the tomatoes are")
	view.crates[60].where = "ground"
	t.eq(goal_for(view, "cook").station, "crate:60", "on the ground")
	in_pot(view, 61, "meat")
	t.eq(goal_for(view, "fire").station, "meat_fire", "the cold pot's fire")
	give_plate(view, 80)
	t.eq(Goals.goal(view, "Sam", {"ticket": 22}).station, "vehicle:8", "whoever the plate's for")

func test_hands_come_first(t):
	var view := view_in()
	add(view, 41, "tomato", "held:Sam")
	t.eq(goal_for(view, "grower").ask, "chop", "whole tomatoes")
	view.crates[41].cut = "fine"
	t.eq(goal_for(view, "grower").ask, "load_pot", "chopped ones")
	in_pot(view, 42, "sauce")
	t.eq(goal_for(view, "grower").ask, "put", "the pot's busy")
	view.board = ["roll", "salad"]
	view.crates[41] = Food.make("tomato", "creek").merged({"id": 41, "where": "held:Sam", "good_until_day": 2}, true)
	t.eq(goal_for(view, "grower").ask, "put", "kept whole for the salad")

# What only this PC knows: the ticket I picked up, and what I'm in the middle of.
func test_a_ticket_says_who_the_plate_is_for(t):
	var view := busy_yard()
	stock(view)
	var goal := Goals.goal(view, "Sam", {"ticket": 22})
	t.eq([goal.ask, goal.text.contains("passenger")], ["plate", true], "make it: " + goal.text)
	t.ok(not goal.text.contains("parmy") and not goal.text.contains("roll"), "but not which dish")
	give_plate(view, 80)
	goal = Goals.goal(view, "Sam", {"ticket": 22})
	t.eq([goal.ask, goal.args, goal.text.contains("passenger")], ["serve", {"diner": 22}, true], "take it out: " + goal.text)
	t.ok(not Goals.goal(view, "Sam").text.contains("passenger"), "with no ticket it's anyone's")

func test_the_goal_while_working_is_the_work(t):
	var view := view_in()
	add(view, 41, "tomato", "held:Sam")
	var seen := []
	for word in TimedWork.SECONDS:
		var goal := Goals.goal(view, "Sam", {"busy": word})
		check_text(t, goal, word)
		t.ok(not seen.has(goal.text), "%s has its own words" % word)
		t.ok(not goal.text.contains("Take those"), "and doesn't say to start again: " + goal.text)
		seen.append(goal.text)

func test_the_pause_ends_with_saying_ready(t):
	var view := view_in("pause")
	for badge in ["cook", "yard_boss", "grower"]:
		t.ok(goal_for(view, badge).text.contains("ready"), "%s: %s" % [badge, goal_for(view, badge).text])
	view.players.Sam.ready = true
	t.ok(not goal_for(view, "cook").text.contains("say you're"), "I've said so: " + goal_for(view, "cook").text)

func test_nothing_left_in_the_prep_means_ready(t):
	var view := view_in()
	view.forecast.heard_by = "Alex"
	for wood in view.wood:
		view.wood[wood] = 0
	for bed in view.beds.values():
		bed.crates = 0
	t.eq(goal_for(view, "cook").ask, "ready", goal_for(view, "cook").text)
	view.players.Sam.ready = true
	t.ok(goal_for(view, "cook").ask != "ready", "only once")

func test_helping_names_the_job(t):
	var view := view_in()
	view.forecast.heard_by = "Alex"
	add(view, 42, "bread", "road")
	view.beds.hill.crates = 0
	view.beds.creek.crates = 0
	var goal := goal_for(view, "grower")
	t.eq([goal.who, goal.ask], ["Helping the Builder", "take"], goal.text)

func test_every_badge_in_every_phase_has_a_goal(t):
	for phase in ["pause", "prep", "practice", "dusk"]:
		for badge in Goals.JOBS.keys() + ["grower+fire+builder", "cook+yard_boss", ""]:
			for day in [1, 2, 3]:
				var view := view_in(phase, day)
				check_text(t, goal_for(view, badge), "%s in %s" % [badge, phase])
				view.over = true
				check_text(t, goal_for(view, badge), "%s when it's over" % badge)

# With nothing left anywhere, there's still something worth doing.
func test_never_stuck_for_something_to_do(t):
	for phase in ["prep", "dusk"]:
		var view := view_in(phase)
		view.forecast.heard_by = "Alex"
		for wood in view.wood:
			view.wood[wood] = 0
		for bed in view.beds.values():
			bed.crates = 0
		for badge in Goals.JOBS:
			check_text(t, goal_for(view, badge), "%s with nothing left" % badge)

# Bots play both evenings. Now and then, everyone's goal is tried on a copy of the world.
func test_every_goal_can_be_done_right_now(t):
	var seen := {}
	var looks := {"count": 0}
	var check := func(world: World):
		looks.count += 1
		if looks.count % LOOKS_BETWEEN_CHECKS != 0:
			return
		var view := world.view_for_players()
		for player in view.players:
			var goal := Goals.goal(view, player)
			check_text(t, goal, player)
			if goal.ask == "":
				continue
			seen[goal.ask] = true
			var start := ReadyNote.deed(view, player) if goal.ask == "ready" else StationUse.at(goal.station, view, player)
			var there := follow([start], view, player, 2 if goal.ask == "build" else 1).map(func(deed): return deed.get("ask", ""))
			if not there.has(goal.ask):
				t.ok(false, "%s in %s: '%s' can't be done at '%s', only %s" % [player, view.phase, goal.text, goal.station, there])
			var copy := World.new()
			copy.state = world.snapshot()
			var answer := copy.request(player, goal.ask, goal.args)
			if not answer.ok:
				t.ok(false, "%s (%s) in %s: '%s' %s: %s" % [player, view.players[player].badge, view.phase, goal.text, goal.args, answer.why])
	for evening in [1, 2]:
		for players in [2, 5, 6]:
			BotEvening.play(evening, players, Callable(), check)
	for action in ["pick", "take", "stir", "light", "lay_fire", "build", "patch", "answer_radio", "park", "take_order", "plate", "take_plate", "serve", "put"]:
		t.ok(seen.has(action), "someone was asked to %s" % action)

func test_an_order_someone_is_on_is_not_for_me(t):
	var view := busy_yard()
	view.wood.planks = 0
	stock(view)
	t.eq(goal_for(view, "cook").ask, "plate", "two orders")
	t.eq(Goals.goal(view, "Sam", {"taken": [21]}).ask, "plate", "one's still going")
	t.ok(Goals.goal(view, "Sam", {"taken": [21, 22]}).ask != "plate", "nobody's hungry that isn't being seen to")

func test_practice_has_goals_like_dusk(t):
	var view := busy_yard()
	view.phase = "practice"
	stock(view)
	t.eq(goal_for(view, "cook").ask, "plate", goal_for(view, "cook").text)
	give_plate(view, 80)
	t.eq(goal_for(view, "cook").ask, "serve", goal_for(view, "cook").text)
	view.over = true
	t.ok(goal_for(view, "cook").text.contains("practice"), "and it's not the evening that's done: " + goal_for(view, "cook").text)
	t.ok(StationUse.at("pass", view, "Sam").say.contains("practice"), "E says so too")
