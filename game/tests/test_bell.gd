extends "res://tests/kitchen_land.gd"

# The service bell: a small build that makes wherever it sits somewhere to serve from. On the ground, on a table, or on a
# window ledge facing out, with the queue straight out from its front.

# A room from (23, 8) to (25, 9), floored, with a serving window in its north wall at (24, 8).
const HATCH := Vector2i(49, 16)
const SHUT := Vector2i(47, 16)


func room() -> void:
	for x in range(23, 26):
		for y in [8, 9]:
			piece(Edges.of_cell(Vector2i(x, y)), "timber_floor")
	piece(HATCH, "serving_window")


func piece(at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# A bell from slot 0, with one put there first if it's empty. Gives its id, or the reason it couldn't.
func set_bell(args: Dictionary) -> Variant:
	if land.state.people[SAM].bar[0] == null:
		give(SAM, {"bell": 1})
	var why := land.request(SAM, "set_down", {"slot": 0, "cell": Vector2i(args.at.floor()), "turn": 0}.merged(args, true))
	return land.state.next_id - 1 if why == "" else why


# A kitchen with nothing to serve from: no counter, and the board somewhere new.
func bare_kitchen() -> void:
	kitchen()
	land.change({"do": "build", "id": counter, "build": null})
	land.change({"do": "build", "id": board, "build": null})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})


func test_what_it_is(t):
	var bell: Dictionary = Things.BUILDS.bell
	t.eq([bell.in, bell.cost, bell.item], ["Kitchen", {"planks": 2}, "bell"], "")
	t.ok(Things.can_go_anywhere("bell") and "bell" in Tops.RIDERS, "goes anywhere, and rides like a radio")
	t.ok(Things.ITEMS.has("bell") and "bell" in Things.STORABLE, "")
	t.ok(not Pages.BUSINESSES.values().any(func(shop): return shop.get("sells", {}).has("bell")), "never ordered")


func test_built_from_the_menu_and_set_down_from_hand(t):
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var table := put("picnic_table", Vector2i(22, 6))
	give(SAM, {"planks": 2})
	t.eq(land.request(SAM, "place", {"what": "bell", "cell": Vector2i(23, 7), "turn": 0, "on": table, "at": Vector2(23.0, 7.0), "angle": 0}), "", "")
	var built: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([built.on, built.left, bar_count(SAM, "planks")], [table, Things.BUILDS.bell.hits, 0], "for two planks")
	var id: Variant = set_bell({"at": Vector2(24.5, 4.5), "angle": 90})
	t.ok(id is int, "set down on the ground: %s" % [id])
	t.eq([land.state.builds[id].left, bar_count(SAM, "bell")], [0, 0], "finished, from my hand")


func test_taking_its_table_or_window_down_gives_it_back(t):
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var table := put("picnic_table", Vector2i(22, 6))
	var on_table: Variant = set_bell({"on": table, "at": Vector2(23.0, 7.0), "angle": 0})
	t.ok(on_table is int, "%s" % [on_table])
	land.take_changes()
	t.eq(land.request(SAM, "take_down", {"id": table}), "", "")
	t.eq([bar_count(SAM, "bell"), land.state.builds.has(on_table)], [1, false], "the bell comes back")
	var news := land.take_changes().filter(func(one): return one.do == "removed")
	t.eq(news[0].gives.keys(), ["bell", "wood"], "the bell first")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	room()
	land.stand(SAM, Vector2(24.5, 8.5))
	var on_ledge: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 0})
	t.ok(on_ledge is int, "%s" % [on_ledge])
	land.take_changes()
	t.eq(land.request(SAM, "take_piece", {"at": HATCH}), "", "")
	t.eq([bar_count(SAM, "bell"), bar_count(SAM, "planks"), land.state.builds.has(on_ledge)], [1, 3, false], "the bell, then the window's planks")
	t.eq(land.take_changes().filter(func(one): return one.do == "piece_removed")[0].gives.keys(), ["bell", "planks"], "")
	# Swapped for a window with a lower ledge, it's handed over too.
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	piece(HATCH, "serving_window")
	var again: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 0})
	land.change({"do": "plans", "what": "timber_window", "by": SAM, "list": [HATCH]})
	give(SAM, {"planks": 2})
	land._time += 1.0
	t.eq(land.request(SAM, "build_piece", {"at": HATCH}), "", "")
	t.eq([bar_count(SAM, "bell"), land.state.builds.has(again)], [1, false], "")
