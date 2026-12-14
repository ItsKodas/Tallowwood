extends "res://tests/pages_kit.gd"

# What each panel offers. A page is what a panel shows: {title, lines, rows}, or {} to close it.


func test_shelves(t):
	var view := view_in()
	add(view, 42, "pickle", "shelf")
	add(view, 41, "tomato", "shelf", {"cut": "fine"})
	add(view, 43, "beef", "road")
	var page := CratesPage.shelves(view, "Sam")
	t.eq(offers(page), {"crate:41": ["Pick up", "Taste"], "crate:42": ["Pick up", "Taste"]}, "only what's on the shelves, in the order it's drawn")
	t.eq(deed(page, "crate:41", "Pick up"), {"ask": "take", "args": {"crate": 41}, "closes": true}, "pick up")
	t.eq(deed(page, "crate:41", "Taste"), {"note": FoodWords.taste(view.crates[41])}, "taste")
	add(view, 44, "bread", "held:Sam")
	t.eq(offers(CratesPage.shelves(view, "Sam"))["crate:41"], ["Taste"], "full hands can only taste")
	for id in [41, 42]:
		view.crates[id].where = "held:Alex"
	t.eq(CratesPage.shelves(view, "Sam"), {}, "nothing left, so it closes")

func test_the_crock(t):
	var view := view_in()
	add(view, 41, "tomato", "shelf")
	t.ok(not offers(CratesPage.shelves(view, "Sam")).has("crock"), "not before day 3")
	view.day = Tuning.PICKLE_CROCK_DAY
	t.eq(deed(CratesPage.shelves(view, "Sam"), "crock", "Open it"), {"ask": "open_crock", "args": {}}, "day 3")
	view.crock.crates = 0
	t.ok(not offers(CratesPage.shelves(view, "Sam")).has("crock"), "empty")

func test_deliveries(t):
	var view := view_in()
	add(view, 41, "bread", "road")
	add(view, 42, "beef", "road")
	var page := CratesPage.deliveries(view, "Sam")
	t.eq(offers(page), {"crate:41": ["Pick up", "Taste"], "crate:42": ["Pick up", "Taste"], "planks": ["Buy"]}, "crates and planks")
	t.eq(deed(page, "planks", "Buy"), {"ask": "buy", "args": {"item": "planks"}}, "buy")
	view.money = Tuning.EXTRA_PLANKS_COST - 1
	t.eq(offers(CratesPage.deliveries(view, "Sam")).planks, [], "can't afford them")
	view.today.planks_bought = true
	t.ok(not offers(CratesPage.deliveries(view, "Sam")).has("planks"), "bought already")
	view.crates = {}
	t.eq(CratesPage.deliveries(view, "Sam"), {}, "nothing left")

func test_chopping(t):
	var view := view_in()
	add(view, 41, "tomato", "held:Sam")
	var page := ChopPage.page(view, "Sam")
	t.eq(page.rows.size(), 2, "two ways")
	for i in 2:
		var todo: Dictionary = page.rows[i].buttons[0].do
		t.eq([todo.ask, todo.args, todo.closes], ["chop", {"style": Food.CUTS[i]}, true], Food.CUTS[i])
		t.ok(todo.still.call(view, "Sam"), "worth starting")
	view.phase = "pause"
	t.ok(not ChopPage.can_chop(view, "Sam"), "not in the pause")
	view.phase = "prep"
	view.crates[41].where = "ground"
	view.players.Sam.holding = null
	t.eq(ChopPage.page(view, "Sam"), {}, "dropped them")

func test_a_pot(t):
	var view := view_in()
	t.eq(PotPage.page(view, "Sam", "sauce"), {}, "empty")
	in_pot(view, 41, "sauce")
	t.eq(offers(PotPage.page(view, "Sam", "sauce")), {"lid": ["Lid on"], "pull": ["Take it out"], "taste": ["Taste it"]}, "no fire, so nothing to stir")
	view.pots.sauce.fire = {"heat": "flame", "seconds_left": 60.0}
	var page := PotPage.page(view, "Sam", "sauce")
	t.eq(deed(page, "stir", "Stir it"), {"ask": "stir", "args": {"pot": "sauce"}}, "stir")
	t.eq(deed(page, "lid", "Lid on"), {"ask": "lid", "args": {"pot": "sauce", "on": true}}, "lid on")
	t.eq(deed(page, "pull", "Take it out"), {"ask": "pull_pot", "args": {"pot": "sauce"}, "closes": true}, "take it out")
	t.eq(deed(page, "taste", "Taste it"), {"note": FoodWords.taste(view.crates[41])}, "taste")
	view.pots.sauce.lid = true
	page = PotPage.page(view, "Sam", "sauce")
	t.eq(deed(page, "lid", "Lid off"), {"ask": "lid", "args": {"pot": "sauce", "on": false}}, "lid off")
	t.ok(not offers(page).has("stir"), "can't stir through a lid")
	add(view, 44, "bread", "held:Sam")
	t.ok(not offers(PotPage.page(view, "Sam", "sauce")).has("pull"), "full hands")

func test_a_fire(t):
	var view := view_in()
	view.wood.green_gum = 0
	view.rack = [{"id": 60, "heat": "coals", "label": "BEEF"}, {"id": 61, "heat": "flame", "label": ""}]
	var page := FirePage.fire(view, "Sam", "meat")
	t.eq(offers(page), {"dry_gum": ["Put one on"], "dry_pine": ["Put one on"], "green_gum": [], "fire:60": ["Light it"], "fire:61": ["Light it"]}, "logs, then the rack")
	t.eq(deed(page, "dry_pine", "Put one on"), {"ask": "feed", "args": {"pot": "meat", "log": "dry_pine"}}, "one log")
	t.eq(deed(page, "fire:60", "Light it"), {"ask": "light", "args": {"pot": "meat", "fire": 60}, "closes": true}, "a laid fire")
	t.ok(row(page, "fire:61").name != "", "what it burns like")

func test_the_rack(t):
	var view := view_in()
	t.eq(FirePage.rack(view, "Sam"), {}, "empty")
	view.rack = [{"id": 60, "heat": "smoke", "label": "BEEF"}]
	var page := FirePage.rack(view, "Sam")
	t.eq(offers(page), {"fire:60": ["Sauce pot", "Meat pot"]}, "under either pot")
	t.eq(deed(page, "fire:60", "Meat pot"), {"ask": "light", "args": {"pot": "meat", "fire": 60}, "closes": true}, "light it")

func test_laying_a_fire(t):
	var view := view_in()
	var page := WoodPage.page(view, "Sam")
	t.ok(not page.has("box"), "nothing to type")
	var heats := []
	for one in page.rows:
		var todo: Dictionary = one.buttons[0].do
		t.eq([todo.ask, todo.args.label], ["lay_fire", ""], "in one press")
		heats.append(Kitchen._laid_heat(todo.args.logs))
	t.eq(heats, Tuning.LAID_FIRE_WOOD.keys(), "every fire that can be laid")
	view.wood.green_gum = 1
	t.eq(WoodPage.page(view, "Sam").rows[2].buttons, [], "not enough green gum")

# Everything a page offers is allowed by the rules, and everything allowed is offered.
func test_the_host_agrees_with_every_button(t):
	var world := World.start(1, {"Sam": "cook", "Alex": "grower"})
	for player in ["Sam", "Alex"]:
		world.request(player, "ready", {"phase": "pause"})
	for step in [["pick", {"bed": "hill"}], ["load_pot", {"pot": "sauce"}], ["feed", {"pot": "sauce", "log": "dry_pine"}], ["lay_fire", {"logs": ["dry_gum", "dry_gum", "dry_gum", "dry_gum"], "label": "BEEF"}]]:
		t.ok(world.request("Sam", step[0], step[1]).ok, step[0])
	var tried := {}
	for holding in [false, true]:
		if holding:
			world.request("Sam", "pick", {"bed": "hill"})
		var view := world.view_for_players()
		for page in every_page(view):
			for one in page.get("rows", []):
				for button in one.buttons:
					if not button.do.has("ask"):
						continue
					var copy := World.new()
					copy.state = world.snapshot()
					var answer := copy.request("Sam", button.do.ask, button.do.args)
					t.ok(answer.ok, "%s, %s: %s" % [page.title, button.text, answer.why])
					tried[button.do.ask] = true
	for action in ["take", "buy", "chop", "stir", "lid", "pull_pot", "feed", "light", "lay_fire"]:
		t.ok(tried.has(action), action + " is on a panel")

# They're drawn as a short strip of icons, with the words only on the one you're looking at.
func test_every_button_has_an_icon_and_few_words(t):
	for view in [view_in("pause"), view_in(), busy_yard(), full_view(), full_view("dusk", 3)]:
		for page in every_page(view):
			var keys: Array = page.get("rows", []).map(func(one): return one.key)
			t.eq(keys.size(), keys.reduce(func(seen, key): return seen if seen.has(key) else seen + [key], []).size(), "each key once")
			for one in page.get("rows", []):
				t.ok(one.buttons.size() <= 2, "%s: a main one and a lesser one" % one.key)
				for button in one.buttons:
					t.ok(button.get("icon", "") != "", "%s has an icon" % button.text)
					t.ok(button.text.split(" ").size() <= 3, "'%s' is short" % button.text)

func test_the_pass_never_has_too_many(t):
	for ticket in [0, 21]:
		for holding in [false, true]:
			var view := full_view("dusk", 3)
			if holding:
				give_plate(view, 90)
			var page := PassPage.page(view, "Sam", ticket)
			t.ok(page.rows.size() <= PassPage.MOST_ROWS, "%d rows" % page.rows.size())
			t.ok(page.rows.any(func(one): return one.key.begins_with("ticket:")), "there's always a ticket")

func test_no_page_gives_a_taste_a_number_or_says_who(t):
	for view in [full_view(), full_view("dusk", 3)]:
		for page in every_page(view):
			# What diners say for themselves is in quotes.
			var words := RegEx.create_from_string("“[^”]*”").sub(all_words(page), "", true)
			for tell in ["sweet", "sharp", "savoury", "bitter", "Alex", "smoky diner", "hearty", "mild", "best"]:
				t.ok(not words.contains(tell), "%s doesn't say '%s'" % [page.title, tell])
			for one in page.rows:
				for button in one.buttons:
					var note: String = button.do.get("note", "")
					t.ok(not range(10).any(func(digit): return note.contains(str(digit))), note)

# Food isn't hot until its pot has been lit for a bit, but nobody would call it cold on a tall flame.
func test_a_pot_says_how_hot_it_is(t):
	var view := view_in()
	in_pot(view, 41, "sauce", {"cut": "fine", "cooked": true})
	view.pots.sauce.fire.merge({"heat": "flame", "seconds_left": 60.0}, true)
	var words := all_words(PotPage.page(view, "Sam", "sauce"))
	t.ok(words.contains("Hill tomato sauce, smooth, warming up."), "just lit: " + words)
	view.crates[41].hot_until = view.now + 30.0
	t.ok(all_words(PotPage.page(view, "Sam", "sauce")).contains("smooth, hot."), "lit for a while")
	view.crates[41].hot_until = 0.0
	view.pots.sauce.fire.heat = ""
	t.ok(all_words(PotPage.page(view, "Sam", "sauce")).contains("smooth, cold."), "no fire, long ago")
