extends "res://tests/pages_kit.gd"

# What the panels for the pass, serving, the board, the Sign, the radio and building offer.


func asks(deed: Dictionary) -> Array:
	return [deed.get("ask"), deed.get("args")]

func opened(deed: Dictionary, view: Dictionary) -> Dictionary:
	return deed.open.call(view, "Sam") if deed.has("open") else {}


func test_tickets_say_who_and_what_they_said(t):
	var view := busy_yard()
	var page := PassPage.page(view, "Sam", 0)
	t.eq(page.rows.filter(func(one): return one.key.begins_with("ticket:")).map(func(one): return one.name), ["Cream ute, driver", "Cream ute, passenger"], "in the order they came in")
	t.ok(row(page, "ticket:21").detail.contains(Lines.ORDERS.mild[0]), "their own words")
	t.ok(row(page, "ticket:22").detail.contains("bench"), "and where they're sitting")
	view.yard.diners[0].says = ""
	t.eq(row(page, "ticket:20"), {}, "nobody has asked the semi's driver")

func test_picking_up_a_ticket_puts_the_others_away(t):
	var view := busy_yard()
	stock(view)
	var pick_up := deed(PassPage.page(view, "Sam", 0), "ticket:21", "Pick up")
	t.eq(pick_up.ticket, 21, "mine now")
	var page := opened(pick_up, view)
	t.eq(offers(page), {"parmy": ["Make it", "Parts"], "roll": ["Make it", "Parts"], "bell": ["Ring it"], "ticket:21": ["Put back"]}, "tonight's dishes")
	var put_back := deed(page, "ticket:21", "Put back")
	t.eq([put_back.ticket, offers(opened(put_back, view)).has("ticket:22")], [0, true], "or change your mind")
	give_plate(view, 80)
	var with_a_plate := deed(PassPage.page(view, "Sam", 0), "ticket:21", "For them")
	t.eq([with_a_plate.ticket, with_a_plate.closes, with_a_plate.has("open")], [21, true, false], "with a plate in hand, off you go")
	view.yard.orders = [22]
	t.ok(offers(PassPage.page(view, "Sam", 21)).has("ticket:22"), "someone served mine, so here are the rest")

# One press from what's on the shelves. Choosing the parts is there for anyone who wants to.
func test_making_a_plate(t):
	var view := busy_yard()
	stock(view)
	var make_it := deed(PassPage.page(view, "Sam", 21), "parmy", "Make it")
	t.eq([make_it.ask, make_it.args], ["plate", {"dish": "parmy", "crates": [41, 40, 44]}], "cheese, chicken and sauce")
	t.ok(make_it.still.call(view, "Sam"), "worth starting")
	var page := opened(deed(PassPage.page(view, "Sam", 21), "parmy", "Parts"), view)
	t.eq(page.rows.map(func(one): return one.key), ["plate", "part:0", "part:1", "part:2", "splash"], "the plate, three parts and a splash")
	t.eq(deed(page, "plate", "Make it").args, make_it.args, "the same plate")
	view.crates[41].where = "held:Alex"
	t.ok(not make_it.still.call(view, "Sam"), "someone took the cheese")
	t.eq(offers(PassPage.page(view, "Sam", 21)).parmy, [], "and it can't be started")
	for short in [PassPage.page(view, "Sam", 21), PlatePage.make(view, "Sam", "parmy")]:
		t.ok(all_words(short).contains("No cheese"), "it says what's missing: " + all_words(short))

func test_choosing_between_crates(t):
	var view := busy_yard()
	stock(view)
	add(view, 46, "tomato", "shelf", {"bed": "creek", "cooked": true, "kg": 2.0})
	add(view, 47, "cheese", "shelf")
	var page := PlatePage.make(view, "Sam", "parmy")
	t.ok(row(page, "part:2").name.contains("hot"), "starts with one that's hot: " + row(page, "part:2").name)
	var swapped := opened(deed(page, "part:2", "Swap"), view)
	t.eq(deed(swapped, "plate", "Make it").args.crates, [41, 40, 46], "the other sauce")
	var back := opened(deed(swapped, "part:2", "Swap"), view)
	t.eq(deed(back, "plate", "Make it").args.crates, [41, 40, 44], "and round again")
	t.eq(offers(page)["part:0"], ["Taste"], "one cheese is as good as another")
	t.eq(deed(page, "part:0", "Taste"), {"note": FoodWords.taste(view.crates[41])}, "taste anything first")
	view.crates[46].where = "held:Alex"
	t.eq(deed(opened(deed(page, "part:2", "Swap"), view), "plate", "Make it").args.crates, [41, 40, 44], "a crate that's gone isn't used")

func test_a_roll_can_have_sauce_or_pickle(t):
	var view := busy_yard()
	stock(view)
	var page := PlatePage.make(view, "Sam", "roll")
	t.eq(deed(page, "plate", "Make it").args.crates, [45, 42, 44], "sauce")
	page = opened(deed(page, "part:2", "Swap"), view)
	t.eq(deed(page, "plate", "Make it").args.crates, [45, 42, 43], "pickle")
	t.ok(not deed(page, "splash", "Add a splash").is_empty(), "and more pickle on top")
	view.crates[43].portions = 1
	page = opened(deed(PlatePage.make(view, "Sam", "roll"), "part:2", "Swap"), view)
	t.ok(deed(page, "splash", "Add a splash").is_empty(), "unless that was the last of it")

func test_a_splash(t):
	var view := busy_yard()
	stock(view)
	var page := opened(deed(PlatePage.make(view, "Sam", "parmy"), "splash", "Add a splash"), view)
	t.eq(deed(page, "plate", "Make it").args, {"dish": "parmy", "crates": [41, 40, 44], "splash": 43}, "with pickle")
	page = opened(deed(page, "splash", "Leave it off"), view)
	t.ok(not deed(page, "plate", "Make it").args.has("splash"), "without")
	view.crates.erase(43)
	t.eq(offers(PlatePage.make(view, "Sam", "parmy")).splash, [], "no pickle left")

func test_salads_take_whole_raw_creek_tomatoes(t):
	var view := busy_yard()
	view.board = ["roll", "salad"]
	stock(view)
	t.eq(PlatePage.first_crates(view, "salad"), [], "sauce won't do")
	add(view, 46, "tomato", "shelf", {"bed": "creek", "kg": 8.0, "cut": "fine"})
	t.eq(PlatePage.first_crates(view, "salad"), [], "nor will chopped ones")
	view.crates[46].cut = ""
	t.eq(PlatePage.first_crates(view, "salad"), [42, 43, 46], "whole ones do")

func test_plates_on_the_pass(t):
	var view := busy_yard()
	give_plate(view, 80, "pass")
	give_plate(view, 81, "held:Alex")
	var page := PassPage.page(view, "Sam", 0)
	t.eq(offers(page)["plate:80"], ["Take it", "Taste"], "with empty hands")
	t.ok(not offers(page).has("plate:81"), "Alex has that one")
	t.eq(asks(deed(page, "plate:80", "Take it")), ["take_plate", {"plate": 80}], "take")
	var taste := deed(page, "plate:80", "Taste")
	t.eq([asks(taste), taste.tells], [["taste", {"plate": 80}], true], "the host says how it tastes")
	give_plate(view, 82)
	page = PassPage.page(view, "Sam", 0)
	t.eq([offers(page)["plate:80"], offers(page)["plate:82"]], [["Taste"], ["Leave it", "Taste"]], "full hands can't take another")
	t.eq(asks(deed(page, "plate:82", "Leave it")), ["leave_plate", {}], "leave it")
	t.eq(asks(deed(page, "scrap", "Scrap it")), ["scrap_plate", {"plate": 82}], "scrap it")
	t.ok(not offers(page).has("parmy"), "or make another")

func test_the_bell(t):
	var view := busy_yard()
	t.eq(asks(deed(PassPage.page(view, "Sam", 0), "bell", "Ring it")), ["bell", {}], "hold")
	view.yard.bell.merge({"hold_left": 30.0, "held": [20]}, true)
	t.eq(asks(deed(PassPage.page(view, "Sam", 0), "bell", "Ring it")), ["bell", {}], "send them")
	view.yard.bell.merge({"hold_left": 0.0, "wait_left": 30.0, "held": []}, true)
	t.eq(offers(PassPage.page(view, "Sam", 0)).bell, [], "having a rest")

func test_serving_goes_by_seat_and_words(t):
	var view := busy_yard()
	give_plate(view, 80)
	var page := ServePage.page(view, "Sam", 8)
	t.eq(page.rows.map(func(one): return one.name), ["The driver", "The passenger"], "by seat")
	t.ok(row(page, "diner:21").detail.contains(Lines.ORDERS.mild[0]), "in their own words")
	var serve := deed(page, "diner:22", "Serve")
	t.eq([asks(serve), serve.closes], [["serve", {"diner": 22}], true], "the passenger")
	view.yard.diners[1].served = true
	t.eq(ServePage.page(view, "Sam", 8).rows.size(), 1, "the driver has eaten")
	view.players.Sam.holding = null
	t.eq(ServePage.page(view, "Sam", 8), {}, "nothing to serve")

func test_the_board(t):
	for phase in ["pause", "prep"]:
		var view := view_in(phase)
		var page := BoardPage.page(view, "Sam")
		t.eq(offers(page), {"parmy": ["Take off"], "roll": ["Take off"], "salad": []}, "in the " + phase)
		t.eq(asks(deed(page, "roll", "Take off")), ["set_board", {"dishes": ["parmy", "salad"]}], "the parmy stays")
	t.eq(BoardPage.page(view_in("dusk"), "Sam"), {}, "too late")

func test_the_sign(t):
	var view := view_in("pause")
	view.yard.sign.line = "HEARTY FEEDS"
	var page := SignPage.page(view, "Sam")
	t.eq(page.rows.size(), 5, "four lines, or nothing")
	t.eq(asks(deed(page, "GOOD FOR KIDS", "Put up")), ["set_sign", {"line": "GOOD FOR KIDS"}], "a line")
	t.eq(asks(deed(page, "blank", "Wipe it")), ["set_sign", {"line": ""}], "nothing")
	t.eq(offers(page)["HEARTY FEEDS"], [], "already up")
	t.eq(SignPage.page(view_in("prep"), "Sam"), {}, "only in the pause")

func test_the_radio_says_its_news(t):
	var view := view_in()
	var news: String = Evenings.DAYS[[1, 1]].radio
	t.ok(all_words(RadioPage.page(view, "Sam", news)).contains(news.get_slice("\n", 1)), "all of it")
	t.eq(RadioPage.page(view, "Sam", news).lines.back(), "Only you heard that.", "what to do about it is up to me")
	var answer := StationUse.at("radio", view, "Sam")
	t.eq([answer.ask, answer.hear], ["answer_radio", RadioPage.page], "E answers it, and then it talks")
	view.forecast.heard_by = "Sam"
	t.eq(StationUse.at("radio", view, "Sam").get("ask"), "answer_radio", "I can hear it again")
	t.eq(StationWords.prompt("radio", view, "Sam"), "E: hear the news again", "and it says so")
	view.forecast.heard_by = "Alex"
	t.eq(StationUse.at("radio", view, "Sam").say, "Alex's heard tonight's news.", "Alex got there first")
	t.ok(StationUse.at("radio", view_in("dusk"), "Sam").has("say"), "only static at dusk")

func test_building(t):
	var view := view_in()
	var page := BuildPage.page(view, "Sam")
	t.eq(offers(page), {"bench": ["Build"], "parking": ["Build"], "planks": ["Buy"]}, "with eight planks")
	t.ok(deed(page, "bench", "Build").has("place") and deed(page, "parking", "Build").has("place"), "then choose where")
	view.wood.planks = 4
	t.eq(offers(BuildPage.page(view, "Sam")).parking, [], "not enough for parking")
	view.wood.planks = 20
	view.today.parking_built = true
	t.eq(offers(BuildPage.page(view, "Sam")).parking, [], "once a day")
	view.today.merge({"parking_built": false, "planks_bought": true}, true)
	view.yard.squares = Layout.max_squares()
	t.eq(offers(BuildPage.page(view, "Sam")), {"bench": ["Build"], "parking": []}, "no road left, and no more planks to buy")

func test_the_guess_about_tonight(t):
	var view := view_in("pause")
	view.forecast.merge({"weather": "storm", "guess": {"smoky": 4, "hearty": 1, "mild": 0, "light": 3}}, true)
	var words: String = ForecastWords.lines(view)[0]
	t.ok(words.to_lower().contains("storm"), "the weather: " + words)
	t.ok(words.contains("4") and words.contains("3") and not words.contains("0"), "how many of each: " + words)
	view.over = true
	view.forecast = {"heard_by": ""}
	t.eq(ForecastWords.lines(view), [], "nothing once it's over")

# Never fewer on the strip than there are without saying so.
func test_the_pass_says_how_many_it_left_off(t):
	var view := full_view("dusk")
	for i in range(3, 8):
		give_plate(view, 80 + i, "pass")
	var page := PassPage.page(view, "Sam", 0)
	for kind in [["tickets", "ticket:", view.yard.orders.size()], ["plates", "plate:", 8]]:
		var shown: int = page.rows.filter(func(one): return one.key.begins_with(kind[1])).size()
		t.ok(page.more[kind[0]] > 0, "too many %s to fit" % kind[0])
		t.eq(shown + page.more[kind[0]], kind[2], "all the %s are counted" % kind[0])
	page = PassPage.page(busy_yard(), "Sam", 0)
	t.eq(page.more, {"plates": 0, "tickets": 0}, "they all fit")
	t.eq(page.rows.map(func(one): return one.group), ["dishes", "dishes", "bell", "tickets", "tickets"], "kinds sit together")
	give_plate(view, 70, "pass")
	t.eq(PassPage.page(busy_yard(), "Sam", 0).rows.slice(0, 3).map(func(one): return one.key), PassPage.page(view, "Sam", 0).rows.slice(0, 3).map(func(one): return one.key), "a plate left on the pass doesn't move 1, 2 and 3")
	t.eq([page.start, PassPage.page(busy_yard(), "Sam", 21).start], ["tickets", "dishes"], "start with a ticket, and then with what to make")
