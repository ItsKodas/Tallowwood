extends "res://tests/hands_kit.gd"

# The strip of icons at a station, worked with real keys and the mouse.


func open_shelves() -> void:
	await play()
	for kind in ["bread", "cheese", "chicken"]:
		Kitchen.add_crate(Session.world, Food.make(kind), "shelf")
	Session._has_news = true
	await go_to("shelves")
	await frames(4)
	await press_e()

func open_pot() -> void:
	await play()
	Session.world.request("Sam", "pick", {"bed": "hill"})
	Session.world.request("Sam", "load_pot", {"pot": "sauce"})
	Session.world.request("Sam", "feed", {"pot": "sauce", "log": "dry_gum"})
	Session._has_news = true
	await go_to("sauce_pot")
	await frames(4)
	await press_e()

func names() -> Array:
	return strip().items().map(func(one): return one.name)

func wheel(way: int) -> void:
	await click(Vector2(900, 600), way)

func chosen() -> String:
	return strip().highlighted().name


func test_the_pot_is_four_icons_and_a_key_does_one(t):
	await open_pot()
	t.eq([title(), names(), chosen()], ["Sauce pot", ["Stir it", "Lid on", "Take it out", "Taste it"], "Stir it"], "open, on the first")
	await press(KEY_2)
	t.ok(state().pots.sauce.lid, "2 is the lid")
	t.eq([title(), chosen()], ["Sauce pot", "Lid off"], "still open, and still on the lid")
	await press(KEY_9)
	t.eq(title(), "Sauce pot", "there's no 9")
	await press(KEY_2)
	t.ok(holding() != null, "with no stirring to do, 2 is taking it out")
	t.eq(title(), "", "so that's closed")
	await finish()

func test_e_does_the_highlighted_one(t):
	await open_pot()
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	t.eq(chosen(), "Lid on", "the wheel moves it")
	await wait_for_e()
	await press_e()
	t.ok(state().pots.sauce.lid, "E does that one")
	await wheel(MOUSE_BUTTON_WHEEL_UP)
	t.eq(chosen(), "Taste it", "round the end")
	await point(icon_at(1))
	t.eq(chosen(), "Take it out", "so does the mouse")
	await point(icon_at(1) + Vector2(0.0, 200.0))
	t.eq(chosen(), "Take it out", "and it stays there when the mouse leaves")
	await wait_for_e()
	await press_e()
	t.ok(holding() != null, "E again")
	await finish()

func test_a_double_press_only_opens_it(t):
	await play()
	state().crates.clear()
	Session._has_news = true
	await go_to("drop")
	await frames(4)
	var money: int = state().money
	for i in 2:
		key(KEY_E, true)
		key(KEY_E, false)
	await settle()
	t.eq([title(), state().money], ["Deliveries", money], "nobody spends everyone's money by accident")
	await wait_for_e()
	await press_e()
	t.eq(state().money, money - Tuning.EXTRA_PLANKS_COST, "but a second press that's meant does")
	t.eq(title(), "", "nothing left to choose")
	await finish()

func test_walking_is_never_locked_and_closes_it(t):
	await open_pot()
	t.ok(main.keys.are_free(), "nothing takes the keyboard")
	var spot := main.crew.spot
	key(KEY_D, true)
	await frames(3)
	t.ok(main.crew.spot != spot, "walking")
	for i in 120:
		if strip() == null:
			break
		await tree.process_frame
	key(KEY_D, false)
	t.eq(title(), "", "walked off, so it closed")
	await finish()

func test_esc_and_a_shove_close_it(t):
	await open_pot()
	await press(KEY_ESCAPE)
	t.eq(title(), "", "Esc")
	await press_e()
	t.eq(title(), "Sauce pot", "open again")
	main.crew.spot = Vector2(12.5, 7.0)
	await frames(3)
	t.eq(title(), "", "a vehicle pushed me away")
	await finish()

func test_the_second_action(t):
	await open_shelves()
	t.eq(names(), ["Pickles", "Crumbed chicken", "Cheese", "Bread"], "what's there")
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await press(KEY_R)
	var chicken := FoodWords.taste(Food.make("chicken"))
	t.eq([main.hands.told.showing(), holding(), title()], [[chicken], null, "Shelves"], "R tastes it")
	await point(icon_at(2))
	await click(icon_at(2), MOUSE_BUTTON_RIGHT)
	t.eq(main.hands.told.showing(), [FoodWords.taste(Food.make("cheese"))], "so does a right click, and only the last taste shows")
	main.hands.step(Hands.TOLD_SECONDS + 0.1)
	t.eq(main.hands.told.showing(), [], "for a few seconds")
	t.ok(await choose("Bread"), "a click")
	t.eq(state().crates[holding().id].kind, "bread", "picks it up")
	t.eq(title(), "", "closed")
	await finish()

func test_words_come_after_a_moment(t):
	await open_pot()
	t.eq(strip().explains(), Rect2(), "quiet")
	strip()._resting = Strip.REST_SECONDS
	await frames(2)
	t.ok(strip().explains().has_area(), "then it's explained")
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await frames(2)
	t.eq(strip().explains(), Rect2(), "quiet again on the next")
	await finish()

func test_something_with_no_use_says_why_and_does_nothing(t):
	await play()
	state().wood.dry_pine = 0
	Session._has_news = true
	main.crew.spot = Vector2(8.0, 6.4)
	main.crew.facing = -PI / 2.0
	main.crew._looking_around = 0.0
	await frames(4)
	await press_e()
	t.eq(title(), "Sauce fire", "open")
	await press(KEY_2)
	await frames(2)
	t.eq([title(), chosen(), state().pots.sauce.fire.heat], ["Sauce fire", "Dry pine, none left", ""], "nothing burns")
	t.ok(strip().explains().has_area(), "and it's explained at once")
	await press(KEY_1)
	t.eq(state().pots.sauce.fire.heat, "coals", "dry gum does")
	await finish()

func test_laying_a_fire_is_one_press(t):
	await play()
	await go_to("wood")
	await press_e()
	t.eq(names(), ["Coals", "Tall flame", "Smoke"], "three fires")
	t.eq(main.panels.find_children("*", "LineEdit", true, false), [], "nothing to type in")
	await press(KEY_3)
	t.eq(state().rack.map(func(bundle): return [bundle.heat, bundle.label]), [["smoke", ""]], "laid")
	await press(KEY_ESCAPE)
	await go_to("rack")
	await press_e()
	t.eq([names(), strip().highlighted().icon], [["Smoke"], "smoke"], "the rack shows what it burns like")
	await press(KEY_R)
	t.eq([state().pots.meat.fire.heat, title()], ["smoke", ""], "R puts it under the meat")
	await finish()

func test_someone_else_takes_a_crate_off_the_strip(t):
	await open_shelves()
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	t.eq(chosen(), "Cheese", "on the cheese")
	var of := func(kind): return state().crates.values().filter(func(crate): return crate.kind == kind and crate.where == "shelf")[0]
	of.call("chicken").where = "ground"
	Session._has_news = true
	await frames(4)
	t.eq([names(), chosen()], [["Pickles", "Cheese", "Bread"], "Cheese"], "still on the cheese")
	await wait_for_e()
	of.call("cheese").where = "ground"
	Session._has_news = true
	await frames(4)
	key(KEY_E, true)
	key(KEY_E, false)
	await settle()
	t.eq(holding(), null, "the cheese went, so E waits a moment and doesn't grab the bread")
	for crate in state().crates.values():
		crate.where = "ground"
	Session._has_news = true
	await frames(4)
	t.eq(title(), "", "nothing left, so it closes")
	await finish()

func test_a_page_that_is_only_words(t):
	await play()
	await go_to("radio")
	main.hands.open(func(_view, _me): return {"title": "The radio", "lines": ["Storm tonight."], "rows": []})
	await frames(2)
	t.ok(strip().covers().has_area(), "it shows")
	await press_e()
	t.eq(title(), "", "E closes it")
	await finish()

# It can still be picked up, but not by accident.
func test_a_ticket_someone_is_on_says_who(t):
	await tree.process_frame
	Session.me = "Sam"
	var view := busy_yard()
	var mine := Strip.new(PassPage.page.bind(0))
	tree.root.add_child(mine)
	mine.tickets = {21: [{"name": "Jo", "color": Color.BLUE}]}
	mine.show_view(view, "Sam")
	t.eq(mine.highlighted().key, "ticket:22", "it starts on the one nobody's doing")
	t.eq(mine._explain().contains("is on it"), false, mine._explain())
	mine.go_to("ticket:21")
	t.ok(mine._explain().contains("Jo is on it."), mine._explain())
	mine.tickets = {21: [{"name": "Sam", "color": Color.RED}]}
	t.ok(not mine._explain().contains("is on it"), "I know about me")
	mine.free()
	mine = Strip.new(PassPage.page.bind(0))
	tree.root.add_child(mine)
	mine.tickets = {21: [{"name": "Jo", "color": Color.BLUE}], 22: [{"name": "Kit", "color": Color.RED}]}
	mine.show_view(view, "Sam")
	t.eq(mine.highlighted().key, "ticket:21", "with one each, it starts on a ticket all the same")
	mine.free()
	Session.me = ""

# Nobody rings the bell by pressing E to find out what's going on.
func test_the_pass_with_nothing_to_plate_never_starts_on_the_bell(t):
	await tree.process_frame
	Session.me = "Sam"
	var nothing := view_in("dusk")
	var carrying := view_in("dusk")
	add(carrying, 41, "beef", "held:Sam")
	for one in [["no orders", nothing, 0], ["a ticket and no food", busy_yard(), 21], ["a crate in my hands", carrying, 0]]:
		var mine := Strip.new(PassPage.page.bind(one[2]))
		var asked := []
		tree.root.add_child(mine)
		mine.chose.connect(func(deed): asked.append(deed))
		mine.show_view(one[1], "Sam")
		t.eq(mine.highlighted().group, "dishes", one[0])
		mine._settling = 0.0
		mine._choose(mine._chosen)
		t.eq(asked, [], "E does nothing with " + one[0])
		t.ok(mine._explain().contains("Your hands are full." if one[1] == carrying else "on the shelves"), "but says why: " + mine._explain())
		mine.free()
	Session.me = ""

# Someone takes the plate I was about to take.
func test_the_highlight_never_slides_onto_the_bell(t):
	await tree.process_frame
	Session.me = "Sam"
	var view := view_in("dusk")
	give_plate(view, 80, "pass")
	var mine := Strip.new(PassPage.page.bind(0))
	tree.root.add_child(mine)
	mine.show_view(view, "Sam")
	t.eq(mine.highlighted().key, "plate:80", "on the plate")
	view = view.duplicate(true)
	view.plates.clear()
	mine.show_view(view, "Sam")
	t.eq(mine.highlighted().group, "dishes", "and then on what to make")
	mine.free()
	Session.me = ""

# A little truck on its own doesn't look like an order.
func test_an_order_sits_on_a_ticket(t):
	t.ok(Strip.is_order({"key": "ticket:21"}), "a ticket")
	t.ok(not Strip.is_order({"key": "plate:21"}), "a plate")
	t.ok(not Strip.is_order({"key": "diner:21"}), "someone at their truck")
	t.ok(IconPictures.SMALL.has("ticket"), "a small ticket to sit on")
