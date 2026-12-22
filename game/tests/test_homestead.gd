extends "res://tests/helper.gd"


func test_moving_many_at_once(t):
	start()
	clear_land()
	var crate := build(SAM, "crate", Vector2i(24, 3))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 6}, {"item": "stone", "count": 9}, {"item": "wood", "count": 20}, {"item": "wood", "count": 20}]})
	t.eq(land.request(SAM, "fetch", {"id": crate, "slot": 0, "many": 10}), "", "")
	t.eq([bar_count(SAM, "wood"), bar_count(SAM, "stone")], [10, 0], "ten, from two stacks")
	land.request(SAM, "fetch", {"id": crate, "slot": 2, "many": 100})
	t.eq([bar_count(SAM, "wood"), Bag.count(land.state.builds[crate].slots, "wood")], [46, 0], "all there is")
	var slot: int = land.state.people[SAM].bar.find_custom(func(stack): return stack != null and stack.item == "wood")
	land.request(SAM, "store", {"id": crate, "slot": slot, "many": 100})
	t.eq([bar_count(SAM, "wood"), all_of("wood")], [0, 46], "and back, with none lost")


func test_putting_in_only_what_matches(t):
	start()
	clear_land()
	var crate := build(SAM, "crate", Vector2i(24, 3))
	give(SAM, {"wood": 5, "stone": 4})
	t.eq(land.request(SAM, "store_matching", {"id": crate}), Homestead.NOTHING_MATCHES, "it's empty")
	land.set_build(crate, {"slots": [{"item": "wood", "count": 18}, null, null, null]})
	t.eq(land.request(SAM, "store_matching", {"id": crate}), "", "")
	t.eq([Bag.count(land.state.builds[crate].slots, "wood"), bar_count(SAM, "wood"), bar_count(SAM, "stone")], [23, 0, 4], "the wood, into a second stack too, and not the stone")
	t.eq(land.request(SAM, "store_matching", {"id": crate}), Homestead.NOTHING_MATCHES, "none left")


func test_new_land_is_wild_with_a_clearing(t):
	for number in 20:
		var wild := Plot.grow(number)
		t.ok(wild.size() > 700, "%d things" % wild.size())
		for what in Things.WILD:
			if Things.WILD.values().any(func(kind): return kind.get("leaves", "") == what):
				t.ok(not what in wild.values(), "nothing's been cut down yet")
				continue
			t.ok(wild.values().count(what) >= 3, "%d has %d %s" % [number, wild.values().count(what), what])
		for spot in Plot.START_SPOTS:
			t.ok(not wild.has(Vector2i(spot.floor())), "somewhere to stand")
	t.ok(Plot.grow(3) == Plot.grow(3), "the same number gives the same land")
	t.ok(Plot.grow(3) != Plot.grow(4), "and others don't")


func test_tools_only_work_on_what_they_are_for(t):
	start()
	clear_land()
	var by := {"gum": 0, "boulder": 1, "grass": 2}
	for what in by:
		for slot in 3:
			grow(Vector2i(22, 5), what)
			for i in Things.WILD[what].hits:
				swing(SAM, slot, [Vector2i(22, 5)])
			t.eq(land.state.wild.get(Vector2i(22, 5), "") == what, slot != by[what], "%s with the %s" % [what, Things.TOOLS[slot]])


func test_clearing_gives_what_it_says(t):
	for what in Things.WILD:
		start()
		clear_land()
		grow(Vector2i(22, 5), what)
		var slot: int = Things.TOOLS.find(Things.WILD[what].tools[0])
		for i in Things.WILD[what].hits - 1:
			swing(SAM, slot, [Vector2i(22, 5)])
			t.ok(land.state.wild.has(Vector2i(22, 5)), "%s still stands" % what)
		t.eq(swing(SAM, slot, [Vector2i(22, 5)]), "", what)
		t.eq(land.state.wild.get(Vector2i(22, 5), ""), Things.WILD[what].get("leaves", ""), "%s is gone" % what)
		for item in Things.WILD[what].gives:
			t.eq(bar_count(SAM, item), Things.WILD[what].gives[item], "%s from %s" % [item, what])


func test_a_tree_leaves_a_stump(t):
	start()
	clear_land()
	var cell := Vector2i(22, 5)
	grow(cell, "gum")
	for i in Things.WILD.gum.hits:
		swing(SAM, 0, [cell])
	t.eq([land.state.wild[cell], land.state.dents.has(cell)], ["gum_stump", false], "")
	t.eq(Homestead.why_not_here(land.state, "crate", cell, 0, []), Homestead.CLEAR_IT, "it's still in the way")
	for i in Things.WILD.gum_stump.hits:
		swing(SAM, 0, [cell])
	t.eq([land.state.wild.has(cell), bar_count(SAM, "wood"), bar_count(SAM, "sticks")], [false, 4, 1], "as much as a tree ever gave")


# Cuts down a gum beside me, with every hotbar slot but the tools taken by stone and wood, and the backpack full.
func chop_with_full_hands(wood: int) -> String:
	give(SAM, {"stone": 20 * (5 if wood > 0 else 6), "wood": wood})
	fill_pack(SAM)
	grow(Vector2i(22, 5), "gum")
	for i in Things.WILD.gum.hits - 1:
		swing(SAM, 0, [Vector2i(22, 5)])
	return swing(SAM, 0, [Vector2i(22, 5)])


# The piles on the ground: {cell: [item, count]}.
func piles() -> Dictionary:
	var out := {}
	for build in land.state.builds.values():
		if build.what == "pile":
			out[build.cell] = [build.slots[0].item, build.slots[0].count]
	return out


func test_what_doesnt_fit_goes_on_a_pile_at_my_feet(t):
	start()
	clear_land()
	t.eq(chop_with_full_hands(17), "", "the wood fits, and the stick doesn't")
	t.eq([land.state.wild.get(Vector2i(22, 5), ""), bar_count(SAM, "wood"), bar_count(SAM, "sticks")], ["gum_stump", 20, 0], "")
	t.eq(piles(), {Vector2i(22, 4): ["sticks", 1]}, "the stick's on the ground where I stand")
	# With a crate, a full stack of wood doesn't stop it, and with one wood used there's room for some of the next tree.
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	for i in 2:
		var bar: Array = land.state.people[SAM].bar.duplicate(true)
		Bag.take(bar, "wood", 1)
		land.set_person(SAM, {"bar": bar})
		grow(Vector2i(22, 5), "gum")
		for hit in Things.WILD.gum.hits:
			swing(SAM, 0, [Vector2i(22, 5)])
	var wood_at: Variant = piles().keys().filter(func(cell): return piles()[cell][0] == "wood").pop_front()
	t.ok(wood_at != null and Plot.cells(Rect2i(Vector2i(22, 4), Vector2i.ONE).grow(1)).has(wood_at), "the wood goes beside it")
	t.eq(piles(), {Vector2i(22, 4): ["sticks", 3], wood_at: ["wood", 4]}, "and onto the same piles after that")
	t.eq([bar_count(SAM, "wood"), all_of("wood"), all_of("sticks")], [20, 24, 3], "none lost")


# With a crate, every hotbar slot but the tools and this many taken, and the backpack full, then a cut down.
func cut_with_slots_free(what: String, goods: Dictionary, free: int) -> String:
	start()
	clear_land()
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	give(SAM, goods)
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	for i in range(bar.size() - free):
		if bar[i] == null:
			bar[i] = {"item": "bricks", "count": Things.STACK}
	land.set_person(SAM, {"bar": bar})
	fill_pack(SAM)
	grow(Vector2i(22, 5), what)
	var slot: int = Things.TOOLS.find(Things.WILD[what].tools[0])
	for i in Things.WILD[what].hits - 1:
		swing(SAM, slot, [Vector2i(22, 5)])
	return swing(SAM, slot, [Vector2i(22, 5)])


func test_it_stays_if_none_of_what_its_for_fits(t):
	t.eq(cut_with_slots_free("gum", {"wood": 20, "sticks": 1}, 0), Homestead.NO_ROOM, "room for its stick, but not its wood")
	t.eq([land.state.wild.get(Vector2i(22, 5), ""), piles()], ["gum", {}], "so it stays, like a log would")
	t.eq(cut_with_slots_free("wattle", {"wood": 19, "sticks": 20}, 0), "", "its wood fits, and the sticks go down")
	t.eq([Carry.count(land.state.people[SAM], "wood"), Carry.count(land.state.people[SAM], "sticks"), piles().values()], [20, 20, [["sticks", 2]]], "")


func test_a_spill_goes_on_bare_ground_before_flattening_flowers(t):
	start()
	clear_land()
	for cell in Plot.cells(Rect2i(Vector2i(22, 4), Vector2i.ONE).grow(1)):
		if cell != Vector2i(22, 5) and cell != Vector2i(21, 3):
			grow(cell, "flowers")
	t.eq(chop_with_full_hands(17), "", "")
	t.eq(piles(), {Vector2i(21, 3): ["sticks", 1]}, "the one bare cell, though it's further")
	grow(Vector2i(21, 3), "flowers")
	land.state.builds.erase(land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "pile")[0])
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	Bag.take(bar, "wood", 3)
	land.set_person(SAM, {"bar": bar})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	grow(Vector2i(22, 5), "gum")
	for i in Things.WILD.gum.hits:
		swing(SAM, 0, [Vector2i(22, 5)])
	t.eq(piles(), {Vector2i(22, 4): ["sticks", 1]}, "with none bare, the nearest flowers")


func test_before_the_first_crate_a_full_stack_puts_nothing_down(t):
	start()
	clear_land()
	give(SAM, {"stone": 20 * 4, "wood": 20})
	fill_pack(SAM)
	grow(Vector2i(22, 5), "gum")
	for i in Things.WILD.gum.hits - 1:
		swing(SAM, 0, [Vector2i(22, 5)])
	t.eq(swing(SAM, 0, [Vector2i(22, 5)]), Homestead.ONE_STACK, "")
	t.eq([land.state.wild.get(Vector2i(22, 5), ""), piles()], ["gum", {}], "")


func test_a_stack_that_isnt_full_still_fills_up_first(t):
	start()
	clear_land()
	t.eq(chop_with_full_hands(19), "", "")
	t.eq(bar_count(SAM, "wood"), 20, "")
	var by_item := {}
	for pile: Array in piles().values():
		by_item[pile[0]] = pile[1]
	t.eq(by_item, {"sticks": 1, "wood": 2}, "the rest, a pile of each")
	t.eq([all_of("wood"), all_of("sticks")], [22, 1], "none lost")


func test_the_hit_says_what_went_on_which_pile(t):
	start()
	clear_land()
	land.take_changes()
	chop_with_full_hands(19)
	var hit: Dictionary = land.take_changes().filter(func(one): return one.do == "hit" and one.is_last)[0]
	var spilled := {}
	for one: Dictionary in hit.spilled:
		spilled[one.item] = [one.many, piles()[one.cell]]
	t.eq([hit.gives, spilled], [{"wood": 3, "sticks": 1}, {"wood": [2, ["wood", 2]], "sticks": [1, ["sticks", 1]]}], "")
	var steps := [1, 2]
	t.eq(Main.floats_of(hit), [["wood", 1, Vector2(22.5, 5.5), 0]] + hit.spilled.map(func(one): return [one.item, one.many, Vector2(one.cell) + Vector2.ONE * 0.5, steps.pop_front()]),
		"what's in hand floats up from the tree, and the rest from its pile, each a step above the last so none covers another")
	var sent: Dictionary = Messages.open(Messages.pack("changes", {"changes": [hit]}), Messages.FROM_HOST).changes[0]
	t.eq(sent, hit, "and it gets to everyone")
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	Bag.take(bar, "wood", 1)
	land.set_person(SAM, {"bar": bar})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	grow(Vector2i(22, 5), "gum")
	land.take_changes()
	for i in Things.WILD.gum.hits:
		swing(SAM, 0, [Vector2i(22, 5)])
	var hits := land.take_changes().filter(func(one): return one.do == "hit")
	t.eq(Main.floats_of(hits[0]), [], "nothing floats until it's down")
	var onto := {}
	for one: Dictionary in hits[-1].spilled:
		onto[one.item] = [one.many, one.cell]
	var first := {}
	for one: Dictionary in hit.spilled:
		first[one.item] = [one.many, one.cell]
	t.eq(onto, first, "the same again, onto the same piles")
	t.eq([piles()[first.wood[1]], piles()[first.sticks[1]]], [["wood", 4], ["sticks", 2]], "topped up")
	grow(Vector2i(22, 5), "log")
	land.take_changes()
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	for i in Things.WILD.log.hits:
		swing(SAM, 0, [Vector2i(22, 5)])
	hit = land.take_changes().filter(func(one): return one.do == "hit" and one.is_last)[0]
	t.eq([hit.spilled, Main.floats_of(hit)], [[], [["wood", 3, Vector2(22.5, 5.5), -1]]], "nothing spilled, so it floats as anything else does")


func test_with_no_room_at_all_it_stays(t):
	start()
	clear_land()
	t.eq(chop_with_full_hands(0), Homestead.NO_ROOM_YET, "nothing of it fits")
	t.eq([land.state.wild.get(Vector2i(22, 5), ""), piles()], ["gum", {}], "so it stays, and nothing's put down")


func test_with_nowhere_to_put_it_down_it_stays(t):
	start()
	clear_land()
	for cell in Plot.cells(Rect2i(Vector2i(22, 4), Vector2i.ONE).grow(1)):
		if cell != Vector2i(22, 5):
			grow(cell, "bush")
	t.eq(chop_with_full_hands(17), Homestead.NO_ROOM_YET, "bushes all round")
	t.eq([land.state.wild.get(Vector2i(22, 5), ""), bar_count(SAM, "wood"), piles()], ["gum", 17, {}], "")
	t.eq(bar_count(SAM, "wood"), 17, "and none of it was taken")


func test_out_of_reach_and_too_fast(t):
	start()
	clear_land()
	grow(Vector2i(30, 5), "grass")
	t.eq(swing(SAM, 2, [Vector2i(30, 5)]), Homestead.TOO_FAR, "too far")
	grow(Vector2i(22, 5), "boulder")
	land._time += 1.0
	for i in 5:
		land.request(SAM, "swing", {"slot": 1, "cells": [Vector2i(22, 5)]})
	t.eq(land.state.dents[Vector2i(22, 5)], 1, "five at once count as one")


func test_the_scythe_sweeps(t):
	start()
	clear_land()
	var cells := [Vector2i(21, 5), Vector2i(22, 5), Vector2i(23, 5)]
	for cell in cells:
		grow(cell, "grass")
	t.eq(swing(SAM, 2, cells), "", "")
	t.eq(bar_count(SAM, "grass"), 3, "all three")


func test_two_people_cannot_both_have_the_same_tree(t):
	start([SAM, JO])
	clear_land()
	grow(Vector2i(22, 5), "wattle")
	for i in 4:
		for name in [SAM, JO]:
			swing(name, 0, [Vector2i(22, 5)])
	t.eq(bar_count(SAM, "wood") + bar_count(JO, "wood"), 2, "one lot of wood, with the stump's")


func test_building_takes_the_materials_and_then_the_work(t):
	start()
	clear_land()
	var crate := {"what": "crate", "cell": Vector2i(24, 6), "turn": 0}
	t.eq(land.request(SAM, "place", crate), Homestead.NOT_ENOUGH, "nothing to build with")
	give(SAM, {"wood": 7})
	t.eq(land.request(SAM, "place", crate), "", "")
	t.eq(bar_count(SAM, "wood"), 1, "paid for")
	var id: int = land.state.builds.keys()[0]
	t.eq(land.request(SAM, "store", {"id": id, "slot": 3, "many": 1}), Homestead.GONE, "not until it's built")
	for i in 3:
		land._time += 1.0
		land.request(SAM, "hammer", {"id": id})
	t.eq(land.state.builds[id].left, 0, "built")
	t.eq(land.request(SAM, "place", crate), Homestead.NOT_CLEAR, "one thing to a cell")


func test_where_things_can_go(t):
	start()
	give(SAM, {"wood": 40, "sticks": 20})
	var cell: Vector2i = land.state.wild.keys().filter(func(one): return Vector2(one).distance_to(Plot.START + PLAYS_AT) < 6.0)[0]
	var place := func(what: String, at: Vector2i): return land.request(SAM, "place", {"what": what, "cell": at, "turn": 0})
	t.eq(place.call("crate", cell), Homestead.CLEAR_IT, "not over the grass")
	clear_land()
	t.eq(place.call("crate", Vector2i(22, 4)), Homestead.SOMEONE_THERE, "not on me")
	t.eq(place.call("crate", Vector2i(22, -1)), Homestead.NOT_CLEAR, "not on the verge")
	t.eq(place.call("sign", Vector2i(22, 8)), Homestead.BY_THE_ROAD, "a sign goes by the road")
	t.eq(place.call("sign", Vector2i(22, 1)), "", "there")
	t.eq(place.call("crate", Vector2i(40, 30)), Homestead.TOO_FAR, "not over there")
	t.eq(place.call("house", Vector2i(24, 7)), Homestead.NONSENSE, "no such thing")


func test_building_uses_storage_close_by(t):
	start()
	clear_land()
	var id := build(SAM, "crate", Vector2i(24, 6))
	give(SAM, {"wood": 10})
	land.request(SAM, "store_all", {"id": id})
	t.eq(bar_count(SAM, "wood"), 0, "all put away")
	t.eq(land.request(SAM, "place", {"what": "bench", "cell": Vector2i(19, 6), "turn": 0}), "", "from the crate")
	t.eq(Bag.count(land.state.builds[id].slots, "wood"), 7, "which has 3 less")


func test_taking_down_gives_it_all_back(t):
	# Town things are only ever set down, never built (see test_town_stock), and lamps that hang need a roof or a wall.
	for what in Things.BUILDS.keys().filter(func(one): return not Hung.is_hung(one) and not Things.is_loose(one) and not Strings.is_kind(one) and not TownStock.is_town_build(one) and not Things.is_set_down(one)):
		start()
		clear_land()
		# Bays only go on the roadside strip, running along the road.
		# A car space goes on driveway, so that's laid first.
		if what == Parking.SPACE:
			for y in range(2, 6):
				for x in [24, 25]:
					land.change({"do": "build", "id": land.state.next_id, "build": {"what": Parking.DRIVEWAY, "cell": Vector2i(x, y), "turn": 0, "left": 0}})
		var id := build(SAM, what, Vector2i(20, -2), 1) if Parking.is_bay(what) else build(SAM, what, Vector2i(24, 2))
		t.ok(id > 0, "%s went up" % what)
		t.eq(land.request(SAM, "take_down", {"id": id}), "", what)
		# What is carried as itself comes back as that, not as what it cost.
		var back: Dictionary = {Things.BUILDS[what].item: 1} if Things.BUILDS[what].has("item") else Things.BUILDS[what].cost
		for item in back:
			t.eq(all_of(item), back[item], "%s back from the %s" % [item, what])


func test_storage_with_things_in_it_stays(t):
	start()
	clear_land()
	var id := build(SAM, "crate", Vector2i(24, 6))
	give(SAM, {"stone": 5})
	land.request(SAM, "store", {"id": id, "slot": 3, "many": 2})
	t.eq([bar_count(SAM, "stone"), Bag.count(land.state.builds[id].slots, "stone")], [3, 2], "two of them")
	t.eq(land.request(SAM, "take_down", {"id": id}), Homestead.NOT_EMPTY, "")
	t.eq(land.request(SAM, "fetch", {"id": id, "slot": 0, "many": 20}), "", "")
	t.eq(bar_count(SAM, "stone"), 5, "and back")


func test_some_storage_is_only_for_some_things(t):
	start()
	clear_land()
	var id := build(SAM, "bay", Vector2i(24, 6))
	give(SAM, {"wood": 5, "gravel": 5})
	land.request(SAM, "store_all", {"id": id})
	t.eq([bar_count(SAM, "wood"), bar_count(SAM, "gravel")], [5, 0], "only the gravel")
	for i in 3:
		t.eq(land.request(SAM, "store", {"id": id, "slot": i, "many": 1}), Homestead.WONT_TAKE, "never a tool")


# Two people emptying and filling the same crate at once.
func test_goods_are_never_lost_or_doubled(t):
	start([SAM, JO])
	clear_land()
	var id := build(SAM, "crate", Vector2i(23, 6))
	give(SAM, {"wood": 33, "flowers": 11})
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i in 600:
		var name: String = [SAM, JO][luck.randi() % 2]
		if luck.randf() < 0.25:
			land.request(name, "shift", {"from": luck.randi_range(-1, 9), "to": luck.randi_range(-1, 9)})
		else:
			land.request(name, ["store", "fetch", "store_all"][luck.randi() % 3], {"id": id, "slot": luck.randi_range(-1, 9), "many": luck.randi_range(0, 25)})
	t.eq([all_of("wood"), all_of("flowers")], [33, 11], "the same as before")
	for item in Things.TOOLS:
		t.eq(all_of(item), 2, "two of each tool")


func test_nonsense_changes_nothing(t):
	start()
	for ask in [
		["swing", {}], ["swing", {"slot": 99, "cells": [Vector2i.ZERO]}], ["swing", {"slot": 0, "cells": ["x"]}], ["place", {"what": 3}],
		["hammer", {"id": 9}], ["shift", {"from": 0}], ["store", {"id": 1, "slot": 0, "many": 1}], ["paint", {"id": 1, "sells": []}],
		["lie_down", {"bed": 4}], ["dance", {}],
	]:
		t.ok(land.request(SAM, ask[0], ask[1]) != "", ask[0])
	t.ok(land.request("Nobody", "get_up", {}) != "", "nor does a stranger")
	t.eq(land.take_changes().size(), 0, "nothing happened")


func test_everyone_sees_the_same(t):
	start([SAM, JO])
	var copy := land.state.duplicate(true)
	clear_land()
	var id := build(SAM, "shelves", Vector2i(24, 6), 1)
	give(JO, {"wood": 9})
	land.request(JO, "store_all", {"id": id})
	land.state.hour = 20.5
	land.request(SAM, "lie_down", {"bed": 0})
	land.request(JO, "lie_down", {"bed": 0})
	land.tick(Homestead.NIGHT_SECONDS)
	for one in land.take_changes():
		Homestead.apply(copy, one)
	t.ok(copy == land.state, "after a whole day")


func test_an_early_night_waits_for_everyone(t):
	start([SAM, JO])
	land.state.hour = 14.0
	t.eq(land.request(SAM, "lie_down", {"bed": 0}), "", "any time")
	t.ok(not Homestead.is_hurrying(land.state), "Jo's afternoon isn't cut short")
	t.eq(land.request(JO, "lie_down", {"bed": 0}), "", "")
	t.ok(Homestead.is_hurrying(land.state), "")
	land.tick(Homestead.NIGHT_SECONDS + 0.1)
	t.eq(land.state.day, 1, "the rest of the day isn't skipped")
	t.near(land.state.hour, 14.0 + (Homestead.NIGHT_SECONDS + 0.1) / Day.SECONDS_AN_HOUR * Homestead.FAST_FORWARD, "it goes by fast")
	var seconds := 0
	while land.state.day == 1 and seconds < 60:
		land.tick(1.0)
		seconds += 1
	t.eq(land.state.day, 2, "then it's morning")
	t.ok(seconds >= 9 and seconds <= 13, "after the evening and a night, not straight away: %d" % seconds)


func test_an_early_night_alone_goes_by_fast(t):
	start([SAM])
	land.state.hour = 6.0
	land.request(SAM, "lie_down", {"bed": 0})
	var seconds := 0
	while land.state.day == 1 and seconds < 100:
		land.tick(1.0)
		seconds += 1
	t.ok(seconds >= 28 and seconds <= 32, "about half a minute from first thing: %d" % seconds)


func test_the_night_ends_when_everyone_sleeps(t):
	start([SAM, JO])
	land.state.hour = 20.5
	land.request(SAM, "lie_down", {"bed": 0})
	land.tick(0.1)
	t.eq(land.state.day, 1, "Jo's still up")
	land.go_away(JO)
	land.tick(Homestead.NIGHT_SECONDS)
	t.eq([land.state.day, land.state.hour], [2, Day.STARTS], "someone who's left doesn't hold it up")
	t.eq(land.state.people[SAM].sore_until, Day.SORE_AFTER_GROUND, "a night on the ground")


func test_a_bed_is_better(t):
	start([SAM, JO, "Al"])
	clear_land()
	var id := build(SAM, "bed", Vector2i(24, 5))
	land.state.hour = 21.0
	t.eq(land.request(SAM, "lie_down", {"bed": id}), "", "")
	t.eq(land.request(JO, "lie_down", {"bed": id}), Homestead.TAKEN, "one each")
	land.state.hour = Day.PASS_OUT - 0.001
	land.tick(1.0)
	t.eq([land.state.people[SAM].sore_until, land.state.people[JO].sore_until], [0.0, Day.SORE_ALL_DAY], "Jo passed out")
	t.eq(land.state.report.passed_out, [JO, "Al"], "")


func test_land_grows_back_away_from_what_is_built(t):
	start()
	clear_land()
	var id := build(SAM, "crate", Vector2i(24, 6))
	for i in 60:
		land.end_day()
	t.ok(land.state.wild.size() > 200, "%d things grew" % land.state.wild.size())
	var near := Plot.area(land.state.builds[id]).grow(Homestead.GROWS_AWAY_FROM_BUILDS)
	t.ok(land.state.wild.keys().all(func(cell): return not near.has_point(cell)), "none of it by the crate")
	t.ok(Walking.is_free(Plot.START, Plot.blocked(land.state)), "or on me")


func test_a_save_carries_on_exactly(t):
	start()
	clear_land()
	build(SAM, "shelves", Vector2i(24, 6))
	var kept: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	var again := Homestead.new(kept.state, kept.today)
	t.ok(again.state == land.state, "")
	t.eq(again.request(SAM, "get_up", {}), Homestead.NONSENSE, "until they've said where they are")


func test_people_walk_round_things(t):
	var blocked := Obstacles.new()
	blocked.cells[Vector2i(23, 4)] = true
	var spot := Vector2(22.5, 4.5)
	for i in 200:
		spot = Walking.step(spot, Vector2.RIGHT, 0.05, blocked)
	t.near(spot.x, 23.0 - Walking.ELBOW, "stopped at it")
	for i in 400:
		spot = Walking.step(spot, Vector2.UP, 0.05, blocked)
	t.ok(spot.y < -5.0 and spot.y >= -Plot.WANDERS, "across the highway, but no further (%.1f)" % spot.y)
	t.ok(Walking.is_free(Walking.way_out(Vector2(23.5, 4.5), blocked), blocked), "nobody's stuck")


# Grass and all, six kinds of goods always leave room in the hotbar and backpack for a crate's wood. A stack can run a little
# over, so some of it may land in the backpack.
func test_the_hotbar_never_locks_before_the_first_crate(t):
	start()
	clear_land()
	var cells := [Vector2i(22, 5), Vector2i(23, 5), Vector2i(21, 5)]
	var by := {"grass": 2, "flowers": 2, "boulder": 1, "rock": 1, "bush": 0}
	for i in 60:
		for what in by:
			grow(cells[0], what)
			for hit in Things.WILD[what].hits:
				swing(SAM, by[what], [cells[0]])
	grow(cells[0], "grass")
	t.eq(swing(SAM, 2, [cells[0]]), Homestead.ONE_STACK, "enough grass")
	for i in 2:
		grow(cells[0], "log")
		for hit in Things.WILD.log.hits:
			swing(SAM, 0, [cells[0]])
	t.eq(Carry.count(land.state.people[SAM], "wood"), 6, "still room for wood")
	grow(cells[0], "gum")
	for hit in Things.WILD.gum.hits + Things.WILD.gum_stump.hits:
		swing(SAM, 0, [cells[0]])
	t.eq(Carry.count(land.state.people[SAM], "wood"), 10, "and for a whole tree, sticks and all")
	grow(cells[0], "")
	var crate := build(SAM, "crate", Vector2i(24, 6))
	t.ok(crate != 0, "so there can be a crate")
	land.request(SAM, "store_all", {"id": crate})
	grow(cells[0], "grass")
	t.eq(swing(SAM, 2, [cells[0]]), "", "and then there's more")


# Before the first crate, cuts it down and says why not, with this already carried.
func gather_before_a_crate(what: String, goods: Dictionary) -> String:
	start()
	clear_land()
	give(SAM, goods)
	var cell := Vector2i(22, 5)
	grow(cell, what)
	var slot: int = Things.TOOLS.find(Things.WILD[what].tools[0])
	for i in Things.WILD[what].hits - 1:
		swing(SAM, slot, [cell])
	return swing(SAM, slot, [cell])


func test_a_stack_that_isnt_full_takes_more_before_the_first_crate(t):
	var cases := [["gum", {"wood": 18}, "wood", 21], ["log", {"wood": 19}, "wood", 22], ["gum_stump", {"wood": 19}, "wood", 20],
		["boulder", {"stone": 19}, "stone", 22], ["rock", {"gravel": 19}, "gravel", 21], ["bush", {"sticks": 19}, "sticks", 21],
		["sapling", {"sticks": 19}, "sticks", 20], ["weeds", {"grass": 19}, "grass", 20]]
	for one in cases:
		t.eq(gather_before_a_crate(one[0], one[1]), "", "%s onto %s" % [one[0], one[1]])
		t.eq([land.state.wild.get(Vector2i(22, 5), ""), Carry.count(land.state.people[SAM], one[2])],
			[Things.WILD[one[0]].get("leaves", ""), one[3]], "%s is down, and none of it's lost" % one[0])


func test_what_comes_along_never_stops_it_before_the_first_crate(t):
	var cases := [["gum", {"wood": 10, "sticks": 20}, {"wood": 13, "sticks": 21}], ["wattle", {"wood": 10, "sticks": 20}, {"wood": 11, "sticks": 22}],
		["boulder", {"stone": 10, "gravel": 20}, {"stone": 13, "gravel": 22}], ["wattle", {"wood": 5, "sticks": 39}, {"wood": 6, "sticks": 41}]]
	for one in cases:
		t.eq(gather_before_a_crate(one[0], one[1]), "", "%s with %s" % [one[0], one[1]])
		for item in one[2]:
			t.eq(Carry.count(land.state.people[SAM], item), one[2][item], "%s from %s" % [item, one[0]])


func test_a_full_stack_still_stops_it_before_the_first_crate(t):
	var cases := [["gum", {"wood": 20}], ["log", {"wood": 21}], ["boulder", {"stone": 20}], ["rock", {"gravel": 20}], ["bush", {"sticks": 20}],
		["sapling", {"sticks": 20}], ["grass", {"grass": 20}], ["weeds", {"grass": 20}], ["flowers", {"flowers": 20}],
		# A wattle's for its wood, though it gives more sticks.
		["wattle", {"wood": 20, "sticks": 3}],
		# What comes along stops it at two stacks, so spending the wood never lets the sticks pile up for ever.
		["gum", {"wood": 5, "sticks": 40}], ["boulder", {"stone": 5, "gravel": 40}]]
	for one in cases:
		t.eq(gather_before_a_crate(one[0], one[1]), Homestead.ONE_STACK, "%s onto %s" % [one[0], one[1]])
		t.eq(land.state.wild.get(Vector2i(22, 5), ""), one[0], "%s still stands" % one[0])


# The most anyone can carry before the first crate, gathered in the order that runs each kind furthest over a stack: sticks to
# 41 by saplings then wattles, wood to 22 by stumps then a log. That's 11 slots. Gravel only comes two at a time, so it stops at
# 40, unless some's made by hand first: then 41, and 12 slots. There's still room for the wood a crate takes.
func test_the_most_before_the_first_crate_leaves_room_for_a_crate(t):
	start()
	clear_land()
	var cell := Vector2i(22, 5)
	for one in [["sapling", "sticks", 19], ["wattle", "sticks", 99], ["wattle_stump", "wood", 19], ["log", "wood", 99], ["rock", "gravel", 99],
			["boulder", "stone", 99], ["grass", "grass", 99], ["weeds", "grass", 99], ["flowers", "flowers", 99]]:
		var slot: int = Things.TOOLS.find(Things.WILD[one[0]].tools[0])
		for i in 80:
			if Carry.count(land.state.people[SAM], one[1]) >= one[2]:
				break
			grow(cell, one[0])
			var why := ""
			for hit in Things.WILD[one[0]].hits:
				why = swing(SAM, slot, [cell])
			if why != "":
				break
	var sam: Dictionary = land.state.people[SAM]
	t.eq(["wood", "sticks", "stone", "gravel", "grass", "flowers"].map(func(item): return Carry.count(sam, item)), [22, 41, 21, 34, 20, 20], "wood, sticks, stone, gravel, grass, flowers")
	var used := Carry.everything(sam).filter(func(stack): return stack != null and not Things.is_a_tool(stack.item)).size()
	var room := Things.BAR - Things.TOOLS.size() + Carry.room_in(sam)
	t.ok(used <= room - 2, "%d of %d slots" % [used, room])
	grow(cell, "")
	t.ok(build(SAM, "crate", Vector2i(24, 6)) != 0, "and a crate")


func test_the_night_hurries_once_half_are_asleep(t):
	start([SAM, JO, "Al"])
	land.state.hour = 21.0
	land.request(SAM, "lie_down", {"bed": 0})
	land.tick(6.0)
	t.near(land.state.hour, 21.1, "one of three")
	land.request(JO, "lie_down", {"bed": 0})
	land.tick(6.0)
	t.near(land.state.hour, 21.1 + 0.1 * Homestead.HURRY, "two of three")


func test_coming_late_or_going_early_is_not_staying_up(t):
	start([SAM, JO, "Al"])
	clear_land()
	var crate := build(SAM, "crate", Vector2i(24, 6))
	give(JO, {"stone": 30})
	land.set_person(JO, {"sore_until": 12.0})
	land.go_away(JO)
	land.state.hour = Day.PASS_OUT - 0.5
	land.arrive("Di", Looks.clean({"name": "Di"}))
	land.stand("Di", Plot.START)
	land.tick(60.0)
	t.eq(land.state.report.passed_out, [SAM, "Al"], "Di only just came, and Jo went home")
	t.eq([land.state.people["Di"].sore_until, land.state.people[JO].sore_until], [0.0, 0.0], "")
	t.eq([bar_count(JO, "stone"), Bag.count(land.state.builds[crate].slots, "stone")], [0, 30], "Jo's stone is there for everyone")
	t.eq([bar_count(JO, "axe"), land.state.report.stored_for], [1, [JO]], "but not the tools")


func test_news_of_who_comes_and_goes(t):
	start()
	land.arrive(JO, Looks.clean({"name": JO}))
	land.go_away(JO)
	land.go_away(JO)
	var news := land.take_changes().filter(func(one): return one.do in ["came", "went"])
	t.eq(news.map(func(one): return [one.do, one.name]), [["came", JO], ["went", JO]], "once each")


func test_trees_come_back_only_at_the_back(t):
	start()
	clear_land()
	for i in 40:
		land._grow_overnight()
	var tall: Array = land.state.wild.keys().filter(func(cell): return land.state.wild[cell] in ["gum", "wattle", "sapling", "rock", "boulder"])
	t.ok(tall.size() > 100, "%d of them" % tall.size())
	t.ok(tall.all(func(cell): return cell.y >= Homestead.TREES_GROW_BEYOND), "away from the road")


func test_leaving_and_coming_back_late_is_still_staying_up(t):
	start([SAM, JO, "Al"])
	land.state.hour = 23.0
	land.go_away(JO)
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Plot.START)
	land.arrive("Di", Looks.clean({"name": "Di"}))
	land.stand("Di", Plot.START)
	land.request("Di", "lie_down", {"bed": 0})
	land.state.hour = Day.PASS_OUT
	land.tick(0.1)
	t.eq(land.state.report.passed_out, [SAM, JO, "Al"], "")
	t.eq(land.state.people["Di"].sore_until, 0.0, "and sleeping's never worse")


func test_nobody_is_sore_for_a_night_the_others_hurried(t):
	start([SAM, JO])
	land.state.hour = Day.PASS_OUT - 0.05
	land.request(SAM, "lie_down", {"bed": 0})
	land.tick(1.0)
	t.eq(land.state.report.passed_out, [JO], "")
	t.eq([land.state.people[SAM].sore_until, land.state.people[JO].sore_until], [Day.SORE_AFTER_GROUND, 0.0], "")


func test_loading_at_night_is_not_coming_late(t):
	start()
	land.state.hour = 25.5
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	land.go_away(SAM)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.state.hour = Day.PASS_OUT
	land.tick(0.1)
	t.eq([land.state.report.passed_out, land.state.people[SAM].sore_until], [[SAM], Day.SORE_ALL_DAY], "")
	t.ok(not land.state.report.has("been_here"), "")
