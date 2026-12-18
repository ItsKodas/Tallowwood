extends "res://tests/stocking_land.gd"

# What each shop needs, and what the back store has to give it.


# Paints in or rubs out one tile of the shop's zone.
func paint(cell: Vector2i, is_on: bool) -> void:
	assert(land.request(SAM, "zone_paint", {"id": zone, "from": cell, "to": cell, "is_on": is_on}) == "")


func piece(at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# A floor of these tiles, walled all round.
func room(tiles: Rect2i) -> void:
	for cell in Plot.cells(tiles):
		piece(Edges.of_cell(cell), "timber_floor")
	for cell in Plot.cells(tiles):
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				piece(Edges.between(cell, cell + side), "timber_wall")


# A pile of this, put straight down: an empty one wouldn't stay.
func pile_of(item: String, many: int, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "pile", "cell": cell, "turn": 0, "left": 0, "slots": [{"item": item, "count": many}]}})
	return id


# A pallet put down holding exactly these goods: an empty one wouldn't stay.
func pallet_of(goods: Dictionary, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	var slots: Array = Bag.empty(Things.BUILDS.pallet.slots)
	var at := 0
	for item in goods:
		slots[at] = {"item": item, "count": goods[item]}
		at += 1
	land.change({"do": "build", "id": id, "build": {"what": "pallet", "cell": cell, "turn": 0, "left": 0, "slots": slots}})
	return id


# A crate put down and rubbed out of its zone, so it's in the back store.
func back_crate(cell: Vector2i) -> int:
	var id := put("crate", cell)
	if Zones.zone_of(land.state, id) != 0:
		paint(cell, false)
	return id


func sign_selling(item: String, cell := Vector2i(24, 4)) -> int:
	return put("sign", cell, {"sells": [item]})


func test_menus_go_by_zone(t):
	shop()
	t.eq(Stocking.menus(land.state), {zone: ["garden_salad"]}, "the board is under its counter's zone")
	land.set_build(board, {"is_open": false})
	t.eq(Stocking.menus(land.state), {}, "a closed board adds nothing")
	land.set_build(board, {"is_open": true})
	# A counter 5 tiles along, in a zone painted for it, and a board between the two.
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	var other_zone: int = land.state.next_zone - 1
	t.eq(land.request(SAM, "zone_paint", {"id": other_zone, "from": Vector2i(28, 5), "to": Vector2i(30, 10), "is_on": true}), "", "")
	var other := put("counter", Vector2i(28, 8))
	t.eq(Zones.zone_of(land.state, other), other_zone, "in a zone of its own")
	var between := put("menu_board", Vector2i(26, 7), {"menu": ["fruit_cup"], "is_open": true})
	var near := Dishes.spots_near(land.state, land.state.builds[between])
	near.sort()
	t.eq(near, [counter, other], "both counters are near enough the board")
	t.eq(Dishes.counter_for(land.state, land.state.builds[between]), other, "it's for the nearer")
	t.eq(Dishes.counter_for(land.state, land.state.builds[board]), counter, "the first board is still the kitchen's")
	t.eq(Stocking.menus(land.state), {zone: ["garden_salad"], other_zone: ["fruit_cup"]}, "each under its counter's zone")


func test_what_the_cache_hands_out_cant_be_changed(t):
	shop()
	t.ok(Stocking.reach(land.state, zone).is_read_only(), "reach")
	var places := Stocking._places(land.state)
	t.ok(places.is_read_only() and places.reach.is_read_only() and places.back.is_read_only() and places.boards.is_read_only(), "the cache")
	t.ok(places.boards.all(func(one): return one.is_read_only()), "each board")


func test_reach_is_what_the_tables_cook_from(t):
	shop()
	var want := {}
	for id in Kitchen.cooks_from(land.state, land.state.builds[table]):
		want[id] = true
	var ids := want.keys()
	ids.sort()
	t.eq(Stocking.reach(land.state, zone), ids, "the union of what the table cooks from")
	t.ok(crate_in in ids, "a zone crate is in it")
	var near_back := back_crate(Vector2i(24, 14))
	t.eq(Zones.zone_of(land.state, near_back), 0, "a crate 5 tiles off is in the back store")
	t.ok(near_back in Stocking.reach(land.state, zone), "and in reach")
	var far_in := put("crate", Vector2i(60, 12))
	paint(Vector2i(60, 12), true)
	t.eq(Zones.zone_of(land.state, far_in), zone, "a crate painted into the zone")
	t.ok(not far_in in Stocking.reach(land.state, zone), "40 tiles from the table isn't in reach")
	t.eq(Stocking.reach(land.state, 99), [], "a zone with no table reaches nothing")


func test_the_cache_follows_builds_zones_and_walls(t):
	shop()
	t.ok(not back in Stocking.reach(land.state, zone), "")
	var added := put("crate", Vector2i(22, 12))
	t.ok(added in Stocking.reach(land.state, zone), "a crate built beside the table is in reach straight away")
	# In the zone and more than 16 from the table, then rubbed out of the zone.
	var out := put("crate", Vector2i(40, 9))
	paint(Vector2i(40, 9), true)
	t.ok(out in Stocking.reach(land.state, zone), "painted in 19 tiles off, it's in reach")
	paint(Vector2i(40, 9), false)
	t.ok(not out in Stocking.reach(land.state, zone), "rubbed out and more than 16 from the table, it leaves")
	# A fridge with no slots yet isn't in reach, and is once it gets them, though nothing about where things are changes.
	var late: int = land.state.next_id
	land.change({"do": "build", "id": late, "build": {"what": "fridge", "cell": Vector2i(22, 13), "turn": 0, "left": 0, "by": SAM}})
	t.ok(not late in Stocking.reach(land.state, zone), "no slots, so nothing to cook from")
	land.set_build(late, {"slots": Bag.empty(Things.BUILDS.fridge.slots)})
	t.ok(late in Stocking.reach(land.state, zone), "with its slots it's in reach")
	# Walls closing the table in change what the back store it reaches is.
	var near_back := back_crate(Vector2i(24, 14))
	t.ok(near_back in Stocking.reach(land.state, zone), "")
	room(Rect2i(19, 8, 4, 3))
	t.ok(not near_back in Stocking.reach(land.state, zone), "shut in, it can't reach the crate outside")
	t.ok(table in Zones.prep_tables_in(land.state, zone), "")
	# A new pallet is a source straight away.
	var pallet := pallet_of({"wood": 4}, Vector2i(40, 30))
	t.eq(Stocking.sources(land.state, Stocking.no_holds()).get("wood", []), [[pallet, 4]], "")
	var after := pallet_of({"wood": 2}, Vector2i(42, 30))
	t.eq(Stocking.sources(land.state, Stocking.no_holds()).get("wood", []), [[pallet, 4], [after, 2]], "")


func test_need_1_is_two_lots_of_each_ingredient(t):
	shop()
	fill(crate_in, {"lettuces": 1, "tomatoes": 5})
	t.eq(Stocking.needs(land.state), [
		{"zone": zone, "kind": "menu", "tier": 1, "first": true, "item": "radishes", "short": 2, "have": 0, "dish": "garden_salad"},
		{"zone": zone, "kind": "menu", "tier": 1, "first": false, "item": "lettuces", "short": 1, "have": 1, "dish": "garden_salad"},
	], "radishes can't make one lot, lettuces can but not two")
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	t.eq(Stocking.needs(land.state), [], "two lots of each is all it needs")


func test_a_zone_with_no_prep_table_has_no_need_1(t):
	shop()
	land.change({"do": "build", "id": table, "build": null})
	t.eq(Stocking.needs(land.state), [], "a counter and a menu but nothing to cook with")
	t.eq(Stocking.uses(land.state, zone), {}, "")


func test_need_2_is_a_stack_above_the_kept_amount(t):
	shop()
	var sign := sign_selling("pumpkins")
	t.eq(Zones.zone_of(land.state, sign), zone, "")
	t.eq(Zones.zone_of(land.state, crate_in), zone, "")
	land.state.keeps["pumpkins"] = 40
	var signs := func() -> Array: return Stocking.needs(land.state).filter(func(one): return one.kind == "sign")
	fill(crate_in, {"pumpkins": 30})
	t.eq(signs.call(), [{"zone": zone, "kind": "sign", "tier": 1, "first": true, "item": "pumpkins", "short": 30, "have": 30, "dish": ""}], "sold out: 30 is under the 40 kept")
	fill(crate_in, {"pumpkins": 45})
	t.eq(signs.call(), [{"zone": zone, "kind": "sign", "tier": 2, "first": false, "item": "pumpkins", "short": 15, "have": 45, "dish": ""}], "")
	fill(crate_in, {"pumpkins": 60})
	t.eq(signs.call(), [], "a stack above what's kept is enough")


func test_zones_with_no_shop_have_no_needs(t):
	start([SAM])
	clear_land()
	var crate := put("crate", Vector2i(22, 11))
	t.eq(land.request(SAM, "zone", {"do": "make", "id": 0, "name": ""}), "", "")
	var id: int = land.state.next_zone - 1
	t.eq(land.request(SAM, "zone_paint", {"id": id, "from": Vector2i(22, 11), "to": Vector2i(22, 11), "is_on": true}), "", "")
	t.eq(Zones.zone_of(land.state, crate), id, "a painted zone with a crate")
	t.eq(Stocking.needs(land.state), [], "and no sign or counter")


func test_sources_are_the_back_store_less_whats_held(t):
	shop()
	var none := Stocking.no_holds()
	fill(crate_in, {"wood": 5})
	fill(back, {"tomatoes": 7})
	t.eq(Stocking.sources(land.state, none), {"tomatoes": [[back, 7]]}, "a zone crate isn't one")
	var pile := pile_of("wood", 9, Vector2i(50, 30))
	var pallet := pallet_of({"wood": 3, "planks": 4}, Vector2i(52, 30))
	var cold := put("fridge", Vector2i(54, 30))
	fill(cold, {"garden_salad": 3})
	t.eq(Stocking.sources(land.state, none), {"tomatoes": [[back, 7]], "wood": [[pile, 9], [pallet, 3]], "planks": [[pallet, 4]]}, "a pile and a pallet are; a fridge of salads isn't")
	paint(Vector2i(22, 11), false)
	t.eq(Stocking.sources(land.state, none).get("wood", []), [[crate_in, 5], [pile, 9], [pallet, 3]], "a crate rubbed out of the zone is")
	land.state.get_or_add("carrying", {})[SAM] = pile
	t.eq(Stocking.sources(land.state, none).get("wood", []), [[crate_in, 5], [pallet, 3]], "a pile Sam is carrying isn't")
	land.state.carrying.erase(SAM)
	var held := Stocking.no_holds()
	held.from[back] = {"tomatoes": 5}
	t.eq(Stocking.sources(land.state, held).get("tomatoes", []), [[back, 2]], "5 held off 7")
	held.from[back] = {"tomatoes": 7}
	t.eq(Stocking.sources(land.state, held).has("tomatoes"), false, "all held leaves none")
	held = Stocking.no_holds()
	held.skip[back] = 30.0
	t.eq(Stocking.sources(land.state, held).has("tomatoes"), false, "a skipped build drops out")


func test_guarded_is_a_kitchens_stash(t):
	shop()
	var stash := back_crate(Vector2i(24, 14))
	fill(stash, {"tomatoes": 6, "wood": 4})
	t.eq(Zones.zone_of(land.state, stash), 0, "")
	t.eq(Stocking.guarded(land.state), {stash: {"tomatoes": zone}}, "tomatoes are the kitchen's, wood isn't")
	t.eq(Stocking.guarded(land.state).has(back), false, "a crate out of the table's reach isn't")
	land.set_build(board, {"is_open": false})
	t.eq(Stocking.guarded(land.state), {}, "with the board closed they're free")


func test_uses_lists_menu_ingredients_and_sign_goods(t):
	shop()
	sign_selling("pumpkins")
	t.eq(Stocking.uses(land.state, zone), {"lettuces": true, "tomatoes": true, "radishes": true, "pumpkins": true}, "short or not")
	land.set_build(board, {"is_open": false})
	t.eq(Stocking.uses(land.state, zone), {"pumpkins": true}, "a closed board's dishes aren't used")
