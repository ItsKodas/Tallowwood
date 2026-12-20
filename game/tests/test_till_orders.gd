extends "res://tests/kitchen_land.gd"

# Each counter and bell takes orders only, or takes and serves as before.


func test_a_till_starts_on_take_and_serve(t):
	kitchen()
	t.eq(Tills.takes_orders(land.state, counter), false, "")
	t.ok(not Tills.fresh("counter").has("takes_orders"), "old lists and new ones read the same")


func test_the_switch_sets_a_value(t):
	kitchen()
	for i in 2:
		t.eq(land.request(SAM, "till_orders", {"id": counter, "takes_orders": true}), "", "set, not flipped")
	t.eq(Tills.takes_orders(land.state, counter), true, "")
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	t.eq(Tills.takes_orders(land.state, counter), false, "")


func test_only_counters_and_bells_take_orders(t):
	kitchen()
	var box := put(Tills.BOX, Vector2i(26, 9))
	t.eq(land.request(SAM, "till_orders", {"id": box, "takes_orders": true}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "till_orders", {"id": table, "takes_orders": true}), Homestead.GONE, "")
	t.eq(land.request(SAM, "till_orders", {"id": counter, "takes_orders": 1}), Homestead.NONSENSE, "")


func test_switching_makes_one_line_on_closing_y(t):
	kitchen()
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": true})
	land.take_changes()
	land.request(SAM, "till_news", {"ids": [counter]})
	t.eq(land.take_changes().filter(func(c): return c.do == "till_changed").size(), 1, "")


func test_it_is_saved(t):
	kitchen()
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": true})
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq(Tills.takes_orders(land.state, counter), true, "")
