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


# A sign with the REST AREA board up, a bench and a fire, after dark, and a barbecue nearby. Gives the barbecue's id.
func rest_stop(with_bbq := true, bbq_at := Vector2i(25, 5), turn := 0) -> int:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 20.0
	var sign := build(SAM, "sign", Vector2i(20, 1))
	land.request(SAM, "rest_board", {"id": sign, "is_up": true})
	build(SAM, "bench", Vector2i(22, 6))
	build(SAM, "campfire", Vector2i(22, 8))
	land.traffic.grill_odds = 1.0
	land.traffic.step(1.1)
	return build(SAM, "bbq", bbq_at, turn) if with_bbq else 0


func resting() -> Dictionary:
	var car := land.traffic.add(true, "car")
	car.rests = true
	return car


func visitor(i := 0) -> Dictionary:
	return land.traffic.shoppers[i] if land.traffic.shoppers.size() > i else {}


func test_how_likely_they_are_to_cook(t):
	t.eq(Traffic.grill_chance(12.5), Traffic.GRILLS_AT_MEALS, "about half at lunch")
	t.eq(Traffic.grill_chance(18.0), Traffic.GRILLS_AT_MEALS, "and at tea")
	t.eq(Traffic.grill_chance(20.0), Traffic.GRILLS_BETWEEN, "fewer otherwise")
	t.ok(Traffic.GRILLS_AT_MEALS > Traffic.GRILLS_BETWEEN, "")
	for hour in [Traffic.GRILLS_TO, 23.5, 27.0, 3.0, Traffic.GRILLS_FROM - 0.1]:
		t.eq(Traffic.grill_chance(hour), 0.0, "none in the night, at %s" % hour)
	t.eq(Traffic.grill_chance(Traffic.GRILLS_FROM), Traffic.GRILLS_AT_MEALS, "breakfast")


func test_nobody_cooks_in_the_night_or_the_rain(t):
	rest_stop()
	land.state.hour = 22.5
	resting()
	t.ok(not until(func(): return visitor().get("doing", "") in Traffic.GRILL_DOINGS, 30.0), "not at night")
	t.eq(visitor().get("doing", ""), "sitting", "they just sit")
	rest_stop()
	land.state.forced_weather = {"day": land.state.day, "what": "rain", "from": 0.0}
	resting()
	t.ok(not until(func(): return visitor().get("doing", "") in Traffic.GRILL_DOINGS, 30.0), "not in the rain")


func test_where_the_cook_stands(t):
	var bbq := {"what": "bbq", "cell": Vector2i(25, 5), "turn": 0, "left": 0}
	var spot := Traffic.grill_spot(bbq)
	t.ok(spot.y < 5.0 and is_equal_approx(spot.x, 25.5), "out of its front, off the tile: %s" % spot)
	t.near(spot.distance_to(Vector2(25.5, 5.5)), Things.BUILDS.bbq.foot.y / 2.0 + Traffic.STANDS_OFF, "as far out as one off the tiles")
	t.ok(Traffic.grill_spot(bbq, 1).x > 26.0 or Traffic.grill_spot(bbq, 1).x < 25.0, "an end is off the tile too")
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
	first.wait = 1e9
	resting()
	var waited := false
	var most := 0
	# Long enough for the second car's drive in from past the end of the land, which is further now it's bigger.
	for i in int(40.0 / 0.05):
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


# Someone in the shape visitors had before there was any cooking, with no grill at all, carries on as ever.
func test_a_visitor_with_no_grill_state(t):
	rest_stop()
	land.traffic.grill_odds = 0.0
	var car := resting()
	t.ok(until(func(): return car.doing == Traffic.PARKED, 40.0), "parked")
	land.traffic.shoppers.clear()
	var bench: int = land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "bench")[0]
	var seat: Dictionary = Rest.seats(land.state).filter(func(one): return one.id == bench)[0]
	land.traffic.shoppers.append({"id": car.id, "at": seat.front, "facing": 0.0, "way": [], "doing": "to_seat", "item": "", "many": 2,
		"from": 0, "wait": 0.0, "carries": "", "rests": true, "seat": seat, "sat": 0.0, "rung": false})
	t.ok(until(func(): return visitor().doing == "sitting", 2.0), "sits down")
	t.eq(land.traffic.packed().grills.size(), 0, "nobody cooking")
	t.ok(until(func(): return land.traffic.shoppers.is_empty(), 150.0), "and gone")


# A waiter whose barbecue is taken down goes to sit with nothing.
func test_a_waiter_and_it_goes(t):
	var bbq := rest_stop()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "the first cooks")
	visitor().wait = 1e9
	resting()
	t.ok(until(func(): return visitor(1).get("doing", "") in ["to_grill_wait", "grill_wait"], 40.0), "the second waits")
	land._spots[SAM] = Plot.middle_of(land.state.builds[bbq]) + Vector2(0.0, 1.5)
	t.eq(land.request(SAM, "take_down", {"id": bbq}), "", "")
	drive(0.1)
	for i in 2:
		t.ok(visitor(i).doing in ["to_seat", "sitting", "back"], "both leave it: %s" % visitor(i).doing)
		t.eq([visitor(i).carries, visitor(i).get("grill", 0)], ["", 0], "with nothing")


# Something built across the way there: they go and sit instead, and don't keep the barbecue.
func test_the_way_there_is_blocked(t):
	rest_stop()
	# A second after the way's blocked, so not still stretching at the door.
	land.traffic.lively = false
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "to_grill" and visitor().way.size() > 1 and Vector2i(visitor().at.floor()) != visitor().way[0], 30.0), "on the way")
	var one := visitor()
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": one.way[0], "turn": 0, "left": 0, "by": SAM, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	drive(1.0)
	t.ok(one.doing in ["to_seat", "sitting"], "off to sit: %s" % one.doing)
	t.eq([one.get("grill", 0), one.has("grill_side")], [0, false], "the barbecue's let go")


# Something in front of it, such as a bench facing it: they cook from the back instead, never an end.
func test_the_front_is_blocked(t):
	var bbq := rest_stop()
	var crate := build(SAM, "crate", Vector2i(25, 4))
	t.ok(crate != 0, "something on the tile in front")
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "still cooking")
	var middle := Plot.middle_of(land.state.builds[bbq])
	t.ok(visitor().at.distance_to(Traffic.grill_spot(land.state.builds[bbq], 2)) < 0.01, "at its back: %s" % visitor().at)
	on_a_long_side(t, visitor(), land.state.builds[bbq], "the back")
	t.ok(absf(angle_difference(visitor().facing, (middle - visitor().at).angle())) < 0.01, "facing it")
	t.eq(Array(land.traffic.packed().grills), [float(visitor().id), float(bbq)], "and it smokes")


# Both long sides blocked: nobody cooks from an end. They go and sit instead.
func test_both_long_sides_blocked(t):
	var bbq := rest_stop()
	t.ok(build(SAM, "crate", Vector2i(25, 4)) != 0 and build(SAM, "crate", Vector2i(25, 6)) != 0, "crates front and back")
	resting()
	t.ok(not until(func(): return visitor().get("doing", "") == "grilling", 30.0), "nobody cooks")
	t.ok(visitor().get("doing", "") in ["to_seat", "sitting"], "they sit instead: %s" % visitor().get("doing", ""))
	t.eq(visitor().get("grill", 0), 0, "the barbecue's not theirs")
	t.ok(land.state.builds.has(bbq), "")


# Standing square on to one of its long sides, the right way out from it, facing its middle.
func on_a_long_side(t, one: Dictionary, bbq: Dictionary, label: String) -> void:
	var middle := Plot.middle_of(bbq)
	var front := Vector2.UP.rotated(Plot.angle_of(bbq))
	var out: Vector2 = one.at - middle
	t.near(absf(out.dot(front)), Things.BUILDS.bbq.foot.y / 2.0 + Traffic.STANDS_OFF, "%s: out from a long side, %s from %s" % [label, one.at, middle])
	t.near(out.dot(front.orthogonal()), 0.0, "%s: square on to it, not at an end" % label)
	t.ok(absf(angle_difference(one.facing, (middle - one.at).angle())) < 0.01, "%s: facing it" % label)


# Lined up with the tiles, whichever way it's turned, they cook from its front: the long side by the hotplate.
func test_cooks_at_the_front_at_every_turn(t):
	for turn in 4:
		var bbq := rest_stop(true, Vector2i(25, 5), turn)
		t.ok(bbq != 0, "built turned %d" % turn)
		resting()
		t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking at turn %d" % turn)
		var build: Dictionary = land.state.builds[bbq]
		t.ok(visitor().at.distance_to(Traffic.grill_spot(build, 0)) < 0.01, "turn %d: at its front, %s" % [turn, visitor().at])
		on_a_long_side(t, visitor(), build, "turn %d" % turn)


# One put down off the tiles, finished, at this spot and angle. Gives its id.
func free_bbq(at: Vector2, angle: int) -> int:
	give(SAM, Things.BUILDS.bbq.cost)
	land._spots[SAM] = Vector2(24.5, 7.5)
	if land.request(SAM, "place", {"what": "bbq", "cell": Vector2i(at.floor()), "turn": 0, "at": at, "angle": angle}) != "":
		return 0
	var bbq: int = land.state.next_id - 1
	for i in Things.BUILDS.bbq.hits:
		land._time += 1.0
		land.request(SAM, "hammer", {"id": bbq})
	return bbq


func wall(one: Vector2i, other: Vector2i) -> void:
	land.change({"do": "piece", "at": Edges.between(one, other), "piece": {"what": "stone_wall", "drew": SAM, "built": SAM}})


# A wall between them and the hotplate: nobody reaches across it or steps through it. They use the back.
func test_a_wall_in_front(t):
	# Lined up with the tiles, a wall along its front.
	var bbq := rest_stop()
	wall(Vector2i(25, 4), Vector2i(25, 5))
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking")
	t.ok(visitor().at.distance_to(Traffic.grill_spot(land.state.builds[bbq], 2)) < 0.01, "from the back: %s" % visitor().at)
	# Off the tiles and over the tile in front, so they'd step up to it from the next one, with a wall between.
	rest_stop(false)
	bbq = free_bbq(Vector2(25.5, 5.9), 0)
	t.ok(bbq != 0, "placed")
	wall(Vector2i(25, 4), Vector2i(25, 5))
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking")
	t.ok(visitor().at.distance_to(Traffic.grill_spot(land.state.builds[bbq], 2)) < 0.01, "off the tiles, from the back: %s" % visitor().at)


# Put down off the tiles at all sorts of angles and spots, so they'd step up from a tile beside where they stand: a wall
# between that tile and the spot, or round the corner between them, and they don't step up from there.
func test_no_stepping_up_through_a_wall(t):
	rest_stop(false)
	var id: int = land.state.next_id
	var checked := 0
	var through := []
	for angle in range(0, 360, 15):
		for x in [25.2, 25.5, 25.8]:
			for y in [5.2, 5.5, 5.8]:
				land.change({"do": "build", "id": id, "build": {"what": "bbq", "cell": Vector2i(25, 5), "turn": 0, "at": Vector2(x, y), "angle": angle, "left": 0, "by": SAM}})
				for side in Traffic.GRILL_SIDES:
					var spot := Traffic.grill_spot(land.state.builds[id], side)
					var cell := Vector2i(spot.floor())
					for one in land.traffic._grill_goals(id, side):
						if one == cell:
							continue
						var walls := [Edges.between(one, cell)] if one.x == cell.x or one.y == cell.y else []
						for corner in ([] if not walls.is_empty() else [Vector2i(cell.x, one.y), Vector2i(one.x, cell.y)]):
							walls.append_array([Edges.between(one, corner), Edges.between(corner, cell)])
						for edge in walls:
							land.change({"do": "piece", "at": edge, "piece": {"what": "stone_wall", "drew": SAM, "built": SAM}})
							# Only where the wall leaves the spot itself free, or it's the spot that's ruled out.
							if Walking.is_free(spot, land.in_the_way()):
								checked += 1
								if land.traffic._grill_goals(id, side).has(one):
									through.append([Vector2(x, y), angle, side, one, edge])
							land.change({"do": "piece", "at": edge, "piece": null})
	t.ok(checked >= 20, "plenty of walls that leave the spot free: %d" % checked)
	t.eq(through, [], "never a step up through a wall")


# Stepping up to it when it's moved: off to sit, with nothing to eat.
func test_moved_while_stepping_up(t):
	rest_stop(false)
	var bbq := free_bbq(Vector2(25.5, 5.9), 0)
	resting()
	var spot := Traffic.grill_spot(land.state.builds[bbq], 0)
	t.ok(until(func(): return visitor().get("doing", "") == "to_grill" and visitor().way.is_empty() and visitor().at.distance_to(spot) > 0.05, 60.0), "stepping up")
	land._spots[SAM] = Vector2(25.5, 7.8)
	t.eq(land.request(SAM, "move", {"id": bbq, "cell": Vector2i(28, 5), "turn": 0}), "", "moved")
	drive(0.1)
	t.ok(visitor().doing in ["to_seat", "sitting"], "off to sit: %s" % visitor().doing)
	t.eq([visitor().carries, visitor().get("grill", 0)], ["", 0], "with nothing to eat")


# Put down anywhere, at any angle, they still cook from the front, even when the barbecue's over the tile in front of it.
func test_cooks_at_the_front_off_the_tiles(t):
	for placed in [[Vector2(25.5, 5.9), 0], [Vector2(25.1, 5.5), 90], [Vector2(25.5, 5.1), 180], [Vector2(25.9, 5.5), 270], [Vector2(25.4, 5.6), 30], [Vector2(25.6, 5.4), 225]]:
		rest_stop(false)
		give(SAM, Things.BUILDS.bbq.cost)
		land._spots[SAM] = Vector2(24.5, 7.5)
		t.eq(land.request(SAM, "place", {"what": "bbq", "cell": Vector2i(placed[0].floor()), "turn": 0, "at": placed[0], "angle": placed[1]}), "", "placed at %s" % [placed])
		var bbq: int = land.state.next_id - 1
		for i in Things.BUILDS.bbq.hits:
			land._time += 1.0
			land.request(SAM, "hammer", {"id": bbq})
		resting()
		t.ok(until(func(): return visitor().get("doing", "") == "grilling", 60.0), "cooking at %s" % [placed])
		var build: Dictionary = land.state.builds[bbq]
		t.ok(visitor().at.distance_to(Traffic.grill_spot(build, 0)) < 0.01, "%s: at its front, %s" % [placed, visitor().at])
		on_a_long_side(t, visitor(), build, str(placed))


# Every PC draws the cook working tongs, and only a barbecue with a cook smokes and sizzles.
func test_the_cook_is_drawn_and_the_smoke_follows_them(t):
	var bbq := rest_stop()
	var highway := Highway.new()
	resting()
	t.ok(until(func(): return visitor().get("doing", "") == "sitting" or visitor().get("doing", "") == "grilling", 60.0), "")
	PersonLook.body(highway.look_of(visitor().id))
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
	t.ok(person.eats, "a visitor eats what they sit down with")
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


# The cooking reads from any side: the tongs go well up over the shoulder and flip to point up, and back down to the plate.
func test_the_tongs_show(t):
	var down := Moves.swinging("tongs", 0.0)
	var up := Moves.swinging("tongs", 0.4)
	t.ok(up.at.y - down.at.y > 0.12, "a lift: %.2f" % (up.at.y - down.at.y))
	t.ok(down.along.y < -0.5 and up.along.y > 0.2, "the wrist flips")
	var long: float = PersonLook.TOOLS.tongs * 0.58
	t.ok(long >= 0.44 and long <= 0.5, "tongs-sized, not a sword: %.2f" % long)
	# Shoulders are about 0.8 up in Moves, and the top of the head about 1.15.
	for i in 20:
		var pose := Moves.swinging("tongs", i / 20.0)
		t.ok(pose.at.y <= 0.8 and pose.at.y + long * (pose.along as Vector3).normalized().y < 1.05, "never above the head at %d" % i)


# Sitting down with something to eat, the plate stays on their lap, and now and then a bite goes to the mouth. The same for
# counter food.
func test_eating_at_a_seat_shows(t):
	for food in [Traffic.GRILLED, Dishes.ALL[0]]:
		var one := Person.new()
		one.wear(Looks.clean({}))
		one.eats = true
		one.carry(food, 1)
		one.sit(0.45)
		var lowest := 99.0
		var highest := -99.0
		for i in int(Person.BITES_EVERY * 2.0 * 30.0):
			one.stand_at(Vector2(3.0, 3.0), 0.0, 1.0 / 30.0)
			var hand: float = one._pose.at.y
			lowest = minf(lowest, hand)
			highest = maxf(highest, hand)
		t.ok(one._held.visible, "%s shows on the lap" % food)
		t.eq(one._held.position, Person.LAP, "on the lap")
		t.ok(highest - lowest > 0.2, "%s: a bite now and then, the hand goes up %.2f" % [food, highest - lowest])
		one.carry("", 1)
		one.stand_at(Vector2(3.0, 3.0), 0.0, 1.0 / 30.0)
		t.ok(not one._held.visible or one._held.mesh == null, "nothing once it's eaten")
		one.sit(-1.0)
		one.carry("wood", 4)
		one.stand_at(Vector2(3.0, 3.0), 0.0, 1.0 / 30.0)
		t.eq(one._held.position.z, Person.IN_HAND.z, "standing, it's in their hands as ever")
		one.free()
	var sitting := Person.new()
	sitting.wear(Looks.clean({}))
	sitting.carry("wood", 4)
	sitting.sit(0.45)
	sitting.stand_at(Vector2(3.0, 3.0), 0.0, 1.0 / 30.0)
	t.ok(not sitting._held.visible, "goods are put away to sit, as ever")
	sitting.free()
	# One of us sitting down with a plate for a customer doesn't eat it.
	var server := Person.new()
	server.wear(Looks.clean({}))
	server.carry(Dishes.ALL[0], 1)
	server.sit(0.45)
	server.stand_at(Vector2(3.0, 3.0), 0.0, 1.0 / 30.0)
	t.ok(not server._held.visible, "a plate for a customer is put away to sit, as ever")
	server.free()


# What the cook does over a while, a beat at a time, 0.05 s apart.
func cook_for(seed: int, seconds: float, step := 0.05) -> Array:
	var cooking := Cooking.new(seed)
	var out := []
	for i in int(seconds / step):
		cooking.step(step)
		out.append(cooking.beat)
	return out


# What they did, one after the other, each once however long it went on, leaving off the last, which may be cut short.
func in_order(beats: Array) -> Array:
	var out := []
	for beat in beats:
		if out.is_empty() or out[-1] != beat:
			out.append(beat)
	return out.slice(0, -1)


# The tongs aren't going all the time: turns, now and then a flip, and in between standing to watch or look about.
func test_the_cook_takes_their_time(t):
	var beats := cook_for(3, 180.0)
	for beat in ["turn", "flip", "watch", "look"]:
		t.ok(beat in beats, "does some %s" % beat)
	var moving := beats.filter(func(beat): return beat in ["turn", "flip"]).size() / float(beats.size())
	t.ok(moving > 0.3 and moving < 0.7, "the tongs go about half the time: %.2f" % moving)
	# Never long at it without a break, and a break is a real one.
	var runs := {"moving": [], "still": []}
	var run := 0
	for i in beats.size():
		run += 1
		var is_moving: bool = beats[i] in ["turn", "flip"]
		if i == beats.size() - 1 or (beats[i + 1] in ["turn", "flip"]) != is_moving:
			runs["moving" if is_moving else "still"].append(run * 0.05)
			run = 0
	var longest: float = runs.moving.max()
	t.ok(longest <= Cooking.TURNS.y * Cooking.TURN_PACE.y + Cooking.FLIP_PACE + 0.1, "no endless turning: %.1f s" % longest)
	t.ok(runs.still.slice(0, -1).all(func(s): return s >= Cooking.WATCHES.x - 0.1), "a pause is a pause")
	# Not on a beat you could set a clock by.
	var gaps := {}
	for s in runs.still:
		gaps[snappedf(s, 0.2)] = true
	t.ok(gaps.size() >= 4, "pauses of all lengths: %s" % [gaps.keys()])
	t.eq(cook_for(3, 30.0), cook_for(3, 30.0), "every PC sees the same cook do the same")
	t.eq(in_order(cook_for(3, 60.0, 0.016)), in_order(cook_for(3, 60.0, 0.05)), "whatever the frame rate")
	t.ok(cook_for(3, 30.0) != cook_for(4, 30.0), "but two cooks don't move together")
	t.eq(cook_for(3, 1.0)[0], "turn", "straight into turning the food when they get there")


# A flip is quick and stays below the head, and between turns the tongs stay in hand over the hotplate.
func test_flipping_and_standing(t):
	var long: float = PersonLook.TOOLS.tongs * 0.58
	for i in 20:
		var pose := Moves.swinging("flip", i / 20.0)
		t.ok(pose.at.y <= 0.8 and pose.at.y + long * (pose.along as Vector3).normalized().y < 1.05, "never above the head at %d" % i)
	var down := Moves.swinging("flip", 0.0)
	var flick := Moves.swinging("flip", 0.45)
	t.ok(flick.at.y - down.at.y > 0.06 and (flick.along as Vector3).normalized().y > 0.0, "a flick up")
	for beat in Moves.TONGS_HELD:
		var held: Dictionary = Moves.TONGS_HELD[beat]
		t.ok(held.at.z > 0.1 and held.along.y < 0.0, "%s: tongs out front, pointing down" % beat)
	var person := Person.new()
	person.wear(Looks.clean({"name": "Cook", "gender": "female"}))
	person.cook(9)
	t.ok(person._cooking != null and person._work == "tongs", "cooking")
	t.ok(person._tool.mesh != null, "tongs in hand")
	var looked := 0.0
	for i in 400:
		person.stand_at(Vector2(3.0, 3.0), 0.0, 0.05)
		t.ok(person._tool.mesh != null, "tongs still in hand at %d (%s)" % [i, person._cooking.beat])
		looked = maxf(looked, absf(person._pose.look))
	t.ok(looked > 0.3, "they look about: %.2f" % looked)
	person.work("")
	t.eq(person._cooking, null, "done cooking")
	t.ok(person._tool.mesh == null, "tongs put away")
	person.free()
