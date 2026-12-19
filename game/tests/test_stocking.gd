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


# A crate put down and rubbed out of its zone, so it's in the back store.
func back_crate(cell: Vector2i) -> int:
	var id := put("crate", cell)
	if Zones.zone_of(land.state, id) != 0:
		paint(cell, false)
	return id


# An honesty box that lists just this.
func box_selling(item: String, cell := Vector2i(24, 4)) -> int:
	return till_selling([item], cell)


func test_menus_go_by_zone(t):
	shop()
	t.eq(Stocking.menus(land.state), {zone: ["garden_salad"]}, "the counter's list is under its zone")
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	t.eq(Stocking.menus(land.state), {}, "a closed counter adds nothing")
	land.request(SAM, "till_open", {"id": counter, "is_open": true})
	# A counter 5 tiles along, in a zone painted for it, and a board between the two.
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	var other_zone: int = land.state.next_zone - 1
	t.eq(land.request(SAM, "zone_paint", {"id": other_zone, "from": Vector2i(28, 5), "to": Vector2i(30, 10), "is_on": true}), "", "")
	var other := put("counter", Vector2i(28, 8), {"till": only(["fruit_cup"])})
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
	t.ok(places.is_read_only() and places.reach.is_read_only() and places.back.is_read_only() and places.serving.is_read_only(), "the cache")
	t.ok(places.serving.all(func(one): return one.is_read_only()), "each serving spot")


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
	var box := box_selling("pumpkins")
	t.eq(Zones.zone_of(land.state, box), zone, "")
	t.eq(Zones.zone_of(land.state, crate_in), zone, "")
	land.state.keeps["pumpkins"] = 40
	var tills := func() -> Array: return Stocking.needs(land.state).filter(func(one): return one.kind == "till")
	fill(crate_in, {"pumpkins": 30})
	t.eq(tills.call(), [{"zone": zone, "kind": "till", "tier": 1, "first": true, "item": "pumpkins", "short": 30, "have": 30, "dish": ""}], "sold out: 30 is under the 40 kept")
	fill(crate_in, {"pumpkins": 45})
	t.eq(tills.call(), [{"zone": zone, "kind": "till", "tier": 2, "first": false, "item": "pumpkins", "short": 15, "have": 45, "dish": ""}], "")
	fill(crate_in, {"pumpkins": 60})
	t.eq(tills.call(), [], "a stack above what's kept is enough")


func test_zones_with_no_shop_have_no_needs(t):
	start([SAM])
	clear_land()
	var crate := put("crate", Vector2i(22, 11))
	t.eq(land.request(SAM, "zone", {"do": "make", "id": 0, "name": ""}), "", "")
	var id: int = land.state.next_zone - 1
	t.eq(land.request(SAM, "zone_paint", {"id": id, "from": Vector2i(22, 11), "to": Vector2i(22, 11), "is_on": true}), "", "")
	t.eq(Zones.zone_of(land.state, crate), id, "a painted zone with a crate")
	t.eq(Stocking.needs(land.state), [], "and no till")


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
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	t.eq(Stocking.guarded(land.state), {}, "with the counter closed they're free")


func test_a_tills_items_are_stocked(t):
	shop()
	fill(back, {"tomatoes": 10})
	land.request(SAM, "till_sells", {"id": counter, "what": "tomatoes", "is_on": true})
	var tomatoes: Array = Stocking.needs(land.state).filter(func(n): return n.kind == "till" and n.item == "tomatoes")
	t.eq([tomatoes.size(), tomatoes[0].tier], [1, 1], "sold out, so first")


func test_everything_here_adds_no_till_needs(t):
	shop()
	till_selling([], Vector2i(24, 11))
	t.eq(Stocking.needs(land.state).filter(func(n): return n.kind == "till"), [], "")


func test_uses_lists_menu_ingredients_and_till_goods(t):
	shop()
	box_selling("pumpkins")
	t.eq(Stocking.uses(land.state, zone), {"lettuces": true, "tomatoes": true, "radishes": true, "pumpkins": true}, "short or not")
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	t.eq(Stocking.uses(land.state, zone), {"pumpkins": true}, "a closed counter's dishes aren't used")


# Planning a trip.

const FROM := Vector2(30.5, 5.5)

var stall_crate := 0
var other_counter := 0
var other_crate := 0


# A stall far from the kitchen: an honesty box selling these, in a zone of its own, and a crate beside it. Gives the
# stall's zone.
func stall(sells: Array, cell := Vector2i(50, 20)) -> int:
	var box := till_selling(sells, cell)
	stall_crate = put("crate", cell + Vector2i(0, 2))
	var id := Zones.zone_of(land.state, box)
	assert(id != 0 and id != zone and Zones.zone_of(land.state, stall_crate) == id)
	return id


# A second kitchen like the first, 30 tiles further from the road, with a crate beside its table. Gives its zone.
func second_kitchen() -> int:
	put("prep_table", Vector2i(20, 39))
	put("fridge", Vector2i(20, 40))
	other_counter = put("counter", Vector2i(23, 38), {"till": only(["garden_salad"])})
	var serves := other_counter
	other_crate = put("crate", Vector2i(22, 41))
	var id := Zones.zone_of(land.state, serves)
	assert(id != 0 and id != zone and Zones.zone_of(land.state, other_crate) == id)
	assert(Stocking.menus(land.state).get(id, []) == ["garden_salad"])
	return id


func no_menu() -> void:
	land.request(SAM, "till_open", {"id": counter, "is_open": false})


# The trip's goods moved straight from its pick-ups to its drops, as if it had been walked.
func carry_out(trip: Dictionary) -> void:
	for pick in trip.pickups:
		var slots: Array = land.state.builds[pick.id].slots.duplicate(true)
		assert(Bag.take(slots, pick.item, pick.many) == pick.many)
		land.set_build(pick.id, {"slots": slots})
	for drop in trip.drops:
		var slots: Array = land.state.builds[drop.id].slots.duplicate(true)
		assert(Bag.put(slots, drop.item, drop.many) == 0)
		land.set_build(drop.id, {"slots": slots})


# The trip's goods and room held, as the Stocker walking it would hold them.
func hold(trip: Dictionary, held: Dictionary) -> void:
	for pick in trip.pickups:
		var at: Dictionary = held.from.get_or_add(pick.id, {})
		at[pick.item] = at.get(pick.item, 0) + pick.many
	for drop in trip.drops:
		var at: Dictionary = held.into.get_or_add(drop.id, {})
		at[drop.item] = at.get(drop.item, 0) + drop.many


# The different items in these pick-ups or drops, in the order they first come.
func items_of(list: Array) -> Array:
	var out := []
	for one in list:
		if not one.item in out:
			out.append(one.item)
	return out


# How many in these pick-ups or drops, of this item, and at this build if one's given.
func many_of(list: Array, item: String, id := 0) -> int:
	return list.reduce(func(sum, one): return sum + (one.many if one.item == item and (id == 0 or one.id == id) else 0), 0)


func plan(held := Stocking.no_holds()) -> Dictionary:
	return Stocking.plan(land.state, FROM, held)


func test_menu_ingredients_come_first(t):
	shop()
	box_selling("wood")
	fill(crate_in, {"wood": 10})
	fill(back, {"lettuces": 20, "tomatoes": 20, "radishes": 20, "wood": 20})
	var trip := plan()
	t.eq(trip.zone, zone, "")
	var items := items_of(trip.drops)
	items.sort()
	t.eq(items, ["lettuces", "radishes", "tomatoes"], "the salad's three, and the wood waits for the next trip")
	t.ok(trip.drops.all(func(drop): return drop.kind == "menu"), "")
	carry_out(trip)
	t.eq(items_of(plan().drops), ["wood"], "then the wood")


func test_a_one_crate_kitchen_gets_every_ingredient(t):
	shop()
	var more := put("crate", Vector2i(62, 40))
	fill(back, {"lettuces": 40, "tomatoes": 40})
	fill(more, {"radishes": 40})
	t.eq(Stocking.reach(land.state, zone).filter(func(id): return land.state.builds[id].what != "fridge"), [crate_in], "the only storage in reach")
	var trip := plan()
	for item in ["lettuces", "tomatoes", "radishes"]:
		t.ok(many_of(trip.drops, item, crate_in) >= 2, "%s: %s" % [item, trip.drops])
	t.ok(trip.drops.all(func(drop): return drop.id == crate_in), "all into the crate")


func test_a_one_crate_kitchen_leaves_room_for_the_fourth_thing(t):
	shop()
	box_selling("pumpkins")
	var more := put("crate", Vector2i(62, 40))
	fill(back, {"lettuces": 40, "tomatoes": 40})
	fill(more, {"radishes": 40, "pumpkins": 40})
	for i in 2:
		var trip := plan()
		if trip.is_empty():
			break
		t.eq(trip.zone, zone, "")
		carry_out(trip)
	for item in ["lettuces", "tomatoes", "radishes", "pumpkins"]:
		t.ok(Bag.count(land.state.builds[crate_in].slots, item) > 0, "%s: %s" % [item, land.state.builds[crate_in].slots])


func test_a_sold_out_till_comes_before_a_kitchen_top_up(t):
	shop()
	var stall_zone := stall(["pumpkins"])
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 2})
	fill(back, {"lettuces": 20, "tomatoes": 20, "pumpkins": 20})
	t.eq(plan().zone, stall_zone, "one thing sold out comes before two to top up")
	fill(crate_in, {"radishes": 2})
	t.eq(plan().zone, zone, "two things it can't make a lot without come before one sold out")


func test_a_trip_fills_the_room_up_to_six_stacks(t):
	shop()
	no_menu()
	box_selling("pumpkins")
	var shelves := put("shelves", Vector2i(26, 10))
	t.eq(Zones.zone_of(land.state, shelves), zone, "")
	var stores := [put("shelves", Vector2i(60, 30)), put("shelves", Vector2i(60, 33)), put("shelves", Vector2i(60, 36))]
	fill(stores[0], {"pumpkins": 80})
	fill(stores[1], {"pumpkins": 80})
	fill(stores[2], {"pumpkins": 40})
	var trip := plan()
	t.eq(many_of(trip.pickups, "pumpkins"), 120, "")
	t.eq(many_of(trip.drops, "pumpkins"), 120, "")
	t.eq(Stocking.stacks_of({"pumpkins": many_of(trip.pickups, "pumpkins")}), 6, "")
	t.eq(Stocking.stacks_of({"pumpkins": 21, "wood": 20, "bell": 2}), 5, "")


func test_brings_a_full_stack_above_the_kept_amount(t):
	shop()
	no_menu()
	box_selling("pumpkins")
	land.state.keeps["pumpkins"] = 40
	fill(crate_in, {"pumpkins": 30})
	put("shelves", Vector2i(26, 10))
	var store := put("shelves", Vector2i(60, 30))
	fill(store, {"pumpkins": 100})
	var trip := plan()
	t.ok(many_of(trip.pickups, "pumpkins") >= 30, "%s" % [trip])
	carry_out(trip)
	var stock: int = Tills.shop_storage(land.state, zone).reduce(func(sum, id): return sum + Bag.count(land.state.builds[id].slots, "pumpkins"), 0)
	t.ok(stock >= 60, "40 kept and a stack to sell")


func test_anything_storage_is_only_filled_with_needs(t):
	shop()
	no_menu()
	put("shelves", Vector2i(26, 10))
	fill(back, {"wood": 80})
	t.eq(plan(), {}, "nothing short, so no firewood in the shop")


func test_set_up_storage_fills_until_full(t):
	shop()
	no_menu()
	box_selling("pumpkins")
	var shelves := put("shelves", Vector2i(26, 10))
	fill(shelves, {"pumpkins": 40})
	land.set_build(crate_in, {"takes": {"tags": ["Wood"], "items": []}})
	var more := put("crate", Vector2i(62, 40))
	fill(back, {"wood": 60})
	fill(more, {"wood": 40})
	var trip := plan()
	t.eq(trip.drops, [{"id": crate_in, "item": "wood", "many": 80, "kind": "fill"}], "")
	t.eq(many_of(trip.pickups, "wood"), 80, "")


func test_another_zones_needs_are_left_alone(t):
	shop()
	no_menu()
	land.set_build(crate_in, {"takes": {"tags": ["Produce"], "items": []}})
	var kitchen_b := second_kitchen()
	fill(other_crate, {"lettuces": 2, "radishes": 2})
	fill(back, {"tomatoes": 40})
	var trip := plan()
	t.eq(trip.zone, kitchen_b, "the kitchen short of tomatoes")
	for i in 4:
		if trip.is_empty():
			break
		t.eq(many_of(trip.drops, "tomatoes", crate_in), 0, "the Produce crate isn't filled with what the kitchen uses")
		carry_out(trip)
		trip = plan()
	t.eq(Bag.count(land.state.builds[crate_in].slots, "tomatoes"), 0, "")


func test_a_need_with_no_source_is_skipped(t):
	shop()
	no_menu()
	box_selling("loaves")
	till_selling(["wood"], Vector2i(24, 1))
	fill(back, {"wood": 20})
	t.eq(items_of(plan().drops), ["wood"], "no loaves anywhere, so the wood")


func test_a_full_shop_doesnt_hold_up_another(t):
	shop()
	no_menu()
	box_selling("stone")
	fill(crate_in, {"tomatoes": 80})
	var stall_zone := stall(["wood"])
	fill(stall_crate, {"wood": 2})
	fill(back, {"stone": 20, "wood": 20})
	var trip := plan()
	t.eq(trip.zone, stall_zone, "the full shop's sold out of stone, but the stall has room")
	t.eq(items_of(trip.drops), ["wood"], "")


func test_the_zone_with_fewer_but_no_room_gives_way(t):
	shop()
	no_menu()
	box_selling("tomatoes")
	fill(crate_in, {"wood": 80})
	var stall_zone := stall(["tomatoes"])
	fill(stall_crate, {"tomatoes": 5})
	fill(back, {"tomatoes": 10})
	var trip := plan()
	t.eq(trip.zone, stall_zone, "")
	t.eq(many_of(trip.drops, "tomatoes"), 10, "")


func test_never_from_a_zone(t):
	shop()
	no_menu()
	box_selling("tomatoes")
	stall(["tomatoes"])
	fill(stall_crate, {"tomatoes": 40})
	t.eq(plan(), {}, "the stall's tomatoes are the stall's")


func test_never_from_what_the_table_already_reaches(t):
	shop()
	fill(crate_in, {"lettuces": 2, "tomatoes": 2})
	var near := back_crate(Vector2i(24, 14))
	t.ok(near in Stocking.reach(land.state, zone), "")
	fill(near, {"radishes": 1})
	fill(back, {"radishes": 20})
	var trip := plan()
	t.eq(items_of(trip.pickups), ["radishes"], "")
	t.ok(trip.pickups.all(func(pick): return pick.id == back), "from the far crate: %s" % [trip.pickups])


func test_another_kitchens_stash_is_left_alone(t):
	shop()
	var stash := back_crate(Vector2i(24, 14))
	fill(stash, {"tomatoes": 20, "lettuces": 2, "radishes": 2})
	t.eq(Stocking.needs(land.state), [], "the kitchen has all it needs")
	stall(["tomatoes"])
	t.eq(Stocking.sources(land.state, Stocking.no_holds()).keys().size(), 3, "")
	t.eq(plan(), {}, "the kitchen's tomatoes stay by its table")


func test_a_fill_leaves_the_kitchens_own_stash(t):
	shop()
	var stash := back_crate(Vector2i(24, 14))
	fill(stash, {"tomatoes": 20, "lettuces": 2, "radishes": 2})
	t.eq(Stocking.guarded(land.state).get(stash, {}).get("tomatoes"), zone, "the kitchen's own stash")
	var far := put("crate", Vector2i(60, 12))
	paint(Vector2i(60, 12), true)
	t.eq(Zones.zone_of(land.state, far), zone, "")
	t.ok(not far in Stocking.reach(land.state, zone), "too far from the table to cook from")
	land.set_build(far, {"takes": {"tags": ["Produce"], "items": []}})
	t.eq(Stocking.needs(land.state), [], "the kitchen has all it needs")
	t.eq(plan(), {}, "the stash stays by the table, not in a crate it can't cook from")


func test_a_till_leaves_its_own_kitchens_stash(t):
	shop()
	var stash := back_crate(Vector2i(24, 14))
	fill(stash, {"tomatoes": 20, "lettuces": 2, "radishes": 2})
	t.eq(Stocking.guarded(land.state).get(stash, {}).get("tomatoes"), zone, "")
	box_selling("tomatoes")
	t.ok(Stocking.needs(land.state).any(func(need): return need.kind == "till" and need.item == "tomatoes"), "the box is short")
	t.eq(plan(), {}, "only the kitchen's menu may use its stash")


func test_a_rubbed_out_shed_stocks_another_shop(t):
	shop()
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	var box := till_selling(["wood"], Vector2i(30, 3))
	t.eq(Zones.zone_of(land.state, box), zone, "")
	var shed := put("shelves", Vector2i(38, 3))
	t.eq(Zones.zone_of(land.state, shed), zone, "the shelves join the shop")
	paint(Vector2i(38, 3), false)
	paint(Vector2i(39, 3), false)
	t.eq(Zones.zone_of(land.state, shed), 0, "rubbed out by hand")
	t.ok(not shed in Stocking.reach(land.state, zone), "too far from the table to cook from")
	fill(shed, {"tomatoes": 40})
	var stall_zone := stall(["tomatoes"])
	var trip := plan()
	t.eq(trip.zone, stall_zone, "")
	t.eq(trip.pickups.map(func(pick): return pick.id), [shed], "")
	t.eq(Stocking.note(land.state, stall_zone), "%s is short: 20 tomatoes. 40 on the shelves by the road." % land.state.zones[stall_zone].name,
		"the note names the shed")
	# A crate marked "Not for sale" is back store just the same.
	fill(shed, {})
	var crate := put("crate", Vector2i(38, 5))
	t.eq(Zones.zone_of(land.state, crate), zone, "")
	t.eq(land.request(SAM, "not_for_sale", {"id": crate}), "", "")
	t.eq(Zones.zone_of(land.state, crate), 0, "")
	fill(crate, {"tomatoes": 40})
	trip = plan()
	t.eq(trip.zone, stall_zone, "")
	t.eq(trip.pickups.map(func(pick): return pick.id), [crate], "")


func test_ingredients_go_where_the_table_reaches(t):
	shop()
	var far := put("crate", Vector2i(60, 12))
	paint(Vector2i(60, 12), true)
	t.eq(Zones.zone_of(land.state, far), zone, "")
	t.ok(not far in Stocking.reach(land.state, zone), "")
	fill(back, {"lettuces": 20, "tomatoes": 20, "radishes": 20})
	var trip := plan()
	t.ok(not trip.drops.is_empty(), "")
	t.ok(trip.drops.all(func(drop): return drop.id == crate_in), "into the crate by the table: %s" % [trip.drops])
	fill(crate_in, {"wood": 80})
	t.eq(plan(), {}, "the crate by the table is full, so nothing's carried to the far one")


func test_till_goods_go_nearest_the_till(t):
	shop()
	no_menu()
	box_selling("pumpkins")
	var near := put("crate", Vector2i(27, 4))
	t.eq(Zones.zone_of(land.state, near), zone, "")
	var store := put("shelves", Vector2i(60, 30))
	fill(store, {"pumpkins": 120})
	var trip := plan()
	t.eq(trip.drops[0].id, near, "")
	t.eq(many_of(trip.drops, "pumpkins", near), 80, "the crate by the box is filled first")
	t.eq(many_of(trip.drops, "pumpkins", crate_in), 40, "then the next nearest")


func test_the_zone_with_fewer_gets_it_first(t):
	shop()
	no_menu()
	box_selling("tomatoes")
	fill(crate_in, {"tomatoes": 5})
	put("shelves", Vector2i(26, 10))
	var stall_zone := stall(["tomatoes"])
	put("shelves", Vector2i(52, 22))
	fill(back, {"tomatoes": 30})
	var held := Stocking.no_holds()
	var trip := plan(held)
	t.eq(trip.zone, stall_zone, "none at the stall, 5 in the kitchen's shop")
	t.eq(many_of(trip.pickups, "tomatoes"), 20, "the stall's shortfall, and no more")
	hold(trip, held)
	trip = plan(held)
	t.eq(trip.zone, zone, "")
	t.eq(many_of(trip.pickups, "tomatoes"), 10, "the other 10")


# Step 3 alone decides: without it the shop, short of two things, would win and take the tomatoes.
func test_the_zone_with_fewer_keeps_a_contested_item(t):
	shop()
	no_menu()
	till_selling(["tomatoes", "wood"], Vector2i(24, 4))
	fill(crate_in, {"tomatoes": 5, "wood": 5})
	var stall_zone := stall(["tomatoes"])
	fill(stall_crate, {"tomatoes": 2})
	fill(back, {"tomatoes": 20, "wood": 40})
	var needs := Stocking.needs(land.state)
	t.ok(needs.all(func(need): return need.tier == 2), "nothing sold out: %s" % [needs])
	t.eq(needs.filter(func(need): return need.zone == zone).size(), 2, "the shop is short of two things")
	var trip := plan()
	t.eq(trip.zone, stall_zone, "the stall has fewer tomatoes, so they're its; the shop is left one thing short")
	t.eq(items_of(trip.drops), ["tomatoes"], "")


func test_the_zone_missing_most_goes_first(t):
	shop()
	no_menu()
	var kitchen_b := second_kitchen()
	land.request(SAM, "till_open", {"id": other_counter, "is_open": false})
	till_selling(["wood"], Vector2i(24, 1))
	fill(crate_in, {"wood": 15})
	till_selling(["stone"], Vector2i(24, 34))
	fill(other_crate, {"stone": 2})
	var more := put("crate", Vector2i(62, 40))
	fill(back, {"wood": 40, "stone": 40})
	fill(more, {"strawberries": 40, "lettuces": 20, "tomatoes": 20})
	var store := put("crate", Vector2i(64, 40))
	fill(store, {"radishes": 20})
	t.eq(plan().zone, kitchen_b, "short 18 stone beats short 5 wood")
	land.set_build(counter, {"till": only(["fruit_cup"])})
	land.request(SAM, "till_open", {"id": other_counter, "is_open": true})
	fill(crate_in, {"wood": 15, "pineapples": 2})
	t.eq(Stocking.needs(land.state).filter(func(one): return one.zone == zone and one.kind == "menu").map(func(one): return [one.item, one.short]), [["strawberries", 8]], "")
	t.eq(plan().zone, kitchen_b, "three things short beat one")


func test_held_goods_and_room_arent_planned_twice(t):
	shop()
	no_menu()
	var shelves := put("shelves", Vector2i(26, 10))
	for id in [crate_in, shelves]:
		land.set_build(id, {"takes": {"tags": ["Wood"], "items": []}})
	var stores := [put("shelves", Vector2i(60, 30)), put("shelves", Vector2i(60, 33))]
	fill(stores[0], {"wood": 160})
	fill(stores[1], {"wood": 160})
	var room := {crate_in: 80, shelves: 160}
	var held := Stocking.no_holds()
	var first := plan(held)
	t.eq(many_of(first.drops, "wood"), 120, "")
	hold(first, held)
	var second := plan(held)
	t.eq(many_of(second.drops, "wood"), 120, "the rest of the room")
	for id in stores:
		t.ok(many_of(second.pickups, "wood", id) <= 160 - many_of(first.pickups, "wood", id), "")
	for id in room:
		t.ok(many_of(first.drops, "wood", id) + many_of(second.drops, "wood", id) <= room[id], "")
	hold(second, held)
	t.eq(plan(held), {}, "no room left that isn't held")


func test_skipped_builds_arent_planned(t):
	shop()
	no_menu()
	box_selling("pumpkins")
	var shelves := put("shelves", Vector2i(26, 10))
	var more := put("crate", Vector2i(62, 40))
	fill(back, {"pumpkins": 40})
	fill(more, {"pumpkins": 40})
	var held := Stocking.no_holds()
	held.skip[back] = 30.0
	held.skip[crate_in] = 30.0
	var trip := plan(held)
	t.ok(not trip.is_empty(), "")
	t.ok(trip.pickups.all(func(pick): return pick.id == more), "")
	t.ok(trip.drops.all(func(drop): return drop.id == shelves), "")


func test_sources_nearest_first(t):
	shop()
	no_menu()
	box_selling("pumpkins")
	var near := back_crate(Vector2i(30, 15))
	var far := back_crate(Vector2i(70, 5))
	fill(near, {"pumpkins": 20})
	fill(far, {"pumpkins": 20})
	t.ok(absf(FROM.distance_to(Plot.middle_of(land.state.builds[near])) - 10.0) < 1.0, "")
	t.ok(absf(FROM.distance_to(Plot.middle_of(land.state.builds[far])) - 40.0) < 1.0, "")
	t.eq(plan().pickups[0].id, near, "")


func test_helpers_plan_one_stack_from_within_20(t):
	shop()
	no_menu()
	box_selling("pumpkins")
	var post := Plot.middle_of(land.state.builds[counter])
	var helping := func() -> Dictionary: return Stocking.help(land.state, zone, post, post, Stocking.no_holds())
	var far := back_crate(Vector2i(49, 8))
	t.ok(Plot.far_from(post, Plot.area(land.state.builds[far])) > Stocking.HELPS_WITHIN, "")
	fill(far, {"pumpkins": 40})
	t.eq(helping.call(), {}, "25 tiles off is too far")
	var near := back_crate(Vector2i(38, 8))
	t.ok(Plot.far_from(post, Plot.area(land.state.builds[near])) <= Stocking.HELPS_WITHIN, "")
	fill(near, {"pumpkins": 40})
	var trip: Dictionary = helping.call()
	t.eq(trip.pickups.size(), 1, "")
	t.eq(trip.pickups[0].id, near, "")
	t.ok(trip.pickups[0].many <= 20 and trip.pickups[0].many > 0, "one stack")
	t.eq(items_of(trip.drops), ["pumpkins"], "")
	# With the shop's own needs met, another zone's need and a fill aren't a helper's.
	fill(crate_in, {"pumpkins": 40})
	var stall_zone := stall(["wood"])
	fill(near, {"pumpkins": 40, "wood": 20, "stone": 20})
	t.eq(plan().zone, stall_zone, "")
	t.eq(helping.call(), {}, "another zone's need")
	var shelves := put("shelves", Vector2i(26, 10))
	land.set_build(shelves, {"takes": {"tags": ["Stone"], "items": []}})
	fill(stall_crate, {"wood": 40})
	var fills := plan()
	t.eq([fills.zone, fills.drops[0].kind], [zone, "fill"], "")
	t.eq(helping.call(), {}, "a fill")


func test_planning_is_quick_on_a_full_land(t):
	full_land()
	var state := land.state
	var none := Stocking.no_holds()
	t.ok(not Stocking.plan(state, Vector2(44, 30), none).is_empty(), "")
	# The best of five, so a busy PC doesn't fail it: it's the code being timed. The bars are twice the
	# spec's budgets (20 ms cold, 5 ms warm), so another Godot running doesn't fail it; the time printed beside
	# the budget shows a slow-down.
	var cold := 1 << 30
	var warm := 1 << 30
	for i in 5:
		Zones.builds_changed()
		var began := Time.get_ticks_usec()
		Stocking.plan(state, Vector2(44, 30), none)
		cold = mini(cold, Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		Stocking.plan(state, Vector2(44, 30), none)
		warm = mini(warm, Time.get_ticks_usec() - began)
	print("  plan took %d us cold (budget 20 ms), %d us warm (budget 5 ms)" % [cold, warm])
	t.ok(cold < 40000, "cold under 40 ms: %d us" % cold)
	t.ok(warm < 10000, "warm under 10 ms: %d us" % warm)


func test_a_stocker_carries_from_a_stockpile_in_the_zone(t):
	shop()
	var pile := put("wood_stockpile", Vector2i(25, 12))
	fill(pile, {"wood": 40})
	t.eq(Zones.zone_of(land.state, pile), zone, "")
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	stocker()
	trip_done()
	var moved := Bag.count(land.state.builds[crate_in].slots, "wood")
	t.ok(moved > 0, "carried into the crate")
	t.eq(Bag.count(land.state.builds[pile].slots, "wood"), 40 - moved, "out of the stockpile")
	trip_done()
	t.eq(Bag.count(land.state.builds[pile].slots, "wood"), 40 - moved, "nothing tidied back into it")


# Another zone's stockpile is that zone's own: this zone's crate isn't stocked from it. One in the back store still is.
func test_a_stockpile_is_used_by_its_own_zone_and_the_back_store_by_all(t):
	shop()
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	land.change({"do": "zone", "id": land.state.next_zone, "zone": {"name": "Shed", "cells": {Vector2i(50, 20): true, Vector2i(51, 20): true, Vector2i(52, 20): true, Vector2i(50, 21): true, Vector2i(51, 21): true, Vector2i(52, 21): true}, "by": SAM, "is_auto": false, "is_painted": true}})
	var other := put("wood_stockpile", Vector2i(50, 20))
	fill(other, {"wood": 40})
	t.ok(Zones.zone_of(land.state, other) != zone and Zones.zone_of(land.state, other) != 0, "in another zone")
	t.eq(Stocking.sources(land.state, Stocking.no_holds()).get("wood", []).size() > 0, true, "it's a source for its own zone")
	t.eq(Stocking.plan(land.state, Vector2(30, 5), Stocking.no_holds()), {}, "nothing for this zone's crate")
	var home := put("wood_stockpile", Vector2i(70, 40))
	fill(home, {"wood": 40})
	t.eq(Zones.zone_of(land.state, home), 0, "in the back store")
	var trip := Stocking.plan(land.state, Vector2(30, 5), Stocking.no_holds())
	t.eq(trip.get("pickups", []).map(func(p): return p.id), [home], "the back store's pile is used")


# A stockpile in the back store, a whole trip: the wood ends up in the crate.
func test_a_trip_from_a_back_store_stockpile_fills_the_crate(t):
	shop()
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	var home := put("wood_stockpile", Vector2i(70, 40))
	fill(home, {"wood": 40})
	t.eq(Zones.zone_of(land.state, home), 0, "in the back store")
	stocker()
	trip_done()
	var moved := Bag.count(land.state.builds[crate_in].slots, "wood")
	t.ok(moved > 0, "wood landed in the crate")
	t.eq(Bag.count(land.state.builds[home].slots, "wood"), 40 - moved, "and left the stockpile")


# A trip planned before the stockpile's zone changed, with a pick-up from another zone's stockpile: it takes nothing.
func test_a_stale_pickup_from_another_zones_stockpile_takes_nothing(t):
	shop()
	land.change({"do": "zone", "id": land.state.next_zone, "zone": {"name": "Shed", "cells": {Vector2i(50, 20): true, Vector2i(51, 20): true, Vector2i(52, 20): true, Vector2i(50, 21): true, Vector2i(51, 21): true, Vector2i(52, 21): true}, "by": SAM, "is_auto": false, "is_painted": true}})
	var other := put("wood_stockpile", Vector2i(50, 20))
	fill(other, {"wood": 40})
	t.ok(Zones.zone_of(land.state, other) not in [0, zone], "in another zone")
	stocker()
	var walker: Dictionary = land.staff.walker_of("Mo")
	walker.loads = []
	walker.trip = {"zone": zone, "pickups": [{"id": other, "item": "wood", "many": 10}], "drops": [{"id": crate_in, "item": "wood", "many": 10, "kind": "fill"}], "stage": 0}
	land.staff.trips._pick_up(walker, walker.trip.pickups[0], land.state.builds[other])
	t.eq(walker.loads, [], "nothing picked up")
	t.eq(Bag.count(land.state.builds[other].slots, "wood"), 40, "all still there")
	var own := put("wood_stockpile", Vector2i(25, 12))
	fill(own, {"wood": 40})
	t.eq(Zones.zone_of(land.state, own), zone, "")
	land.staff.trips._pick_up(walker, {"id": own, "item": "wood", "many": 10}, land.state.builds[own])
	t.eq(Bag.count(land.state.builds[own].slots, "wood"), 30, "the trip's own zone's stockpile gives")
