extends "res://tests/kitchen_land.gd"

# Tills: counters, bells and honesty boxes, and what each one sells.


func test_an_honesty_box_costs_four_wood_in_the_selling_tab(t):
	var box: Dictionary = Things.BUILDS.honesty_box
	t.eq([box.cost, box.in, box.size], [{"wood": 4}, "Selling", Vector2i(1, 1)], "")

func test_a_new_honesty_box_is_empty(t):
	start()
	clear_land()
	var id := build(SAM, "honesty_box", Vector2i(24, 6))
	t.eq([land.state.builds[id].coins, land.state.builds[id].notes], [0, []], "")
	t.ok(Tills.is_till(land.state, land.state.builds[id]), "a till")
	t.ok(not Dishes.is_serving_spot(land.state, land.state.builds[id]), "never a serving spot")

func test_fresh_lists(t):
	t.eq(Tills.fresh("honesty_box"), {"items": [], "every_dish": false, "everything": true, "is_open": true}, "")
	t.eq(Tills.fresh("counter"), {"items": [], "every_dish": true, "everything": true, "is_open": true}, "")
	start()
	clear_land()
	var bare := put("counter", Vector2i(24, 6))
	t.eq(Tills.list_of(land.state, bare), Tills.fresh("counter"), "a counter with no till key starts fresh")

func test_picking_one_thing_turns_its_chip_off(t):
	var list := Tills.set_on(Tills.fresh("counter"), "tomatoes", true)
	t.eq([list.items, list.everything, list.every_dish], [["tomatoes"], false, true], "a good turns off Everything here")
	list = Tills.set_on(list, "garden_salad", true)
	t.eq([list.items, list.every_dish], [["tomatoes", "garden_salad"], false], "a dish turns off Every dish")
	list = Tills.set_on(list, Tills.EVERYTHING, true)
	t.eq([list.items, list.everything], [["garden_salad"], true], "Everything here back on clears the single goods")
	list = Tills.set_on(list, Tills.EVERY_DISH, true)
	t.eq([list.items, list.every_dish], [[], true], "Every dish back on clears the single dishes")

func test_two_clicks_of_the_same_chip_agree(t):
	var once := Tills.set_on(Tills.fresh("honesty_box"), "wood", true)
	t.eq(Tills.set_on(once, "wood", true), once, "setting, not toggling")
	var off := Tills.set_on(once, "wood", false)
	t.eq(Tills.set_on(off, "wood", false), off, "")

func test_till_requests_work_from_anywhere(t):
	start([SAM, JO])
	clear_land()
	var bare := put("counter", Vector2i(24, 6))
	land._spots[JO] = Vector2(70.0, 50.0)
	t.eq(land.request(JO, "till_sells", {"id": bare, "what": "tomatoes", "is_on": true}), "", "")
	t.eq([Tills.list_of(land.state, bare).items, Tills.list_of(land.state, bare).everything], [["tomatoes"], false], "")
	t.eq(land.request(JO, "till_open", {"id": bare, "is_open": false}), "", "")
	t.eq(Tills.list_of(land.state, bare).is_open, false, "")

func test_a_box_never_lists_a_dish_and_a_crate_is_no_till(t):
	kitchen()
	var box := put("honesty_box", Vector2i(26, 9))
	t.eq(land.request(SAM, "till_sells", {"id": box, "what": "garden_salad", "is_on": true}), Tills.NOT_SOLD_THERE, "")
	t.eq(land.request(SAM, "till_sells", {"id": box, "what": Tills.EVERY_DISH, "is_on": true}), Tills.NOT_SOLD_THERE, "")
	t.eq(land.request(SAM, "till_open", {"id": box, "is_open": false}), Homestead.NONSENSE, "a box has no Open switch")
	var crate := put("crate", Vector2i(28, 9))
	t.eq(land.request(SAM, "till_sells", {"id": crate, "what": "wood", "is_on": true}), Homestead.GONE, "")

# Only a good or a dish can be listed: rotten food has no price, and cut chips are an ingredient.
func test_waste_and_cut_chips_are_never_listed(t):
	kitchen()
	for thing in [Ages.ROTTEN, Ages.BURNT, "cut_chips"]:
		t.ok(Things.ITEMS.has(thing), "%s is an item" % thing)
		t.ok(not Tills.can_list("counter", thing), "%s can't be listed" % thing)
		t.eq(land.request(SAM, "till_sells", {"id": counter, "what": thing, "is_on": true}), Tills.NOT_SOLD_THERE, thing)
	t.ok(not Tills.list_of(land.state, counter).items.has(Ages.ROTTEN), "")
	t.ok(Tills.can_list("counter", "tomatoes") and Tills.can_list("counter", "hot_chips"), "a good and a dish still can")
	t.ok(Tills.can_list("counter", "planks") and Tills.can_list(Tills.BOX, "planks"), "and planks")
	t.ok(Tills.can_list(Tills.BOX, "bricks"), "and bricks")

func test_emptying_an_honesty_box(t):
	kitchen()
	var box := put("honesty_box", Vector2i(22, 7))
	land.set_build(box, {"coins": 12, "notes": []})
	t.eq(land.request(SAM, "empty_box", {"id": box}), "", "")
	t.eq([land.state.money, land.state.builds[box].coins], [12, 0], "")

func test_an_honesty_box_grows_a_zone_round_a_crate(t):
	start()
	clear_land()
	var box := put("honesty_box", Vector2i(24, 6))
	var crate := put("crate", Vector2i(27, 6))
	t.ok(Zones.zone_of(land.state, box) != 0, "a zone grew from the box")
	t.eq(Zones.zone_of(land.state, crate), Zones.zone_of(land.state, box), "and took in the crate")

func test_a_box_only_zone_has_no_kitchen(t):
	start()
	clear_land()
	var box := put("honesty_box", Vector2i(24, 6))
	var fridge := put("fridge", Vector2i(26, 6))
	t.eq(Zones.serves(land.state, Zones.zone_of(land.state, box)), false, "")
	t.eq(Zones.kitchen_zone(land.state, land.state.builds[fridge]), 0, "")

func test_everything_here_is_the_zones_crates_not_stockpiles_or_fridges(t):
	start()
	clear_land()
	var box := put("honesty_box", Vector2i(24, 6))
	var crate := put("crate", Vector2i(27, 6))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 10}, {"item": "tomatoes", "count": 3}, null, null]})
	var pile := put("stone_stockpile", Vector2i(24, 9))
	land.set_build(pile, {"slots": [{"item": "stone", "count": 20}]})
	var got := Tills.sells(land.state, box)
	got.sort()
	t.eq(got, ["tomatoes", "wood"], "")
	t.eq(Tills.shop_storage(land.state, Zones.zone_of(land.state, box)), [crate], "")

func test_a_counters_chips_follow_the_zone(t):
	start()
	clear_land()
	var counter_here := put("counter", Vector2i(24, 6))
	var crate := put("crate", Vector2i(27, 6))
	land.set_build(crate, {"slots": [{"item": "tomatoes", "count": 3}, null, null, null]})
	t.eq(Tills.sells(land.state, counter_here), ["tomatoes"], "no kitchen: goods only")
	put("fridge", Vector2i(24, 9))
	t.eq(Tills.sells(land.state, counter_here).size(), 1 + 2, "a fridge: every cold dish we can grow for too, two in autumn (a hot one needs a hotbox)")
	put("prep_table", Vector2i(26, 10))
	t.ok(not "tomatoes" in Tills.sells(land.state, counter_here), "a prep table: never its own ingredients")

func test_a_menu_board_no_longer_decides(t):
	kitchen()
	land.set_build(board, {"is_open": false, "menu": []})
	t.eq(Dishes.why_counter_closed(land.state, counter), "", "")
	t.eq(Tills.menu(land.state, counter), ["garden_salad"], "the counter's own list")

func test_switching_a_counter_off_closes_it(t):
	kitchen()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	t.eq(Dishes.why_counter_closed(land.state, counter), Dishes.SWITCHED_OFF, "")
	t.eq(Tills.menu(land.state, counter), [], "")

func test_would_sell_from(t):
	start()
	clear_land()
	var crate := put("crate", Vector2i(30, 20))
	put("wood_stockpile", Vector2i(30, 23))
	put("honesty_box", Vector2i(60, 30))
	put("crate", Vector2i(62, 30))
	t.eq(Tills.would_sell_from(land.state, {"what": "honesty_box", "cell": Vector2i(28, 20), "turn": 0}), [crate], "")

func test_names_count_each_kind_in_the_zone(t):
	start()
	clear_land()
	var counter := put("counter", Vector2i(24, 6))
	var box := put("honesty_box", Vector2i(28, 6))
	var other := put("honesty_box", Vector2i(28, 9))
	t.eq([Tills.name_of(land.state, counter), Tills.name_of(land.state, box), Tills.name_of(land.state, other)], ["Counter 1", "Honesty box 1", "Honesty box 2"], "")
	t.eq([Tills.kind_word("counter"), Tills.kind_word("bell"), Tills.kind_word("honesty_box")], ["counter", "bell", "honesty box"], "")

# What a counter or bell says over it and on hover. Closed at the road sign, the counters say so too, and so does one with
# nothing on its list. Whoever's already queueing is still served (test_open): this is only what they say.
func test_what_a_counter_says_follows_the_sign_and_its_list(t):
	kitchen()
	t.eq(Tills.why_shown_closed(land.state, counter), "", "open, with a salad on its list")
	land.state.is_closed = true
	t.eq(Tills.why_shown_closed(land.state, counter), Dishes.SWITCHED_OFF, "the whole place is closed")
	land.state.is_closed = false
	land.set_build(counter, {"till": only([])})
	t.eq(Tills.why_shown_closed(land.state, counter), Tills.SELLS_NOTHING, "nothing on its list")
	land.set_build(counter, {"till": Tills.set_on(only([]), Tills.EVERYTHING, true)})
	t.eq(Tills.why_shown_closed(land.state, counter), Tills.SELLS_NOTHING, "Everything here is off beside a prep table, so nothing applies")
	land.set_build(counter, {"till": Tills.set_on(only([]), Tills.EVERY_DISH, true)})
	t.eq(Tills.why_shown_closed(land.state, counter), "", "Every dish applies in a kitchen")
	land.set_build(counter, {"till": Tills.set_on(only([]), Tills.EVERYTHING, true)})
	land.change({"do": "build", "id": table, "build": null})
	Zones.changed()
	t.eq(Tills.why_shown_closed(land.state, counter), "", "Everything here is on its list with no prep table, even with nothing in stock")
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	t.eq(Tills.why_shown_closed(land.state, counter), Dishes.SWITCHED_OFF, "switched off")
