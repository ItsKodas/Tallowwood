extends "res://tests/helper.gd"

# What Lorna and Bert sell, and what a town thing counts for at the stop: the same as what it looks like, after what friends
# made, and only once.


# A town thing, set down at a cell as if from the hotbar: finished, and nobody's.
func put_town(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": ""}})
	return id


# Something a friend made.
func made(what: String, cell: Vector2i, by: String) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": by}})
	return id


func gone(id: int) -> void:
	land.change({"do": "build", "id": id, "build": null})


# A park bench on bare ground, open, and where its first seat is.
func bench_seat(cell := Vector2i(22, 6)) -> Vector2:
	start([SAM, JO])
	clear_land()
	land.state.is_closed = false
	var bench := made("bench", cell, SAM)
	return seat_of(bench)


func seat_of(id: int) -> Vector2:
	for seat in Rest.seats(land.state, true):
		if seat.id == id:
			return seat.at
	return Vector2.INF


func town_ids(at: Vector2, hour: float) -> Array:
	return Rest.around(land.state, at, hour).filter(func(one): return TownStock.is_town_build(land.state.builds.get(one.id, {}).get("what", "")))


func test_town_things_can_never_be_sold(t):
	for item in TownStock.ALL:
		t.ok(not item in Things.GOODS, item)
		t.ok(not Things.ITEMS[item].has("price") and not Things.ITEMS[item].has("on_sign"), item)
		t.eq(Things.ITEMS[item].tags, ["Town"])
		t.ok(item in Things.STORABLE, item)
		t.eq(Things.BUILDS[item].item, item)


func test_thirty_finds_and_eight_ordinary(t):
	t.eq(TownStock.FINDS.size(), 30)
	t.eq(TownStock.FINDS.slice(12, 20), ["find_phone_box", "find_truck_grille", "find_wagon_wheel", "find_delivery_bike",
		"find_oil_rack", "find_water_bag", "find_thermos", "find_school_bell"])
	t.eq(TownStock.FINDS.slice(20), ["find_roo_sign", "find_hand_pump", "find_traffic_light", "find_post_box",
		"find_crossing_sign", "find_lunch_tin", "find_fruit_crate", "find_suitcase", "find_tin_truck", "find_typewriter"])
	t.eq(TownStock.ORDINARY, ["old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap",
		"old_cordial_bottle", "old_fishing_reel", "old_picture_frame"])
	t.eq(TownStock.FINDS.filter(func(item): return TownStock.is_big(item)).size(), 14)
	for item in TownStock.FINDS + TownStock.ORDINARY:
		t.ok(TownStock.ABOUT[item].line != "", item)
	for item in TownStock.FINDS.slice(20) + TownStock.ORDINARY.slice(3):
		t.eq(Things.BUILDS[item].about, TownStock.ABOUT[item].line, item)
		for field in ["counts_as", "seats", "lit"]:
			t.ok(not Things.BUILDS[item].has(field), "%s has no %s" % [item, field])
	t.eq(TownStock.a("find_hand_pump"), "a hand pump")
	t.eq(TownStock.a("old_hubcap"), "an old hubcap")
	t.eq(TownStock.price("find_traffic_light"), 90)
	t.eq(TownStock.a("find_bowser"), "an old bowser")
	t.eq(TownStock.the("neon_star"), "the neon star")
	t.eq(TownStock.a("find_oil_rack"), "an oil-tin rack")
	t.eq(TownStock.a("find_thermos"), "an old thermos", "a name ending in s isn't plural unless it's listed")
	t.eq(Things.BUILDS.find_school_bell.about, "For show. It doesn't ring for service.")
	t.eq(TownStock.price("find_phone_box"), 120)


func test_the_eight_new_finds(t):
	# Name, price, big, size and foot, from the plan's table. None counts near a seat or seats anyone.
	var table := {
		"find_phone_box": ["Old phone box", 120, true, Vector2i(1, 1), Vector2(0.8, 0.8)],
		"find_truck_grille": ["Old truck grille", 80, true, Vector2i(2, 1), Vector2(1.9, 0.3)],
		"find_wagon_wheel": ["Wagon wheel", 60, true, Vector2i(1, 1), Vector2(0.9, 0.3)],
		"find_delivery_bike": ["Delivery bike", 70, true, Vector2i(2, 1), Vector2(1.7, 0.5)],
		"find_oil_rack": ["Oil-tin rack", 50, false, Vector2i(1, 1), Vector2(0.5, 0.3)],
		"find_water_bag": ["Canvas water bag", 25, false, Vector2i(1, 1), Vector2(0.3, 0.2)],
		"find_thermos": ["Old thermos", 25, false, Vector2i(1, 1), Vector2(0.2, 0.2)],
		"find_school_bell": ["School bell", 40, false, Vector2i(1, 1), Vector2(0.24, 0.24)],
	}
	for item in table:
		var kind: Dictionary = Things.BUILDS[item]
		t.eq([Things.ITEMS[item].name, TownStock.price(item), TownStock.is_big(item), kind.size, kind.foot], table[item], item)
		t.ok(not kind.has("counts_as") and not kind.has("seats"), item)
		t.eq(item in Tops.RIDERS, not TownStock.is_big(item), item)
	t.eq(TownStock.ABOUT.find_truck_grille.line, "Off a cattle truck that did the coast run for thirty years.")
	t.eq(TownStock.ABOUT.find_school_bell.line, "Rang the kids in at a one-teacher school up the range.")
	t.eq(TownStock.FINDS.filter(func(item): return TownStock.is_big(item)).size(), 14, "fourteen big finds")


func test_every_town_item_is_described_once(t):
	var all: Array = TownStock.ALL
	t.eq(all.size(), 56)
	var keys: Array = TownStock.ABOUT.keys()
	keys.sort()
	var sorted := all.duplicate()
	sorted.sort()
	t.eq(keys, sorted, "ABOUT has each, and nothing else")
	t.eq(TownStock.LORNAS, Town.LORNAS_SHOWS, "Lorna shows what she sells, in order")
	t.eq(Things.FROM_TOWN, all, "Things has the same, in the same order")
	for item in all:
		t.ok(TownStock.is_town(item), item)
		t.eq(TownStock.price(item) > 0, not item in TownStock.GIVEN, "only what's given away has no price: %s" % item)
		var shop := "" if item in TownStock.GIVEN else "lornas" if item in TownStock.LORNAS else "rays" if item in TownStock.RAYS else "cols" if item in TownStock.COLS else "dots" if item in TownStock.DOTS else "berts"
		t.eq(TownStock.shop_of(item), shop, item)
		t.eq(TownStock.is_find(item), item in TownStock.FINDS, item)
		t.eq(Things.ITEMS[item].get("stack"), 1, item)
		var kind: Dictionary = Things.BUILDS[item]
		t.eq(kind.in, "Town", item)
		t.eq(kind.name, Things.ITEMS[item].name, item)
		# At home, Christmas things say what they're for instead.
		if TownStock.ABOUT[item].line != "" and item != "find_school_bell" and not item in TownStock.CHRISTMAS + TownStock.GIVEN:
			t.eq(kind.about, TownStock.ABOUT[item].line, item)
		t.eq(kind.cost, {}, item)
		for field in ["name", "hits", "size", "about"]:
			t.ok(kind.has(field), "%s has %s" % [item, field])
		t.eq(kind.size, Vector2i(2, 2) if item == Christmas.TREE else Vector2i(2, 1) if item in ["find_bowser", "find_enamel_sign", "find_mile_post", "find_bus_bench", "find_truck_grille", "find_delivery_bike", "board_welcome", "board_drive_safe", "board_roos", "bunting", "canvas_awning"] else Vector2i(1, 1), item)
		t.ok(not kind.has("counts_as") or kind.counts_as in ["string_lights", "lantern", "planter", "flowers"], item)
		t.ok(not (kind.has("counts_as") and kind.has("seats")), "%s is a seat or counts, not both" % item)
		# Small things ride on tables and ledges, as the radio does. A seat stays on the ground, and what's hung on a wall is on neither.
		var is_small := not TownStock.is_big(item) and not Hung.is_hung(item)
		t.eq(item in Tops.RIDERS, is_small and not kind.has("seats"), item)
		if is_small:
			t.ok(kind.has("foot"), "%s goes anywhere" % item)
	t.eq(TownStock.a("board_welcome"), "a WELCOME board")
	t.eq(TownStock.the("neon_open"), "the neon OPEN sign")
	t.eq(TownStock.a("find_enamel_sign"), "an enamel SERVICE sign")
	t.ok(not TownStock.is_town("wireless"))
	t.eq(TownStock.shop_of("wireless"), "rays", "phone stock gives the shop that sells it")
	for category in Things.CATEGORIES:
		t.ok(Things.builds_in(category).all(func(what): return not TownStock.is_town_build(what)), category)
	t.ok(not "Town" in Things.CATEGORIES, "build mode never lists town things")


func test_the_shops_displays_are_two_by_one(t):
	for what in ["town_table", "town_shelf", "town_floor"]:
		var kind: Dictionary = Things.BUILDS[what]
		t.eq([kind.in, kind.size, kind.has("item")], ["Town", Town.DISPLAY, false], what)
		t.ok(not TownStock.is_town(what), "%s isn't for sale" % what)


func test_a_town_thing_counts_as_what_it_looks_like(t):
	# A bench and a neon star beside it, at night: the star counts as string_lights.
	var seat := bench_seat()
	var star := put_town("neon_star", Vector2i(25, 6))
	t.eq(Rest.town_counts(land.state, seat, 21.0).kind, "string_lights")
	t.eq(Rest.town_counts(land.state, seat, 21.0).id, star)
	t.near(Rest.town_counts(land.state, seat, 21.0).worth, 0.6)
	var around := Rest.around(land.state, seat, 21.0)
	t.eq(around.map(func(one): return [one.kind, one.id]), [["string_lights", star]], "and that's what's around")
	t.eq(Rest.town_counts(land.state, seat, 12.0), {}, "unlit by day, it counts for nothing")
	t.near(Rest.score(land.state, seat, 12.0), 0.0)


func test_only_the_best_town_thing_counts(t):
	# A bench at night with a drum planter and a neon star within reach: only one counts, the one worth more at night (the
	# star, 0.6 to the planter's 0.1), though the planter's nearer. Its score equals the score with that one alone.
	var seat := bench_seat()
	var planter := put_town("find_drum_planter", Vector2i(24, 6))
	var star := put_town("neon_star", Vector2i(26, 6))
	t.ok(Plot.far_from(seat, Plot.area(land.state.builds[planter])) < Plot.far_from(seat, Plot.area(land.state.builds[star])), "the planter's nearer")
	t.ok(Rest.WORTH.string_lights[1] > Rest.WORTH.planter[1], "the star's worth more at night")
	t.eq(Rest.town_counts(land.state, seat, 21.0).id, star, "the one worth more")
	t.eq(town_ids(seat, 21.0).size(), 1, "only one counts")
	var both := Rest.score(land.state, seat, 21.0)
	gone(planter)
	t.near(both, Rest.score(land.state, seat, 21.0), "the same as the star alone")


func test_on_a_tie_the_nearer_counts(t):
	# A kero lamp and a neon star are worth the same at night (0.6 each): the nearer one counts, whichever it is.
	var seat := bench_seat()
	var lamp := put_town("find_kero_lamp", Vector2i(24, 6))
	var star := put_town("neon_star", Vector2i(26, 6))
	t.eq(Rest.town_counts(land.state, seat, 21.0).id, lamp, "the lamp's nearer")
	t.eq(town_ids(seat, 21.0).size(), 1, "only one counts")
	gone(lamp)
	gone(star)
	star = put_town("neon_star", Vector2i(24, 6))
	put_town("find_kero_lamp", Vector2i(26, 6))
	t.eq(Rest.town_counts(land.state, seat, 21.0).id, star, "now the star is")


func test_by_day_the_planter_beats_a_nearer_lamp(t):
	# Kero lamp nearer the seat than the drum planter, at noon: the planter counts.
	var seat := bench_seat()
	put_town("find_kero_lamp", Vector2i(24, 6))
	var planter := put_town("find_drum_planter", Vector2i(26, 6))
	var counts := Rest.town_counts(land.state, seat, 12.0)
	t.eq([counts.kind, counts.id], ["planter", planter])
	t.near(Rest.score(land.state, seat, 12.0), 0.6)


func test_a_friends_flowers_come_first(t):
	# JO's flower box, JO's string lights and lantern, and a drum planter near one bench, at night (a good spot from JO's
	# things alone): the planter doesn't count, and the praise line names JO.
	var seat := bench_seat()
	made("planter", Vector2i(24, 7), JO)
	made("lantern", Vector2i(20, 7), JO)
	var a: int = land.state.next_id
	land.change({"do": "build", "id": a, "build": Plot.anywhere(Strings.POST, Vector2(20.5, 4.5), 0).merged({"left": 0, "by": JO})})
	var b: int = land.state.next_id
	land.change({"do": "build", "id": b, "build": Plot.anywhere(Strings.POST, Vector2(24.5, 4.5), 0).merged({"left": 0, "by": JO})})
	land.change({"do": "string", "id": land.state.next_id, "string": {"what": "string_lights", "from": a, "to": b, "by": JO}})
	var alone := Rest.score(land.state, seat, 21.0)
	t.ok(alone >= Rest.GOOD, "a good spot from JO's things alone: %s" % alone)
	put_town("find_drum_planter", Vector2i(25, 6))
	t.eq(Rest.town_counts(land.state, seat, 21.0), {}, "JO's flowers are already here")
	t.eq(town_ids(seat, 21.0), [], "")
	t.near(Rest.score(land.state, seat, 21.0), alone, "")
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var said := {}
	for i in 40:
		said[Rest.remark(land.state, seat, 21.0, luck)] = true
	t.ok(said.keys().any(func(words): return "Jo" in words), "the praise names JO: %s" % [said.keys()])
	t.ok(said.keys().all(func(words): return "Jo" in words or SeatLines.PRAISE.values().any(func(lines): return lines.values().any(func(some): return words in some))), "%s" % [said.keys()])


func test_town_things_alone_never_make_a_good_spot(t):
	# On bare ground, every town build within reach of one town seat, day and night: below Rest.GOOD.
	start([SAM])
	clear_land()
	land.state.is_closed = false
	var bench := put_town("find_bus_bench", Vector2i(30, 10))
	# Five across in six rows above and below the bench, then either end of it, then fewer in the rows past those, as far out as
	# is still within reach of both seats.
	var cells := []
	for row in [6, 7, 8, 12, 13, 14]:
		for i in 5:
			cells.append(Vector2i(26 + i * 2, row))
	for row in [9, 10, 11]:
		cells.append_array([Vector2i(26, row), Vector2i(34, row)])
	for row in [5, 15]:
		cells.append_array([Vector2i(28, row), Vector2i(30, row), Vector2i(32, row), Vector2i(34, row)])
	for row in [4, 16]:
		cells.append_array([Vector2i(29, row), Vector2i(31, row)])
	for row in range(8, 13):
		cells.append(Vector2i(36, row))
	cells.append_array([Vector2i(28, 9), Vector2i(32, 9)])
	var i := 0
	for item in TownStock.ALL:
		if item == "find_bus_bench":
			continue
		put_town(item, cells[i])
		i += 1
	var seats := Rest.seats(land.state, true).filter(func(seat): return seat.id == bench)
	t.eq(seats.size(), 2, "the bus bench seats two")
	for seat in seats:
		for id in land.state.builds:
			t.ok(Plot.far_from(seat.at, Plot.area(land.state.builds[id])) <= Rest.WITHIN, "%s is within reach" % land.state.builds[id].what)
		for hour in [6.5, 12.0, 18.5, 21.0, 2.0]:
			t.ok(Rest.score(land.state, seat.at, hour) < Rest.GOOD, "at %s: %s" % [hour, Rest.score(land.state, seat.at, hour)])
			t.ok(Rest.score(land.state, seat.at, hour) > 0.0, "but something counts at %s" % hour)
			t.eq(town_ids(seat.at, hour).size(), 1, "only one at %s" % hour)


func test_boards_and_bowser_count_for_nothing(t):
	# Only a bowser and a WELCOME board near a seat: town_counts is empty.
	var seat := bench_seat()
	put_town("find_bowser", Vector2i(24, 6))
	put_town("board_welcome", Vector2i(22, 8))
	for hour in [12.0, 21.0]:
		t.eq(Rest.town_counts(land.state, seat, hour), {}, "at %s" % hour)
		t.near(Rest.score(land.state, seat, hour), 0.0)


func test_neon_open_counts_only_while_open(t):
	var seat := bench_seat()
	var sign := put_town("neon_open", Vector2i(25, 6))
	land.state.is_closed = false
	for hour in [21.0, 12.0]:
		var counts := Rest.town_counts(land.state, seat, hour)
		t.eq([counts.get("kind"), counts.get("id")], ["string_lights", sign], "open, at %s" % hour)
		t.near(counts.get("worth", 0.0), Rest.WORTH.string_lights[1 if hour > 19.0 else 0], "at %s" % hour)
	land.state.is_closed = true
	t.eq(Rest.town_counts(land.state, seat, 21.0), {}, "closed, at night")
	t.eq(Rest.town_counts(land.state, seat, 12.0), {}, "closed, by day")
	t.near(Rest.score(land.state, seat, 21.0), 0.0)
	# Another neon cares for the dark, not the door.
	var star := put_town("neon_star", Vector2i(24, 7))
	t.eq(Rest.town_counts(land.state, seat, 21.0).id, star, "the star's lit at night, closed or not")
	t.eq(Rest.town_counts(land.state, seat, 12.0), {}, "and not by day")


func test_town_things_cant_be_placed_or_planned(t):
	# SAM has plenty of money and every material first, so the only reason left to refuse is the town rule.
	start([SAM])
	clear_land()
	land.state.money = 10000
	give(SAM, {"wood": 20, "planks": 20, "stone": 20, "glass": 5})
	land.stand(SAM, Vector2(11.0, 8.6))
	var were: int = land.state.builds.size() + land.state.wanted.size()
	for what in ["find_bowser", "neon_star", "town_table"]:
		var args := {"what": what, "cell": Vector2i(10, 10), "turn": 0}
		var build := Homestead.where(what, args)
		t.ok(not build.is_empty(), "%s: the request is sound" % what)
		t.eq(Homestead.why_not_there(land.state, build, land.spots_here()), "", "%s: and there's room" % what)
	t.eq(land.request(SAM, "place", {"what": "find_bowser", "cell": Vector2i(10, 10), "turn": 0}), Homestead.NONSENSE)
	t.eq(land.request(SAM, "want", {"what": "neon_star", "cell": Vector2i(10, 10), "turn": 0}), Homestead.NONSENSE)
	t.eq(land.request(SAM, "place", {"what": "town_table", "cell": Vector2i(10, 10), "turn": 0}), Homestead.NONSENSE)
	t.eq(land.request(SAM, "want", {"what": "find_bowser", "cell": Vector2i(10, 10), "turn": 0}), Homestead.NONSENSE)
	t.eq(land.state.builds.size() + land.state.wanted.size(), were, "nothing's there")
	# The same request for something from the build menu goes through.
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": Vector2i(10, 10), "turn": 0}), "")


func test_setting_one_down_gives_no_credit(t):
	# SAM sets a neon star down from the hotbar: the build has by "", and Rest.remark beside it never names SAM.
	start([SAM, JO])
	clear_land()
	land.state.is_closed = false
	var bar := Bag.empty(Things.BAR)
	bar[0] = {"item": "neon_star", "count": 1}
	land.set_person(SAM, {"bar": bar})
	land.stand(SAM, Vector2(24.5, 4.8))
	t.eq(land.request(SAM, "set_down", {"slot": 0, "cell": Vector2i(24, 6), "turn": 0}), "")
	var star: int = land.state.next_id - 1
	t.eq([land.state.builds[star].what, land.state.builds[star].by, land.state.builds[star].left], ["neon_star", "", 0])
	t.eq(bar_count(SAM, "neon_star"), 0, "out of the hand")
	# Nobody's barbecue and flower box beside it: a good spot, with the star the best thing there.
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "bbq", "cell": Vector2i(20, 6), "turn": 0, "left": 0}})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "planter", "cell": Vector2i(22, 8), "turn": 0, "left": 0}})
	var at := Vector2(22.5, 6.5)
	t.ok(Rest.score(land.state, at, 21.0) >= Rest.GOOD, "a good spot")
	t.eq(Rest.around(land.state, at, 21.0)[0].id, star, "and the star's the best thing there")
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i in 40:
		t.ok(not "Sam" in Rest.remark(land.state, at, 21.0, luck), "never names SAM")
	# Even a town thing that says who put it there is never praised.
	land.set_build(star, {"by": SAM})
	for i in 40:
		var words := Rest.remark(land.state, at, 21.0, luck)
		t.ok(not "Sam" in words and not SeatLines.PRAISE.string_lights.values().any(func(some): return words in some), "not about the star: %s" % words)


func test_a_till_never_sells_one(t):
	start([SAM])
	clear_land()
	var counter := till_selling([], Vector2i(24, 6), "counter")
	t.eq(land.request(SAM, "till_sells", {"id": counter, "what": "neon_star", "is_on": true}), Tills.NOT_SOLD_THERE)
	t.eq(land.request(SAM, "till_sells", {"id": counter, "what": "tomatoes", "is_on": true}), "", "a good still can be")
	for item in TownStock.ALL:
		t.ok(not Tills.can_list("counter", item) and not Tills.can_list(Tills.BOX, item), item)


func test_storage_takes_town_things_only_by_their_tag(t):
	start([SAM])
	clear_land()
	var crate: int = land.state.next_id
	land.change({"do": "build", "id": crate, "build": {"what": "crate", "cell": Vector2i(24, 6), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	t.ok(Storing.holds("crate").has("neon_star"), "storage holds them")
	t.ok(not "neon_star" in Storing.nameable("crate") and "glass" in Storing.nameable("crate"), "but never names one on its own")
	t.eq(Storing.toggled(land.state.builds[crate], "", "neon_star", true), null, "switching one on alone does nothing")
	t.eq(Storing.cleaned({"tags": [], "items": ["neon_star"]}, "crate"), null, "a paste of one alone is nothing")
	t.eq(Storing.cleaned({"tags": [], "items": ["neon_star", "glass"]}, "crate"), {"tags": [], "items": ["glass"]}, "and it's left out of one with more")
	# Asked for anyway, by an old or hand-made paste, it's ignored, not refused.
	t.eq(land.request(SAM, "takes", {"ids": [crate], "tag": "", "item": "neon_star", "is_on": true}), "")
	t.eq(land.request(SAM, "paste_takes", {"ids": [crate], "takes": {"tags": [], "items": ["neon_star"]}}), "")
	t.ok(not land.state.builds[crate].has("takes"), "still Anything")
	t.eq(land.request(SAM, "paste_takes", {"ids": [crate], "takes": {"tags": [], "items": ["find_bowser", "glass"]}}), "")
	t.eq(land.state.builds[crate].takes.items, ["glass"], "")
	t.eq(land.request(SAM, "takes", {"ids": [crate], "tag": "Town", "item": "", "is_on": true}), "")
	t.eq(land.state.builds[crate].takes.tags, ["Town"], "the Town tag")
	t.ok(Storing.wants(land.state.builds[crate], "find_bowser") and not Storing.wants(land.state.builds[crate], "wood"), "takes town things")


func test_every_seat_kind_has_a_sitting_height(t):
	# Folks seats people by Rest.SITS, so a seat kind without one can't be sat on.
	for what in Things.BUILDS:
		if Things.BUILDS[what].has("seats"):
			t.ok(Rest.SITS.has(what), what)


func test_talk_about_lights_is_never_about_neon(t):
	# One lit neon at night beside a seat and no lights anyone hung: talk about string lights doesn't fit. With a friend's
	# string lights it does.
	var seat := bench_seat()
	land.state.hour = 21.0
	put_town("neon_kookaburra", Vector2i(25, 6))
	t.eq(Rest.town_counts(land.state, seat, 21.0).kind, "string_lights", "the neon counts")
	var when := "night string_lights"
	t.ok(not TrueNow.fits(when, TrueNow.facts(land.state, seat)), "nobody hung lights")
	var a: int = land.state.next_id
	land.change({"do": "build", "id": a, "build": Plot.anywhere(Strings.POST, Vector2(20.5, 4.5), 0).merged({"left": 0, "by": JO})})
	var b: int = land.state.next_id
	land.change({"do": "build", "id": b, "build": Plot.anywhere(Strings.POST, Vector2(24.5, 4.5), 0).merged({"left": 0, "by": JO})})
	land.change({"do": "string", "id": land.state.next_id, "string": {"what": "string_lights", "from": a, "to": b, "by": JO}})
	t.ok(TrueNow.fits(when, TrueNow.facts(land.state, seat)), "JO hung some")


func test_an_indoor_lantern_still_comes_first(t):
	# JO's lantern on a floor within reach of an outdoor seat doesn't count, being indoors, but a town lamp still doesn't
	# count for the kind someone made.
	var seat := bench_seat()
	land.state.floors[Vector2i(24, 8)] = {"what": "timber_floor", "drew": "", "built": ""}
	var lantern := made("lantern", Vector2i(24, 8), JO)
	t.ok(not Rest.is_outdoors(land.state, Vector2i(24, 8)), "the lantern's indoors")
	put_town("find_kero_lamp", Vector2i(25, 6))
	t.eq(Rest.town_counts(land.state, seat, 21.0), {}, "JO's lantern is within reach")
	t.near(Rest.score(land.state, seat, 21.0), 0.0, "and neither counts")
	gone(lantern)
	t.eq(Rest.town_counts(land.state, seat, 21.0).kind, "lantern", "without it the lamp counts")


func test_getting_up_never_credits_a_town_thing(t):
	# A driver gets up from a good spot whose best thing is a neon star that says SAM put it there, beside JO's barbecue and
	# flower box: whenever the tally counts praise, it's JO's.
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 21.0
	land.state.is_closed = false
	t.ok(build(SAM, "sign", Vector2i(20, 1)) != 0, "the sign's up")
	var bench := build(SAM, "bench", Vector2i(22, 6))
	made("bbq", Vector2i(20, 6), JO)
	made("planter", Vector2i(22, 8), JO)
	var star := put_town("neon_star", Vector2i(25, 6))
	land.set_build(star, {"by": SAM})
	var seat := seat_of(bench)
	t.ok(Rest.score(land.state, seat, 21.0) >= Rest.GOOD, "a good spot")
	t.eq(Rest.around(land.state, seat, 21.0)[0].id, star, "with the star the best thing there")
	land.traffic.step(1.1)
	var car := land.traffic.add(true, "car")
	car.rests = true
	drive(40.0)
	var sitting: Array = land.traffic.shoppers.filter(func(one): return one.doing == "sitting")
	t.eq(sitting.size(), 1, "someone's sitting")
	if sitting.is_empty():
		return
	var shopper: Dictionary = sitting[0]
	var sat: Dictionary = shopper.seat.duplicate(true)
	for i in 60:
		shopper.seat = sat.duplicate(true)
		shopper.doing = "sitting"
		shopper.rests = false
		land.traffic._get_up(shopper)
	var praised: Dictionary = land.today.get("praised", {})
	t.ok(not praised.has(SAM), "never SAM: %s" % praised)
	t.ok(praised.get(JO, 0) > 0, "JO, when anyone says so: %s" % praised)


func test_town_things_are_looked_for_only_where_there_are_some(t):
	# A stop with no town things has none to walk through for each seat. One set down is found at once, and so it is in a save
	# opened again and in a joiner's copy. Once it's gone, it's gone.
	var seat := bench_seat()
	t.eq(Rest._town_builds(land.state), [], "none at a stop with no town things")
	var bowser := put_town("find_bowser", Vector2i(25, 6))
	t.eq(Rest._town_builds(land.state), [], "a find that counts for nothing isn't looked for")
	var leaf := put_town("neon_leaf", Vector2i(24, 6))
	t.eq(Rest._town_builds(land.state), [leaf], "one set down is found at once")
	t.eq(Rest.town_counts(land.state, seat, 21.0).get("id"), leaf, "")
	var opened := Homestead.new(land.state.duplicate(true), land.today.duplicate(true))
	t.eq(Rest.town_counts(opened.state, seat, 21.0).get("id"), leaf, "in a save opened again")
	var joiners: Dictionary = land.state.duplicate(true)
	t.ok(Rest.around(joiners, seat, 21.0).any(func(one): return one.id == leaf), "in a joiner's copy")
	t.eq(Rest.town_counts(land.state, seat, 21.0).get("id"), leaf, "and still on the host")
	gone(leaf)
	t.eq(Rest._town_builds(land.state), [], "gone")
	t.eq(Rest.town_counts(land.state, seat, 21.0), {}, "")
	t.ok(land.state.builds.has(bowser), "")


func test_ray_col_and_dot_sell_their_phone_stock_at_phone_prices(t):
	for shop in TownStock.BUSINESSES:
		var sells: Dictionary = Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells
		for item in sells:
			t.eq(TownStock.price(item), sells[item], item)
			t.ok(TownStock.is_phone_stock(item) and not TownStock.is_town(item) and not TownStock.is_big(item), item)
			t.eq(TownStock.shop_of(item), shop, item)
			t.eq(TownStock.business_of(item), TownStock.BUSINESSES[shop], item)
	t.eq(TownStock.price("wireless"), 40)
	t.eq(TownStock.price("hiking_pack"), 100)
	t.eq(TownStock.price("tomato_seeds"), 4)
	t.ok(not TownStock.is_phone_stock("flowers"), "Marlene's stays on the phone")
	t.eq(TownStock.price("flowers"), 0)
	t.eq([TownStock.business_of("flowers"), TownStock.business_of("neon_star"), TownStock.shop_of("flowers")], ["", "", ""])


func test_what_rays_cols_and_dots_things_count_as(t):
	t.eq(TownStock.RAYS, ["valve_radio"])
	t.eq(TownStock.COLS, ["camp_chair", "bunting", "canvas_awning"])
	t.eq(TownStock.DOTS, ["pot_fern", "pot_frangipani"])
	t.eq([Things.BUILDS.bunting.counts_as, Things.BUILDS.bunting.lit], ["string_lights", "day"])
	t.eq(Things.BUILDS.pot_fern.counts_as, "flowers")
	t.eq(Things.BUILDS.pot_frangipani.counts_as, "flowers")
	for item in ["valve_radio", "canvas_awning", "camp_chair"]:
		t.ok(not Things.BUILDS[item].has("counts_as"), item)
	t.eq(Things.BUILDS.camp_chair.seats, [0.0])
	t.ok(Things.BUILDS.camp_chair.get("has_back", false), "the camp chair has a back")
	t.eq(Rest.SITS.camp_chair, [0.32, 0.04])
	t.eq([TownStock.price("pot_fern"), TownStock.price("bunting")], [50, 45])
	t.eq(TownStock.RAYS + TownStock.COLS + TownStock.DOTS, ["valve_radio", "camp_chair", "bunting", "canvas_awning", "pot_fern", "pot_frangipani"])
	for item in TownStock.RAYS + TownStock.COLS + TownStock.DOTS:
		t.eq(TownStock.ABOUT[item].line, "", item)
		var short: String = Pages.BUSINESSES[TownStock.BUSINESSES[TownStock.shop_of(item)]].short
		t.ok(Things.BUILDS[item].about.ends_with(" From %s." % short), "%s: %s" % [item, Things.BUILDS[item].about])
	t.eq([TownStock.is_big("bunting"), TownStock.is_big("canvas_awning"), TownStock.is_big("pot_frangipani")], [true, true, true])
	t.eq([TownStock.is_big("valve_radio"), TownStock.is_big("camp_chair"), TownStock.is_big("pot_fern")], [false, false, false])
	t.ok("valve_radio" in Tops.RIDERS and "pot_fern" in Tops.RIDERS and not "camp_chair" in Tops.RIDERS, "small and not a seat rides")


func test_plurals_are_listed(t):
	t.eq(TownStock.a("bunting"), "some bunting flags")
	t.eq(TownStock.a("radish_seeds"), "some radish seeds")
	t.eq(TownStock.a("valve_radio"), "a valve radio")
	t.eq(TownStock.the("bunting"), "the bunting flags")
	t.eq(TownStock.the("wireless"), "the radio")
	t.ok(TownStock.is_plural("seed_potatoes") and not TownStock.is_plural("neon_star"))


func test_bunting_counts_only_by_day(t):
	# A bench with only bunting beside it: town_counts is {kind: string_lights, worth: 0.1} at 12.0, and {} at 21.0.
	var seat := bench_seat()
	var bunting := put_town("bunting", Vector2i(24, 7))
	t.ok(Plot.far_from(seat, Plot.area(land.state.builds[bunting])) <= Rest.WITHIN, "within reach")
	var counts := Rest.town_counts(land.state, seat, 12.0)
	t.eq([counts.get("kind"), counts.get("id")], ["string_lights", bunting], "by day")
	t.near(counts.get("worth", 0.0), 0.1, "")
	t.eq(Rest.town_counts(land.state, seat, 21.0), {}, "at night")
	t.near(Rest.score(land.state, seat, 21.0), 0.0, "")
	t.ok(TownStock.is_lit(land.state, "bunting", 12.0) and not TownStock.is_lit(land.state, "bunting", 2.0), "")


func test_an_awning_counts_for_nothing(t):
	# Only a canvas awning and a valve radio near a bench, day and night: town_counts is {}.
	var seat := bench_seat()
	put_town("canvas_awning", Vector2i(22, 8))
	put_town("valve_radio", Vector2i(25, 6))
	for hour in [12.0, 21.0]:
		t.eq(Rest.town_counts(land.state, seat, hour), {}, "at %s" % hour)
		t.near(Rest.score(land.state, seat, hour), 0.0, "at %s" % hour)


func test_a_fern_counts_as_flowers_by_day(t):
	# A potted fern beside a bench, with no friend's flowers near: 0.25 by day as flowers, nothing at night. The frangipani
	# the same.
	for item in ["pot_fern", "pot_frangipani"]:
		var seat := bench_seat()
		var pot := put_town(item, Vector2i(24, 6))
		var counts := Rest.town_counts(land.state, seat, 12.0)
		t.eq([counts.get("kind"), counts.get("id")], ["flowers", pot], item)
		t.near(counts.get("worth", 0.0), 0.25, item)
		t.near(Rest.score(land.state, seat, 12.0), 0.25, item)
		t.eq(Rest.town_counts(land.state, seat, 21.0), {}, "%s at night" % item)


func test_a_fern_by_a_wild_gum_is_no_good_spot(t):
	# A bench in a wild gum's shade, with a potted fern beside it, at noon: 0.4 + 0.25, below GOOD. With wildflowers there
	# too, still below.
	var seat := bench_seat()
	grow(Vector2i(22, 7), "gum")
	t.near(Rest.score(land.state, seat, 12.0), Rest.WORTH.shade[0], "the gum's shade")
	put_town("pot_fern", Vector2i(24, 6))
	t.near(Rest.score(land.state, seat, 12.0), 0.65, "")
	t.ok(Rest.score(land.state, seat, 12.0) < Rest.GOOD, "no good spot from a tree and money")
	grow(Vector2i(20, 6), "flowers")
	t.ok(Rest.score(land.state, seat, 12.0) < Rest.GOOD, "nor with wildflowers: %s" % Rest.score(land.state, seat, 12.0))


func test_a_friends_flower_box_comes_before_a_fern(t):
	# JO's flower box within reach: the fern counts for nothing, and the score is the flower box's alone.
	var seat := bench_seat()
	var box := made("planter", Vector2i(20, 7), JO)
	var alone := Rest.score(land.state, seat, 12.0)
	put_town("pot_fern", Vector2i(24, 6))
	t.eq(Rest.town_counts(land.state, seat, 12.0), {}, "JO's flowers are already here")
	t.near(Rest.score(land.state, seat, 12.0), alone, "")
	gone(box)
	t.eq(Rest.town_counts(land.state, seat, 12.0).get("kind"), "flowers", "without it the fern counts")
