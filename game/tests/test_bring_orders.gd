extends "res://tests/restaurant_land.gd"

# Picking up a plate claims the oldest order for that dish, the claim follows the carrier, and F facing the customer
# hands it over.


func seated_one(wants := ["garden_salad"]) -> Dictionary:
	var one := ordered(wants)
	assert(drive_until(func(): return one.doing == "sitting", 60.0))
	return one


func test_picking_up_a_plate_claims_the_oldest_order(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	t.eq(hold(), "", "")
	t.eq([order_of(first).by, order_of(second).by], [SAM, ""], "")


func test_a_plate_for_a_till_far_off_claims_nothing(t):
	cafe()
	salads()
	var one := ordered()
	var far := put("fridge", Vector2i(60, 30))
	fill(far, {"garden_salad": 1})
	land._spots[SAM] = Vector2(60.5, 29.5)
	land.request(SAM, "take_plate", {"id": far, "dish": "garden_salad"})
	t.eq(order_of(one).by, "", "")
	# Final review I1: nor later, held so far off.
	drive(2.1)
	t.eq(order_of(one).by, "", "held far off, it claims nothing on a pass either")


func test_bringing_it_pays_with_a_tip_at_a_seat(t):
	cafe([SAM], true, true)
	salads()
	var one := seated_one()
	hold()
	beside(one)
	t.eq(land.request(SAM, "bring", {"id": one.id}), "", "")
	var paid := Dishes.price("garden_salad") + MealOrders.TIP
	t.eq([land.state.money, land.today.sold.garden_salad.paid], [paid, paid], "")
	t.eq([order_of(one), land.state.people[SAM].plates], [{}, []], "")
	t.eq([one.doing, one.get("eats", false), one.carries], ["sitting", true, "garden_salad"], "eats where it was brought")
	t.ok(not one.has("awaits"), "waits no longer")
	drive(Dishes.EATS_FOR.y + 1.0)
	t.ok(one.doing in ["up", "back", "gone"], "up and away once it's eaten, not sat for ever: " + one.doing)
	t.eq([land.today.get("gave_up", 0), one.seat, land.traffic._taken_seats().keys().filter(func(at): return at[0] == seat)], [0, {}, []], "fed, not given up, and the seat's free")


func test_standing_pays_no_tip_and_eats_there(t):
	cafe()
	salads()
	var one := ordered()
	assert(drive_until(func(): return one.doing == "awaiting", 60.0))
	hold()
	beside(one)
	land.request(SAM, "bring", {"id": one.id})
	t.eq([land.state.money, one.doing], [Dishes.price("garden_salad"), "eating"], "")
	t.ok(not one.has("awaits"), "waits no longer")
	drive(Dishes.EATS_FOR.y + 1.0)
	t.ok(one.doing in ["back", "gone"], "away once it's eaten: " + one.doing)
	t.eq(land.today.get("gave_up", 0), 0, "fed, not given up")


func test_only_the_right_customer_takes_it(t):
	cafe()
	salads()
	fill(fridge, {"garden_salad": 5, "fruit_cup": 1})
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	var cup := ordered(["fruit_cup"])
	hold()
	beside(cup)
	t.eq(land.request(SAM, "bring", {"id": cup.id}), MealOrders.WRONG_DISH, "")
	land._spots[SAM] = AWAY
	t.eq(land.request(SAM, "bring", {"id": cup.id}), Homestead.TOO_FAR, "")
	t.eq(land.request(SAM, "bring", {"id": 99999}), Dishes.NOBODY_ORDERED, "")


# Review focus 2, the cold half.
func test_a_cold_plate_cant_be_brought(t):
	cafe()
	var hotbox := put("hotbox", Vector2i(22, 10))
	assert(Zones.zone_of(land.state, hotbox) == zone)
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 2, "day": Ages.today, "hot": Ages.now + 5.0}] + Bag.empty(7)})
	var one := ordered(["hot_chips"])
	land._spots[SAM] = Vector2(22.5, 9.5)
	t.eq(land.request(SAM, "take_plate", {"id": hotbox, "dish": "hot_chips"}), "", "")
	t.eq(order_of(one).by, SAM, "")
	Ages.cook_now = land.state.people[SAM].plates[0].cold_at + 1.0
	beside(one)
	t.eq(land.request(SAM, "bring", {"id": one.id}), Kitchen.COLD_PLATE, "")
	drive(2.1)
	t.eq(order_of(one).by, "", "a cold plate claims nothing")
	_reset_ages()


func test_putting_the_plate_back_lets_the_order_go(t):
	cafe()
	salads()
	var one := ordered()
	hold()
	land.request(SAM, "put_plates", {"id": fridge})
	t.eq(order_of(one).by, "", "")


# Review focus 5.
func test_two_plates_claim_two_orders(t):
	cafe([SAM, JO])
	salads()
	var first := ordered()
	var second := ordered()
	hold("garden_salad", JO)
	hold("garden_salad", SAM)
	t.eq([order_of(first).by, order_of(second).by], [JO, SAM], "")


func test_whoever_gets_there_first_serves(t):
	cafe([SAM, JO])
	salads()
	var first := ordered()
	var second := ordered()
	hold("garden_salad", JO)
	hold("garden_salad", SAM)
	beside(first)
	t.eq(land.request(SAM, "bring", {"id": first.id}), "", "Sam got to Jo's first")
	t.eq(order_of(second).by, JO, "Jo's claim moves on")


# Player review 6: the list names the customer the plate is going to.
func test_the_claim_follows_the_carrier(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	assert(drive_until(func(): return first.doing == "awaiting" and second.doing == "awaiting", 60.0))
	hold()
	t.eq(order_of(first).by, SAM, "")
	beside(second)
	land.service.work_out_now()
	t.eq(order_of(first).by, SAM, "held a moment first")
	drive(2.1)
	t.eq([order_of(first).by, order_of(second).by], ["", SAM], "")


# Review M2: a pass every 2 s on a quiet land doesn't stretch the hold.
func test_the_claim_follows_within_a_moment(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	assert(drive_until(func(): return first.doing == "awaiting" and second.doing == "awaiting", 60.0))
	hold()
	land.service.work_out_now()
	beside(second)
	drive(0.5)
	t.eq(order_of(first).by, SAM, "held a moment")
	drive(1.0)
	t.eq([order_of(first).by, order_of(second).by], ["", SAM], "within 1.5 s")


# Review M5: as when someone else serves the customer, a plate whose customer gives up goes to the next order it could be
# for.
func test_a_plate_whose_customer_gives_up_goes_to_the_next(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	hold()
	t.eq(order_of(first).by, SAM, "")
	land.traffic._give_up(first, CustomerLines.GIVES_UP[""][0])
	t.eq([order_of(first), order_of(second).by], [{}, SAM], "")


# Player re-check: a carrier halfway between two customers doesn't swap the line back and forth. Within TIE (0.05 tiles)
# is a tie; past it, the nearer wins.
func test_a_tie_keeps_the_claim(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	assert(drive_until(func(): return first.doing == "awaiting" and second.doing == "awaiting", 60.0))
	hold()
	var toward: Vector2 = (second.at - first.at).normalized()
	var middle: Vector2 = (first.at + second.at) / 2.0
	assert(middle.distance_to(second.at) < Service.FOLLOWS_WITHIN)
	# 0.04 tiles nearer the second.
	land._spots[SAM] = middle + toward * 0.02
	land.take_changes()
	drive(4.1)
	t.eq(order_of(first).by, SAM, "")
	t.eq(land.take_changes().filter(func(c): return c.do == "meal_order").size(), 0, "nothing sent")
	# 0.06 tiles nearer.
	land._spots[SAM] = middle + toward * 0.03
	drive(2.1)
	t.eq([order_of(first).by, order_of(second).by], ["", SAM], "past a tie, the nearer")


# Review focus 2.
func test_a_claim_ends_when_the_carrier_cant_bring_it(t):
	for how in ["leaves", "sleeps", "knocked out"]:
		cafe()
		salads()
		var one := ordered()
		hold()
		match how:
			"leaves":
				land.set_person(SAM, {"here": false})
			"sleeps":
				land.set_person(SAM, {"asleep": true})
			"knocked out":
				land.set_person(SAM, {"out": {"since": 0.0}})
		t.eq(order_of(one).by, "", how + ": at once, not at the next recheck")
		drive(1.1)
		t.eq(order_of(one).state, MealOrders.READY, how + ": four salads left, so someone else can bring one")


func test_a_new_name_keeps_the_claim(t):
	cafe()
	salads()
	var one := ordered()
	hold()
	land.rename_person(SAM, "Samuel")
	t.eq(order_of(one).by, "Samuel", "")


# A plate lifted from a fryer's basket claims an order the fryer makes it for.
func test_a_plate_from_the_fryer_claims_an_order(t):
	cafe()
	var fryer := put("fryer", Vector2i(21, 11))
	assert(Zones.zone_of(land.state, fryer) == zone, "the fryer's in the zone")
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	salads()
	# Potatoes for a batch, so the chips can be made and nobody's told they're out (Task 6).
	fill(crate_in, {"potatoes": 4})
	var one := ordered(["garden_salad"], "hot_chips")
	land.set_build(fryer, {"hanging": {"item": "hot_chips", "count": 1, "cold_at": land.state.cook_clock + 60.0}})
	# In front of it, as test_fryer stands.
	land._spots[SAM] = Vector2(21.5, 10.4)
	var said := land.request(SAM, "fry", {"id": fryer, "does": "take", "all": false, "slot": 0,
		"seen": land.state.builds[fryer].get("acts", 0), "now": land.state.cook_clock})
	t.eq([said, Plates.dishes(land.state.people[SAM])], ["", ["hot_chips"]], "")
	t.eq(order_of(one).by, SAM, "")
