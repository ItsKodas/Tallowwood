extends "res://tests/helper.gd"

# Travellers who pull in for a rest cook their own food on a barbecue, then sit and eat it.


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# Drives on until it's true, for at most this long. Whether it came true.
func until(check: Callable, seconds: float) -> bool:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		if check.call():
			return true
	return false


# A sign with the REST AREA board up, a bench and a fire, late at night, and a barbecue nearby. Gives the barbecue's id.
func rest_stop(with_bbq := true, bbq_at := Vector2i(25, 5)) -> int:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 21.0
	var sign := build(SAM, "sign", Vector2i(20, 1))
	land.request(SAM, "rest_board", {"id": sign, "is_up": true})
	build(SAM, "bench", Vector2i(22, 6))
	build(SAM, "campfire", Vector2i(22, 8))
	land.traffic.grill_odds = 1.0
	land.traffic.step(1.1)
	return build(SAM, "bbq", bbq_at) if with_bbq else 0


func resting() -> Dictionary:
	var car := land.traffic.add(true, "car")
	car.rests = true
	return car


func visitor(i := 0) -> Dictionary:
	return land.traffic.shoppers[i] if land.traffic.shoppers.size() > i else {}


func test_how_likely_they_are_to_cook(t):
	t.eq(Traffic.grill_chance(12.5), Traffic.GRILLS_AT_MEALS, "about half at lunch")
	t.eq(Traffic.grill_chance(18.0), Traffic.GRILLS_AT_MEALS, "and at tea")
	t.eq(Traffic.grill_chance(21.0), Traffic.GRILLS_BETWEEN, "fewer otherwise")
	t.ok(Traffic.GRILLS_AT_MEALS > Traffic.GRILLS_BETWEEN, "")


func test_where_the_cook_stands(t):
	var bbq := {"what": "bbq", "cell": Vector2i(25, 5), "turn": 0, "left": 0}
	var spot := Traffic.grill_spot(bbq)
	t.ok(spot.y < 5.0 and is_equal_approx(spot.x, 25.5), "out of its front, off the tile: %s" % spot)
	var turned := {"what": "bbq", "at": Vector2(10.5, 10.5), "angle": 90, "left": 0}
	spot = Traffic.grill_spot(turned)
	t.ok(spot.x > 10.8 and is_equal_approx(spot.y, 10.5), "turned, it's round with the front: %s" % spot)


func test_a_visitor_cooks_then_sits_and_eats_then_leaves(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "to_grill", 30.0), "off to the barbecue")
	t.eq(visitor().get("grill", 0), bbq, "this one")
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 30.0), "cooking")
	var one := visitor()
	var middle := Plot.middle_of(land.state.builds[bbq])
	t.ok(one.at.distance_to(Traffic.grill_spot(land.state.builds[bbq])) < 0.01, "at its front")
	t.ok(absf(angle_difference(one.facing, (middle - one.at).angle())) < 0.01, "facing it")
	t.eq(one.carries, "", "nothing in hand yet")
	var grills: PackedFloat32Array = land.traffic.packed().grills
	t.eq(Array(grills), [float(one.id), float(bbq)], "every PC hears who's cooking where")
	drive(Traffic.GRILLS_FOR - 1.0)
	t.eq(one.doing, "grilling", "for a good while")
	t.ok(until(func(): return one.doing != "grilling", 2.0), "then done")
	t.eq(one.carries, Traffic.GRILLED, "a plate of it")
	t.eq(one.get("eats", false), true, "to eat")
	t.eq(one.get("grill", 0), 0, "and the barbecue's free")
	t.eq(land.traffic.packed().grills.size(), 0, "nobody's cooking now")
	t.ok(until(func(): return one.doing == "sitting", 20.0), "sat down with it")
	t.eq(one.carries, Traffic.GRILLED, "still has it")
	t.ok(until(func(): return land.traffic.shoppers.is_empty(), Dishes.EATS_FOR.y + 40.0), "eats it and goes")
	t.eq(land.state.visitors_on, {}, "the seat's free again")


# One put down anywhere, turned, is cooked on from its own front.
func test_a_turned_barbecue_off_the_tiles(t):
	rest_stop(false)
	give(SAM, Things.BUILDS.bbq.cost)
	land._spots[SAM] = Vector2(24.5, 7.5)
	t.eq(land.request(SAM, "place", {"what": "bbq", "cell": Vector2i(25, 5), "turn": 0, "at": Vector2(25.6, 5.4), "angle": 90}), "", "")
	var bbq: int = land.state.next_id - 1
	for i in Things.BUILDS.bbq.hits:
		land._time += 1.0
		land.request(SAM, "hammer", {"id": bbq})
	t.eq(land.state.builds[bbq].left, 0, "built")
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking")
	var middle := Plot.middle_of(land.state.builds[bbq])
	t.ok(visitor().at.x > middle.x + 0.5, "on its front side: %s" % visitor().at)


func test_one_cook_at_a_time(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "the first cooks")
	var first := visitor()
	resting()
	var waited := false
	var most := 0
	for i in int(25.0 / 0.05):
		land.traffic.step(0.05)
		var second := visitor(1)
		waited = waited or second.get("doing", "") == "grill_wait"
		var cooks := land.traffic.shoppers.filter(func(one): return one.get("grill", 0) == bbq and one.doing in ["to_grill", "grilling"])
		most = maxi(most, cooks.size())
		if waited and second.get("doing", "") in ["to_seat", "sitting"]:
			break
	var second := visitor(1)
	t.eq(most, 1, "never two at it")
	t.ok(waited, "the second waits a while")
	t.ok(second.get("doing", "") in ["to_seat", "sitting"], "then gives up and sits: %s" % second.get("doing", ""))
	t.eq([second.carries, second.get("eats", false), second.get("grill", 0)], ["", false, 0], "with nothing to eat")
	t.eq(first.doing, "grilling", "the first is still cooking")


func test_a_second_waits_for_one_that_finishes_soon(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "the first cooks")
	var first := visitor()
	resting()
	t.ok(until(func(): return visitor(1).get("doing", "") == "grill_wait", 40.0), "the second waits")
	first.wait = 0.05
	t.ok(until(func(): return visitor(1).get("doing", "") == "grilling", 20.0), "and takes over when it's free")
	t.eq(visitor(1).get("grill", 0), bbq, "")


func test_with_no_barbecue_nothing_changes(t):
	rest_stop(false)
	resting()
	var seen := {}
	for i in int(40.0 / 0.05):
		land.traffic.step(0.05)
		seen[visitor().get("doing", "")] = true
	t.ok(not (seen.has("to_grill") or seen.has("grilling") or seen.has("grill_wait")), "nobody cooks: %s" % [seen.keys()])
	t.eq(visitor().get("doing", ""), "sitting", "they sit, as ever")
	t.eq(visitor().get("eats", false), false, "with nothing to eat")


func test_too_far_or_unfinished_and_nobody_cooks(t):
	rest_stop(true, Vector2i(25, 5) + Vector2i(0, int(Traffic.WALKS_TO_GRILL) + 4))
	resting()
	t.ok(not until(func(): return visitor().get("doing", "") in ["to_grill", "grill_wait"], 30.0), "too far to bother")
	rest_stop(false)
	give(SAM, Things.BUILDS.bbq.cost)
	land.request(SAM, "place", {"what": "bbq", "cell": Vector2i(25, 5), "turn": 0})
	resting()
	t.ok(not until(func(): return visitor().get("doing", "") in ["to_grill", "grill_wait"], 30.0), "not on one that isn't built yet")


func test_nobody_cooks_when_luck_says_no(t):
	rest_stop()
	land.traffic.grill_odds = 0.0
	resting()
	t.ok(not until(func(): return visitor().get("doing", "") in ["to_grill", "grill_wait"], 30.0), "")
	t.eq(visitor().get("doing", ""), "sitting", "")


func test_taking_it_down_mid_cook_sends_them_to_sit(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking")
	land._spots[SAM] = Plot.middle_of(land.state.builds[bbq]) + Vector2(1.5, 0.0)
	t.eq(land.request(SAM, "take_down", {"id": bbq}), "", "taken down while they cook")
	drive(0.1)
	var one := visitor()
	t.ok(one.doing in ["to_seat", "sitting"], "off to sit: %s" % one.doing)
	t.eq([one.carries, one.get("eats", false), one.get("grill", 0)], ["", false, 0], "with nothing to eat")
	t.eq(land.traffic.packed().grills.size(), 0, "")


func test_moving_it_mid_cook_sends_them_to_sit(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking")
	land._spots[SAM] = Plot.middle_of(land.state.builds[bbq]) + Vector2(0.0, 1.5)
	t.eq(land.request(SAM, "move", {"id": bbq, "cell": Vector2i(27, 5), "turn": 0}), "", "moved while they cook")
	drive(0.1)
	var one := visitor()
	t.ok(one.doing in ["to_seat", "sitting"], "off to sit: %s" % one.doing)
	t.eq([one.carries, one.get("grill", 0)], ["", 0], "with nothing to eat")


func test_on_the_way_and_it_goes(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "to_grill", 30.0), "on the way")
	land._spots[SAM] = Plot.middle_of(land.state.builds[bbq]) + Vector2(1.5, 0.0)
	t.eq(land.request(SAM, "take_down", {"id": bbq}), "", "")
	drive(0.1)
	t.ok(visitor().doing in ["to_seat", "sitting"], "off to sit: %s" % visitor().doing)


func test_no_seat_after_so_they_eat_by_the_car(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking")
	# Both places taken by us.
	var bench: int = land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "bench")[0]
	for i in 2:
		var name: String = [SAM, JO][i]
		land._spots[name] = Vector2(23.0, 7.0)
		t.eq(land.request(name, "sit", {"id": bench, "place": i}), "", "%s sits" % name)
	visitor().wait = 0.05
	t.ok(until(func(): return visitor().doing != "grilling", 1.0), "done")
	t.eq(visitor().doing, "to_eat", "off to the car with it")
	t.ok(until(func(): return visitor().doing == "eating", 30.0), "eats it there")
	t.eq(visitor().carries, Traffic.GRILLED, "")


# Someone who was already about before there was any cooking, or joined like that, has no grill and carries on as ever.
func test_a_visitor_with_no_grill_state(t):
	rest_stop()
	land.traffic.grill_odds = 0.0
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "sitting", 40.0), "")
	visitor().erase("grill")
	drive(1.0)
	t.eq(land.traffic.packed().grills.size(), 0, "nobody cooking")
	t.ok(until(func(): return land.traffic.shoppers.is_empty(), 150.0), "and gone")


# Every PC draws the cook working tongs, and only a barbecue with a cook smokes and sizzles.
func test_the_cook_is_drawn_and_the_smoke_follows_them(t):
	var bbq := rest_stop()
	var highway := Highway.new()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "sitting" or visitor().get("doing", "") == "grilling", 60.0), "")
	highway.hear(land.traffic.packed())
	highway.step(0.1, 0.0)
	var person: Person = highway._shoppers[visitor().id].person
	t.eq(person._work, "tongs", "working the tongs")
	t.eq(highway.grilling(), [bbq], "")
	t.eq(Builds.cooked_on(land.state, highway.grilling()), [bbq], "smoke and sizzle")
	t.eq(Builds.cooked_on(land.state, [bbq + 999]), [], "not for a barbecue that isn't there")
	visitor().wait = 0.05
	t.ok(until(func(): return visitor().doing != "grilling", 1.0), "")
	highway.hear(land.traffic.packed())
	highway.step(0.1, 0.0)
	t.eq(person._work, "", "tongs down")
	t.eq(person._holding, Traffic.GRILLED, "a plate in hand")
	t.eq(highway.grilling(), [], "")
	t.eq(Builds.cooked_on(land.state, highway.grilling()), [], "no smoke with nobody cooking")
	# Someone sitting right by it doesn't make it smoke any more.
	t.ok(until(func(): return visitor().doing == "sitting", 20.0), "")
	highway.hear(land.traffic.packed())
	t.eq(Builds.cooked_on(land.state, highway.grilling()), [], "sitting near isn't cooking")
	# News from before there was any cooking has no grills.
	highway.hear({"vehicles": PackedFloat32Array(), "people": land.traffic.packed().people})
	t.eq(highway.grilling(), [], "")
	highway.free()


func test_tongs_go_up_and_down(t):
	var low := Moves.swinging("tongs", 0.0)
	var high := Moves.swinging("tongs", 0.5)
	t.ok(absf(low.at.y - high.at.y) > 0.04, "the hand goes up and down")
	t.ok(PersonLook.tool("tongs") != null, "something to hold")
	t.ok(PersonLook.handful(Traffic.GRILLED, 1) != null, "and a plate")
