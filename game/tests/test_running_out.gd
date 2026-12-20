extends "res://tests/restaurant_land.gd"

# Saying we can't make it, at the till or where they wait. They choose again, or go without a fuss.


func two_dishes() -> void:
	cafe()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})


# Ordered while there was enough to make it, and then there isn't. Gives them.
func then_out(wants := ["garden_salad"], dish := "") -> Dictionary:
	makings()
	var one := ordered(wants, dish)
	fill(crate_in, {})
	drive(2.1)
	assert(order_of(one).state == MealOrders.OUT)
	return one


func test_the_ticket_says_out_of_that(t):
	cafe()
	at_front()
	t.eq(land.state.builds[counter].ticket.get("out", false), true, "no salad and nothing to make one")
	salads()
	drive(2.1)
	t.eq(land.state.builds[counter].ticket.get("out", false), false, "")


func test_at_the_till_they_choose_again(t):
	two_dishes()
	fill(fridge, {"fruit_cup": 2})
	var one := at_front(["garden_salad", "fruit_cup"], "garden_salad")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "F says we're out")
	t.eq([land.state.builds[counter].ticket.dish, land.state.builds[counter].ticket.get("out", false)], ["fruit_cup", false], "")
	t.eq(land.state.get("meal_orders", {}), {}, "not ordered yet")
	land.request(SAM, "serve", {"id": counter})
	t.eq(order_of(one).dish, "fruit_cup", "F again takes it")


func test_with_everything_out_they_leave_politely(t):
	cafe()
	at_front(["garden_salad"])
	var gave_up: int = land.today.get("gave_up", 0)
	land.take_changes()
	behind()
	land.request(SAM, "serve", {"id": counter})
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq([land.today.get("gave_up", 0), land.state.builds[counter].get("ticket")], [gave_up, null], "not giving up")


# Two fruit cups: one spoken for by the older order, one free (review I1: out for them, as if ordered last).
func test_after_ordering_anyone_can_say_its_out(t):
	two_dishes()
	makings()
	fill(fridge, {"fruit_cup": 2})
	var one := ordered(["garden_salad", "fruit_cup"], "garden_salad")
	var other := ordered(["fruit_cup"])
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), Homestead.NONSENSE, "it can still be made")
	fill(crate_in, {})
	drive(2.1)
	t.eq(order_of(one).state, MealOrders.OUT, "")
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), "", "")
	t.eq(order_of(one).dish, "fruit_cup", "")
	t.ok(order_of(one).n > order_of(other).n, "on the end of the list")
	t.ok(order_of(one).state != "", "worked out at once")


# They go down their own list in the order they drew it, past what's out and what the till doesn't sell.
func test_they_choose_the_first_of_their_wants_we_have(t):
	two_dishes()
	fill(fridge, {"fruit_cup": 1})
	var one := at_front(["garden_salad", "salad_sandwich", "fruit_cup"], "garden_salad")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq([land.state.builds[counter].ticket.dish, one.ordered], ["fruit_cup", "fruit_cup"], "")


# Their wait goes on from where it was, ring and all: telling them isn't a fresh start.
func test_their_patience_carries_on(t):
	two_dishes()
	fill(fridge, {"fruit_cup": 1})
	var one := then_out(["garden_salad", "fruit_cup"], "garden_salad")
	var patience: float = one.patience
	var patience_of: float = one.patience_of
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), "", "")
	t.ok(one.patience <= patience, "")
	t.eq([one.patience_of, one.has("awaits")], [patience_of, true], "")


func test_told_with_nothing_else_they_leave_politely(t):
	cafe()
	var one := then_out()
	var gave_up: int = land.today.get("gave_up", 0)
	land.take_changes()
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), "", "")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq([order_of(one), one.doing, one.has("awaits"), land.today.get("gave_up", 0)], [{}, "back", false, gave_up], "")


func test_telling_needs_to_be_within_reach(t):
	cafe()
	var one := then_out()
	t.eq(land.request(SAM, "tell", {"id": one.id}), Homestead.TOO_FAR, "")
	t.eq(order_of(one).dish, "garden_salad", "")


# A plate in someone's hands for it means it isn't out: nobody's told, and the claim stays.
func test_a_claimed_order_isnt_out(t):
	cafe()
	var one := then_out()
	salads(1)
	t.eq(hold(), "", "")
	t.eq(order_of(one).by, SAM, "")
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), Homestead.NONSENSE, "")
	t.eq(order_of(one).by, SAM, "")


func test_nobody_to_tell(t):
	cafe()
	t.eq(land.request(SAM, "tell", {"id": 999}), Dishes.NOBODY_ORDERED, "")
	t.eq(land.request(SAM, "tell", {"id": "x"}), Homestead.NONSENSE, "")


# The only fruit cup is spoken for by an older order, so it's out for them too: they go without a fuss.
func test_a_dish_spoken_for_counts_as_out(t):
	two_dishes()
	makings()
	fill(fridge, {"fruit_cup": 1})
	var one := ordered(["garden_salad", "fruit_cup"], "garden_salad")
	var other := ordered(["fruit_cup"])
	t.eq(order_of(other).state, MealOrders.READY, "")
	fill(crate_in, {})
	drive(2.1)
	land.take_changes()
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), "", "")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq([order_of(one), order_of(other).state], [{}, MealOrders.READY], "")


# At the till too: the salad and the fruit cup are both spoken for, so one F and they're off.
func test_at_the_till_spoken_for_is_out(t):
	two_dishes()
	fill(fridge, {"garden_salad": 1, "fruit_cup": 1})
	ordered(["garden_salad"])
	ordered(["fruit_cup"])
	at_front(["garden_salad", "fruit_cup"], "garden_salad")
	t.eq(land.state.builds[counter].ticket.get("out", false), true, "the one salad is spoken for")
	land.take_changes()
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq(land.state.builds[counter].get("ticket"), null, "")


# Told salad's out, they had fruit cup; that runs out and salads come in, but they never go back to what they were told was
# out, so stock coming and going never sends them round in circles.
func test_told_twice_they_never_go_back(t):
	two_dishes()
	fill(fridge, {"fruit_cup": 1})
	var one := at_front(["garden_salad", "fruit_cup"], "garden_salad")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "told")
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "fruit cup ordered")
	t.eq(order_of(one).dish, "fruit_cup", "")
	fill(fridge, {"garden_salad": 5})
	drive(2.1)
	t.eq(order_of(one).state, MealOrders.OUT, "")
	land.take_changes()
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), "", "")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq(order_of(one), {}, "")


# Makings arrive and someone says it's out before the orders are next worked out: it's looked at again first, and it can be
# made, so nobody's sent away (review M1).
func test_just_made_makeable_isnt_out(t):
	cafe()
	var one := then_out()
	makings()
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), Homestead.NONSENSE, "")
	t.eq([order_of(one).dish, order_of(one).state], ["garden_salad", MealOrders.MAKE], "")


# At the till too: salads in the fridge just now, and F takes the order.
func test_just_stocked_at_the_till_is_taken(t):
	cafe()
	var one := at_front()
	t.eq(land.state.builds[counter].ticket.get("out", false), true, "")
	salads()
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq(order_of(one).dish, "garden_salad", "")


# With the till taken down there's no list to choose from: told it's out, they go without a fuss (review M2, M3).
func test_with_the_till_gone_they_leave_politely(t):
	two_dishes()
	fill(fridge, {"fruit_cup": 2})
	var one := then_out(["garden_salad", "fruit_cup"], "garden_salad")
	behind()
	land.request(SAM, "take_down", {"id": counter})
	t.eq(land.state.builds.has(counter), false, "")
	drive(2.1)
	t.eq(order_of(one).state, MealOrders.OUT, "")
	land.take_changes()
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), "", "")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq(order_of(one), {}, "")
