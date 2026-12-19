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

func test_emptying_an_honesty_box(t):
	kitchen()
	var box := put("honesty_box", Vector2i(22, 7))
	land.set_build(box, {"coins": 12, "notes": []})
	t.eq(land.request(SAM, "empty_box", {"id": box}), "", "")
	t.eq([land.state.money, land.state.builds[box].coins], [12, 0], "")
