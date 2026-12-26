extends "res://tests/stocking_land.gd"

# Goods buyers who pay at a counter or bell: they queue with the hungry, and whoever's behind it serves them, with no plate.
# With nobody who could serve, they pay at an honesty box in the zone instead, if there is one.


# Staff are stepped too, so drive_until waits on them as well.
func drive(seconds: float) -> void:
	drive_staff(seconds)


# Every honesty box's coins.
func box_coins() -> int:
	return land.state.builds.values().filter(func(build): return Tills.is_box(build)).reduce(func(sum, box): return sum + box.get("coins", 0), 0)


# The kitchen, a crate of wood and stone in its zone, the counter also selling both, SAM behind it.
func a_counter_stall() -> int:
	kitchen()
	var crate := put("crate", Vector2i(26, 10))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, {"item": "stone", "count": 10}, null, null]})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": counter, "what": "stone", "is_on": true})
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	land.traffic.else_roll = 0.9
	return crate


func buyer(wants := ["wood"], many := 4) -> Dictionary:
	var car: Dictionary = land.traffic.add(true, "car", wants)
	car.many = many
	return car


# A buyer who's already decided to stop, pulling in at this spot on the roadside. Only four or five cars find room on
# the roadside by a stall when they all decide together, so a full line needs them put where they park.
func parked_buyer(spot: float, many := 1) -> Dictionary:
	var car := buyer(["wood"], many)
	car.merge({"doing": Traffic.PULLING_IN, "spot": spot, "x": spot + 12.0}, true)
	return car


func queued() -> Array:
	return land.traffic.shoppers.filter(func(s): return s.doing in ["to_queue", "queued"])


func away() -> void:
	land._spots[SAM] = Vector2(70.0, 50.0)


# A bell set down on the ground at this cell, facing the road, as test_bell's on_the_ground does. Gives its id.
func put_bell(cell: Vector2i) -> int:
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	give(SAM, {"bell": 1})
	land.stand(SAM, Vector2(cell) + Vector2(-1.5, 0.5))
	var why := land.request(SAM, "set_down", {"slot": 0, "cell": cell, "turn": 0, "at": Vector2(cell) + Vector2.ONE * 0.5, "angle": 0})
	assert(why == "", why)
	return land.state.next_id - 1


func test_could_serve_counts_a_player_within_six_tiles(t):
	a_counter_stall()
	var middle := Plot.middle_of(land.state.builds[counter])
	land._spots[SAM] = middle + Vector2(5.9, 0.0)
	t.ok(land.traffic.could_serve(counter), "")
	land._spots[SAM] = middle + Vector2(6.1, 0.0)
	t.ok(not land.traffic.could_serve(counter), "")


func test_could_serve_leaves_out_whoever_is_asleep(t):
	a_counter_stall()
	land.set_person(SAM, {"asleep": true})
	t.ok(not land.traffic.could_serve(counter), "")


func test_a_goods_buyer_queues_when_someone_could_serve(t):
	a_counter_stall()
	var car := buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.state.builds[counter].ticket, {"id": car.id, "item": "wood", "many": 4}, "")
	t.eq(land.traffic.shoppers[0].patience_of, float(Dishes.PATIENCE), "90 s at the front")


func test_f_serves_goods_with_no_plate(t):
	var crate := a_counter_stall()
	var car := buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.kitchen.serve(SAM, counter), "", "empty hands")
	t.eq([land.state.money, Bag.count(land.state.builds[crate].slots, "wood")], [16, 16], "")
	var one: Dictionary = land.traffic.shopper(car.id)
	t.eq([one.carries, one.get("unpaid", false), one.has("counter"), land.state.builds[counter].get("ticket")], ["wood", false, false, null], "off with it, paid for")


func test_anything_else_adds_one_unit(t):
	t.eq([Traffic.adds_one(0.24), Traffic.adds_one(0.25)], [true, false], "1 in 4")
	a_counter_stall()
	land.traffic.else_roll = 0.0
	buyer(["wood", "stone"])
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	land.kitchen.serve(SAM, counter)
	t.eq(land.today.sold.get("stone", {}).get("many", 0), 1, "one unit of their other want")


func test_anything_else_is_rolled_once(t):
	a_counter_stall()
	land.traffic.else_roll = 0.0
	var car := buyer(["wood", "stone"])
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.traffic.basket_for(car.id), {"wood": 4, "stone": 1}, "")
	land.traffic.else_roll = 0.9
	t.eq(land.traffic.basket_for(car.id), {"wood": 4, "stone": 1}, "kept on the shopper")


func test_counter_staff_on_shift_count_as_someone(t):
	a_counter_stall()
	away()
	land.state.hour = 12.0
	var walker := worker("counter", counter)
	t.ok(land.traffic.could_serve(counter), "on shift and free")
	buyer()
	drive_until(func(): return land.state.money > 0, 120.0)
	t.eq(land.state.money, 16, "the worker handed it over")
	walker.carries = "garden_salad"
	t.ok(not land.traffic.could_serve(counter), "carrying a plate")
	walker.carries = ""
	walker.doing = "fetching"
	t.ok(not land.traffic.could_serve(counter), "off to the fridge")
	walker.doing = "at_post"
	land.state.hour = 17.0
	t.ok(not land.traffic.could_serve(counter), "off shift")


func test_nobody_near_sends_them_to_the_box(t):
	a_counter_stall()
	till_selling([], Vector2i(26, 8))
	away()
	buyer()
	drive_until(func(): return box_coins() > 0)
	t.eq([box_coins(), land.state.builds[counter].get("ticket")], [16, null], "")


func test_till_for_goes_to_whoever_could_serve_then_a_box_then_any_counter(t):
	a_counter_stall()
	var zone := Zones.zone_of(land.state, counter)
	var near := till_selling([], Vector2i(26, 8))
	var far := till_selling([], Vector2i(28, 8))
	t.eq([Zones.zone_of(land.state, near), Zones.zone_of(land.state, far)], [zone, zone], "all in the one zone")
	var between := (Plot.middle_of(land.state.builds[near]) + Plot.middle_of(land.state.builds[far])) / 2.0
	t.eq(land.traffic.till_for(zone, "wood", between), counter, "someone's behind the counter")
	away()
	t.eq(land.traffic.till_for(zone, "wood", between), near, "the same way to both: the lower id")
	t.eq(land.traffic.till_for(zone, "wood", between + Vector2(0.2, 0.0)), far, "the nearer box")
	land.change({"do": "build", "id": near, "build": null})
	land.change({"do": "build", "id": far, "build": null})
	t.eq(land.traffic.till_for(zone, "wood", between), counter, "with no box, the counter anyway")
	t.eq(land.traffic.till_for(zone, "pumpkins", between), 0, "nothing sells it")


func test_with_no_box_they_queue_anyway(t):
	a_counter_stall()
	away()
	land.take_changes()
	buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	drive(2.0)
	t.ok(land.take_changes().any(func(c): return c.do == "bell"), "the ding calls whoever is near")
	t.eq(queued().size(), 1, "still waiting")


# All six at once, all stopping while the line's still empty: the sixth to pick up finds it full.
func test_a_full_queue_means_queue_full_next_time(t):
	a_counter_stall()
	land.take_changes()
	for i in Dishes.QUEUE + 1:
		parked_buyer(10.0 + i * 10.0)
	drive_until(func(): return land.today.no_space > 0, 240.0)
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words in CustomerLines.QUEUE_FULL), "")
	t.eq(queued().size(), Dishes.QUEUE, "")
	t.eq([land.today.no_space, land.today.get("gave_up", 0)], [1, 0], "counted with the cars that found no room")


func test_a_full_queue_keeps_new_drivers_from_stopping(t):
	a_counter_stall()
	for i in Dishes.QUEUE:
		parked_buyer(10.0 + i * 10.0)
	drive_until(func(): return queued().size() == Dishes.QUEUE, 240.0)
	var late := buyer(["wood"], 1)
	drive_until(func(): return late.x < 0.0 or late.doing != Traffic.DRIVING, 60.0)
	t.eq([late.doing, late.wants, land.today.no_space], [Traffic.DRIVING, [], 0], "made up its mind at the sign, and drove on")


# Someone sent to a line that's full by the time they reach it (as when hungry drivers who decided at the sign get there
# first) tries once more: here, the box.
func test_reaching_a_line_full_by_then_routes_once_more(t):
	a_counter_stall()
	for i in Dishes.QUEUE:
		parked_buyer(10.0 + i * 10.0)
	drive_until(func(): return queued().filter(func(s): return s.has("reached")).size() == Dishes.QUEUE, 240.0)
	till_selling([], Vector2i(26, 8))
	var late := parked_buyer(70.0)
	drive_until(func(): return land.traffic.shopper(late.id).get("doing", "") == "shopping")
	var one: Dictionary = land.traffic.shopper(late.id)
	one.merge({"item": "wood", "many": 1, "zone": Zones.zone_of(land.state, counter), "carries": "wood", "unpaid": true, "others": [], "wait": 0.0}, true)
	land.traffic._queue_at(one, counter)
	drive_until(func(): return one.doing in ["to_box", "at_box"])
	t.eq([one.get("rerouted", false), one.has("counter")], [true, false], "")
	drive_until(func(): return box_coins() == 4)


func test_everyone_in_the_queue_walks_to_the_box_when_nobody_could_serve(t):
	a_counter_stall()
	till_selling([], Vector2i(26, 8))
	for i in 3:
		buyer(["wood"], 1)
	drive_until(func(): return queued().size() == 3 and land.state.builds[counter].get("ticket") != null)
	var front: int = land.state.builds[counter].ticket.id
	away()
	drive(2.0)
	var walking: Array = land.traffic.shoppers.filter(func(s): return s.doing in ["to_box", "at_box"])
	t.eq(walking.size(), 3, "all three, the one at the front too")
	t.ok(walking.any(func(s): return s.id == front), "the one holding the ticket")
	t.eq(land.state.builds[counter].get("ticket"), null, "the ticket is put down")
	drive_until(func(): return box_coins() == 12)
	t.eq(land.today.get("gave_up", 0), 0, "")


func test_a_diner_with_a_ticket_keeps_their_place_when_nobody_could_serve(t):
	a_counter_stall()
	till_selling([], Vector2i(26, 8))
	land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.state.builds[counter].get("ticket", {}).get("dish", "") == "garden_salad", 240.0)
	var ticket: Dictionary = land.state.builds[counter].ticket
	away()
	drive(3.0)
	t.eq(land.state.builds[counter].get("ticket"), ticket, "still waiting at the counter")
	t.ok(queued().any(func(s): return s.id == ticket.id), "")


func test_a_giving_up_buyer_takes_nothing(t):
	var crate := a_counter_stall()
	away()
	var car := buyer()
	drive_until(func(): return land.today.get("gave_up", 0) > 0, Dishes.PATIENCE + 60.0)
	t.eq([land.today.gave_up, Bag.count(land.state.builds[crate].slots, "wood"), land.today.sold], [1, 20, {}], "")
	t.eq([land.traffic.shopper(car.id).carries, land.traffic.carried_goods()], ["", {}], "the look-alike put down")


func test_changing_a_list_doesnt_turn_away_whoever_is_on_the_way(t):
	var crate := a_counter_stall()
	buyer()
	drive_until(func(): return not queued().is_empty())
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": false})
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.kitchen.serve(SAM, counter), "", "served as if nothing changed")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 16, "")


func test_a_friend_taking_the_last_means_oh_youre_out(t):
	var crate := a_counter_stall()
	var car := buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	land.set_build(crate, {"slots": Bag.empty(4)})
	land.take_changes()
	t.eq(land.kitchen.serve(SAM, counter), "", "")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words in CustomerLines.OUT), "")
	var one: Dictionary = land.traffic.shopper(car.id)
	t.eq([one.doing, one.carries, land.state.builds[counter].get("ticket"), land.today.get("gave_up", 0), land.state.money], ["back", "", null, 0, 0], "")


func test_a_till_taken_down_sends_its_queue_home(t):
	var crate := a_counter_stall()
	buyer()
	buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null and queued().size() == 2)
	land.change({"do": "build", "id": counter, "build": null})
	drive_until(func(): return land.traffic.shoppers.all(func(s): return s.doing == "back" and s.carries == ""))
	t.eq([Bag.count(land.state.builds[crate].slots, "wood"), land.today.sold, land.traffic.carried_goods()], [20, {}, {}], "")
	t.eq(land.today.get("gave_up", 0), 0, "nobody counted as giving up")


# A bell put on a counter serves as the counter, so its own line goes: the goods buyer's ticket goes with them.
func test_a_bell_put_on_a_counter_drops_the_goods_ticket(t):
	a_counter_stall()
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": false})
	var bell := put_bell(Vector2i(26, 7))
	sell(bell, ["wood"])
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[bell])
	buyer()
	drive_until(func(): return land.state.builds[bell].get("ticket") != null)
	land.set_build(bell, {"on": counter})
	drive_until(func(): return land.traffic.shoppers.all(func(s): return s.doing == "back"))
	t.eq([land.state.builds[bell].get("ticket"), land.today.get("gave_up", 0)], [null, 0], "")


# The box is walled in by rocks: with nobody who could serve, they queue at the counter anyway rather than give up.
func test_a_box_they_cant_reach_means_the_counter_anyway(t):
	a_counter_stall()
	var box := till_selling([], Vector2i(30, 9))
	t.eq(Zones.zone_of(land.state, box), Zones.zone_of(land.state, counter), "in the one zone")
	for side in Plot.SIDES + Plot.CORNERS:
		grow(Vector2i(30, 9) + side, "rock")
	away()
	var car := buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq([land.state.builds[counter].ticket.id, land.today.no_way], [car.id, 0], "")


func test_a_save_mid_queue_loses_no_goods(t):
	var crate := a_counter_stall()
	buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq(land.traffic.shoppers, [], "")
	t.eq(land.state.builds[counter].get("ticket"), null, "")
	t.eq([Bag.count(land.state.builds[crate].slots, "wood"), land.today.get("gave_up", 0)], [20, 0], "")


# A fresh till of each kind, built for real, sells nothing until someone says what, and that's all it needs.
func test_every_fresh_till_sells_once_told_what(t):
	for what in ["counter", "bell", "honesty_box"]:
		start()
		clear_land()
		land.traffic._until_next = [1e9, 1e9]
		land.traffic.lively = false
		land.traffic.box_roll = 0.0
		build(SAM, "sign", Vector2i(20, 1))
		var crate := build(SAM, "crate", Vector2i(26, 4))
		give(SAM, {"wood": 10})
		land.request(SAM, "store_all", {"id": crate})
		var till := put_bell(Vector2i(24, 4)) if what == "bell" else build(SAM, what, Vector2i(24, 4))
		t.eq(land.state.builds[till].till, Tills.only([]), "%s: nothing yet" % what)
		buyer(["wood"], 2)
		drive(60.0)
		t.eq([paid(), land.traffic.vehicles], [0, []], "%s: so nobody stops" % what)
		t.eq(land.request(SAM, "till_sells", {"id": till, "what": "wood", "is_on": true}), "", "%s: told" % what)
		land._spots[SAM] = Dishes.behind(land.state, land.state.builds[till]) if what != "honesty_box" else Plot.middle_of(land.state.builds[till]) + Vector2(0.0, 1.5)
		buyer(["wood"], 2)
		drive_until(func(): return land.state.builds[till].get("ticket") != null or paid() > 0)
		if what != "honesty_box":
			t.eq(land.kitchen.serve(SAM, till), "", what)
		t.eq(paid(), 8, "%s sold" % what)
