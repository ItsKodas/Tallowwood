extends "res://tests/helper.gd"

# Saves from before zones: they open with shops round their signs, counters and bells, the storage that sold going on
# selling, and private storage kept out. Each old save is built by hand, with no zones in it, and then opened.


# Cleared land with nothing built on it, and no zones yet, as a save from before them.
func old() -> Dictionary:
	var state: Dictionary = Homestead.start(7).state
	for field in ["zones", "kept_out", "next_zone"]:
		state.erase(field)
	state.wild = {}
	state.builds = {}
	state.next_id = 1
	return state


# Finished, unless more says otherwise. Gives its id.
func put(state: Dictionary, what: String, cell: Vector2i, more := {}) -> int:
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	if what == "sign":
		build.sells = []
	return put_whole(state, build.merged(more, true))


# Something that sits anywhere or rides, finished.
func put_whole(state: Dictionary, build: Dictionary) -> int:
	var id: int = state.next_id
	if Things.BUILDS[build.what].has("slots") and not build.has("slots"):
		build.slots = Bag.empty(Things.BUILDS[build.what].slots)
	state.builds[id] = build.merged({"left": 0})
	state.next_id += 1
	return id


# Fills its first slots with these: {item: how many}.
func stock(state: Dictionary, id: int, goods: Dictionary) -> void:
	var slots: Array = state.builds[id].slots
	var i := 0
	for item in goods:
		slots[i] = {"item": item, "count": goods[item]}
		i += 1


func open(state: Dictionary) -> void:
	land = Homestead.new(state, {})


func zone_of(id: int) -> int:
	return Zones.zone_of(land.state, id)


func zone_ids() -> Array:
	var out: Array = land.state.zones.keys()
	out.sort()
	return out


# What drivers could buy before zones, with nothing kept back: {item: [storage]} for each finished sign's goods, in
# storage within 10 of it that wasn't private, lowest id first.
func offered_before(state: Dictionary) -> Dictionary:
	var found := {}
	for sign in state.builds.values():
		if sign.what != "sign" or sign.left > 0:
			continue
		for id in state.builds:
			var build: Dictionary = state.builds[id]
			if not build.has("slots") or build.left > 0 or build.get("is_private", false) or Things.is_loose(build.what):
				continue
			if Plot.far_from(Plot.middle_of(sign), Plot.area(build)) > Homestead.SELLS_WITHIN:
				continue
			for item in sign.sells:
				if Bag.count(build.slots, item) > 0:
					found.get_or_add(item, {})[id] = true
	return _sorted(found)


# Each old sign's goods on an honesty box just behind it, as if someone put one there after loading: signs don't sell now.
func box_behind_each_sign() -> void:
	for id: int in land.state.builds.keys():
		var build: Dictionary = land.state.builds[id]
		if build.what == "sign" and not build.get("sells", []).is_empty():
			till_selling(build.sells, build.cell + Vector2i(0, 1))


func offered_now() -> Dictionary:
	var found := {}
	var offer := Homestead.on_offer(land.state)
	for item in offer:
		for id in offer[item]:
			found.get_or_add(item, {})[id] = true
	return _sorted(found)


func _sorted(found: Dictionary) -> Dictionary:
	var out := {}
	var items := found.keys()
	items.sort()
	for item in items:
		var ids: Array = found[item].keys()
		ids.sort()
		out[item] = ids
	return out


# [item, storage] pairs on offer before that aren't now.
func stopped(before: Dictionary, now: Dictionary) -> Array:
	var out := []
	for item in before:
		for id in before[item]:
			if not id in now.get(item, []):
				out.append([item, id])
	return out


# Each zone's tiles, sorted, and the zones sorted by their first tile, so they can be compared whatever their ids.
func zone_shapes() -> Array:
	var out := []
	for zone in land.state.zones.values():
		var cells: Array = zone.cells.keys()
		cells.sort()
		out.append(cells)
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


func test_an_old_save_keeps_its_promise(t):
	var state := old()
	# Middles at (11, 0.5) and (29, 0.5): 18 apart, so two zones.
	var wood_sign := put(state, "sign", Vector2i(10, 0), {"sells": ["wood"]})
	var pumpkin_sign := put(state, "sign", Vector2i(28, 0), {"sells": ["pumpkins"]})
	# 9 from the wood sign and 8 from the pumpkin sign, with goods for both.
	var shared := put(state, "crate", Vector2i(20, 1))
	stock(state, shared, {"wood": 5, "pumpkins": 5})
	var private := put(state, "crate", Vector2i(13, 1), {"is_private": true})
	stock(state, private, {"wood": 5})
	# About 9 from the wood sign, and nowhere near the other.
	var nine := put(state, "crate", Vector2i(1, 3))
	stock(state, nine, {"wood": 5})
	# Nearest the wood sign, but within 10 of the pumpkin sign.
	var pumpkins := put(state, "crate", Vector2i(19, 3))
	stock(state, pumpkins, {"pumpkins": 5})
	state.keeps = {}
	var before := offered_before(state)
	t.eq(before, {"pumpkins": [shared, pumpkins], "wood": [shared, nine]}, "what sold before zones")
	open(state)
	t.eq(zone_ids(), [1, 2], "a zone for each sign")
	t.ok(zone_of(wood_sign) != zone_of(pumpkin_sign), "")
	box_behind_each_sign()
	var now := offered_now()
	t.ok(now.values().all(func(ids): return not private in ids), "nothing private starts selling: %s" % now)
	t.eq(zone_of(private), 0, "the private crate's in the back store")
	t.ok(Plot.cells_of(state.builds[private]).all(func(cell): return land.state.kept_out.has(cell)), "and kept out")
	t.eq(stopped(before, now), [["wood", shared]], "nothing stops but the crate with goods for both signs, which sells at only one")
	t.ok(now.pumpkins.has(shared), "the shared crate still sells at the nearer sign")
	t.eq([zone_of(shared), zone_of(pumpkins), zone_of(nine)], [zone_of(pumpkin_sign), zone_of(pumpkin_sign), zone_of(wood_sign)], "")


func test_an_old_save_with_signs_side_by_side_keeps_selling(t):
	var state := old()
	var signs := [
		put(state, "sign", Vector2i(10, 0), {"sells": ["wood"]}),
		put(state, "sign", Vector2i(13, 0), {"sells": ["stone"]}),
		put(state, "sign", Vector2i(16, 0), {"sells": ["pumpkins"]}),
	]
	var crates := []
	for each in [[Vector2i(9, 3), {"wood": 5, "stone": 5}], [Vector2i(14, 3), {"stone": 5, "pumpkins": 5}],
			[Vector2i(19, 2), {"pumpkins": 5, "wood": 5}], [Vector2i(6, 1), {"wood": 5}], [Vector2i(22, 4), {"stone": 5}],
			[Vector2i(12, 6), {"pumpkins": 3, "wood": 3, "stone": 3}]]:
		var crate := put(state, "crate", each[0])
		stock(state, crate, each[1])
		crates.append(crate)
	state.keeps = {}
	var before := offered_before(state)
	t.eq(before.keys(), ["pumpkins", "stone", "wood"], "")
	open(state)
	t.eq(zone_ids(), [1], "signs side by side are one shop")
	t.eq(signs.map(zone_of), [1, 1, 1], "")
	t.eq(crates.map(zone_of), [1, 1, 1, 1, 1, 1], "")
	box_behind_each_sign()
	t.eq(stopped(before, offered_now()), [], "every good in every crate still sells")


func test_an_old_kitchen_goes_with_its_counter(t):
	var state := old()
	var a := put(state, "sign", Vector2i(0, 0), {"sells": ["wood"]})
	var b := put(state, "sign", Vector2i(18, 0), {"sells": ["wood"]})
	var counter := put_whole(state, Plot.anywhere("counter", Vector2(19.0, 6.5), 0))
	var fridge := put_whole(state, Plot.anywhere("fridge", Vector2(9.5, 3.4), 0))
	t.eq([snappedf(Plot.middle_of(state.builds[fridge]).distance_to(Plot.middle_of(state.builds[a])), 1.0),
		snappedf(Plot.middle_of(state.builds[fridge]).distance_to(Plot.middle_of(state.builds[counter])), 1.0)], [9.0, 10.0], "the layout")
	t.ok(Plot.far_from(Plot.middle_of(state.builds[a]), Plot.area(state.builds[fridge])) <= Homestead.SELLS_WITHIN, "within 10 of sign A")
	open(state)
	t.ok(zone_of(a) != 0 and zone_of(b) != 0 and zone_of(a) != zone_of(b), "the signs are apart")
	t.eq(zone_of(counter), zone_of(b), "the counter goes with the sign by it")
	t.eq(zone_of(fridge), zone_of(counter), "the fridge goes with its counter, not the nearer sign")
	# A counter with no sign at all.
	state = old()
	var alone := put(state, "counter", Vector2i(40, 30))
	# Made private, which a fridge could be. It only ever held dishes, so it never sold.
	var cold := put(state, "fridge", Vector2i(42, 30), {"is_private": true})
	var table := put(state, "prep_table", Vector2i(40, 32))
	open(state)
	t.eq(zone_ids(), [1], "")
	t.eq([zone_of(alone), zone_of(cold), zone_of(table)], [1, 1, 1], "a counter on its own gets a zone with its kitchen")
	t.eq(land.state.kept_out, {}, "a private fridge isn't kept out")


func test_an_old_counter_and_bell_share_a_zone(t):
	var state := old()
	var counter := put(state, "counter", Vector2i(30, 20))
	var bell := put_whole(state, Tops.riding("bell", {"ledge": Edges.between(Vector2i(36, 20), Vector2i(36, 21))}, 0))
	t.eq(snappedf(Plot.middle_of(state.builds[bell]).distance_to(Plot.middle_of(state.builds[counter])), 1.0), 6.0, "6 apart")
	var by_counter := put(state, "fridge", Vector2i(27, 22))
	var by_bell := put(state, "fridge", Vector2i(37, 16))
	open(state)
	t.eq(zone_ids(), [1], "one zone")
	t.eq([zone_of(counter), zone_of(bell), zone_of(by_counter), zone_of(by_bell)], [1, 1, 1, 1], "with both their fridges")


func test_an_old_counter_12_from_its_sign_shares_its_zone(t):
	var state := old()
	var sign := put(state, "sign", Vector2i(20, 0), {"sells": ["lettuces"]})
	var counter := put(state, "counter", Vector2i(20, 12))
	t.eq(snappedf(Plot.middle_of(state.builds[sign]).distance_to(Plot.middle_of(state.builds[counter])), 1.0), 12.0, "12 apart")
	var table := put(state, "prep_table", Vector2i(22, 13))
	var crate := put(state, "crate", Vector2i(23, 2))
	stock(state, crate, {"lettuces": 5})
	open(state)
	t.eq(zone_ids(), [1], "")
	t.eq([zone_of(sign), zone_of(counter), zone_of(table), zone_of(crate)], [1, 1, 1, 1], "")


func test_a_zone_made_after_loading_gets_a_fresh_id(t):
	var state := old()
	put(state, "sign", Vector2i(10, 0))
	put(state, "sign", Vector2i(40, 0))
	open(state)
	t.eq([zone_ids(), land.state.next_zone], [[1, 2], 3], "")
	t.eq(land.state.zones.values().map(func(zone): return [zone.name, zone.by, zone.is_auto, zone.is_painted]),
		[["Shop 1", "", true, false], ["Shop 2", "", true, false]], "made by the game itself")
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": Tills.BOX, "cell": Vector2i(70, 0), "turn": 0, "left": 0, "till": Tills.only([])}})
	t.eq([zone_ids(), zone_of(id), land.state.zones[3].name], [[1, 2, 3], 3, "Shop 3"], "")


func test_unfinished_signs_and_counters_make_no_zones(t):
	var state := old()
	put(state, "sign", Vector2i(10, 0), {"left": 4, "sells": ["wood"]})
	put(state, "counter", Vector2i(30, 20), {"left": 2})
	var crate := put(state, "crate", Vector2i(12, 2))
	stock(state, crate, {"wood": 5})
	open(state)
	t.eq([land.state.zones, land.state.kept_out, land.state.next_zone, zone_of(crate)], [{}, {}, 1, 0], "")


# The promise's land, with a kitchen and a crate exactly as far from both signs.
func _shuffled_land(order: Array, has_tie := false) -> Dictionary:
	var builds := [
		{"what": "sign", "cell": Vector2i(10, 0), "sells": ["wood"]},
		{"what": "sign", "cell": Vector2i(28, 0), "sells": ["pumpkins", "wood"]},
		{"what": "crate", "cell": Vector2i(20, 1), "slots": [{"item": "wood", "count": 5}, {"item": "pumpkins", "count": 5}, null, null]},
		{"what": "crate", "cell": Vector2i(13, 1), "is_private": true, "slots": [{"item": "wood", "count": 5}, null, null, null]},
		{"what": "crate", "cell": Vector2i(1, 3), "slots": [{"item": "wood", "count": 5}, null, null, null]},
		{"what": "crate", "cell": Vector2i(19, 3), "slots": [{"item": "pumpkins", "count": 5}, null, null, null]},
		{"what": "counter", "cell": Vector2i(29, 8)},
		{"what": "fridge", "cell": Vector2i(25, 10)},
		{"what": "prep_table", "cell": Vector2i(31, 11)},
		{"what": "counter", "cell": Vector2i(60, 30)},
		{"what": "fridge", "cell": Vector2i(62, 31)},
	]
	if has_tie:
		# 8 from each sign.
		builds.append({"what": "shelves", "cell": Vector2i(19, 6), "slots": [{"item": "wood", "count": 5}, null, null, null, null, null, null, null]})
	var state := old()
	for i in order.size():
		var build: Dictionary = builds[order[i]].merged({"turn": 0, "left": 0})
		if Things.BUILDS[build.what].has("slots") and not build.has("slots"):
			build.slots = Bag.empty(Things.BUILDS[build.what].slots)
		state.builds[i + 1] = build
	state.next_id = order.size() + 1
	return state


func test_old_zones_dont_depend_on_build_order(t):
	var in_order := range(12)
	open(_shuffled_land(in_order, true))
	var zones: Dictionary = land.state.zones.duplicate(true)
	t.eq(zones.size(), 3, "")
	# The same ids, found the other way round.
	var state := _shuffled_land(in_order, true)
	var backwards := {}
	var ids: Array = state.builds.keys()
	ids.reverse()
	for id in ids:
		backwards[id] = state.builds[id]
	state.builds = backwards
	open(state)
	t.eq(land.state.zones, zones, "the same zones, ids and all")
	open(_shuffled_land(range(11)))
	var shapes := zone_shapes()
	for order in [[10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0], [6, 2, 9, 0, 4, 10, 1, 7, 3, 8, 5], [3, 7, 1, 10, 5, 0, 8, 2, 6, 9, 4]]:
		open(_shuffled_land(order))
		t.eq(zone_shapes(), shapes, "with the ids shuffled %s" % [order])


func test_an_old_save_may_have_more_than_8_zones(t):
	var state := old()
	for x in [0, 15, 30, 45, 60, 75]:
		put(state, "sign", Vector2i(x, 0))
	for cell in [Vector2i(10, 30), Vector2i(45, 30), Vector2i(75, 50)]:
		put(state, "counter", cell)
	open(state)
	t.eq(zone_ids(), [1, 2, 3, 4, 5, 6, 7, 8, 9], "nine zones")
	t.eq(land.state.next_zone, 10, "")
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "counter", "cell": Vector2i(40, 55), "turn": 0, "left": 0}})
	t.eq([land.state.zones.size(), zone_of(id)], [9, 0], "a new one waits")


func test_old_signs_side_by_side_make_fewer_zones(t):
	var state := old()
	var signs := []
	for first in [1, 22, 43, 64]:
		for i in 3:
			signs.append(put(state, "sign", Vector2i(first + i * 3, 0)))
	open(state)
	t.eq(zone_ids(), [1, 2, 3, 4], "four zones for four groups")
	t.eq(signs.map(zone_of), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4], "")


func test_a_crate_built_beside_an_old_sign_afterwards_sells(t):
	var state := old()
	var sign := put(state, "sign", Vector2i(20, 0), {"sells": ["wood"]})
	open(state)
	box_behind_each_sign()
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(24, 3), "turn": 0, "left": 0,
		"slots": [{"item": "wood", "count": 5}, null, null, null]}})
	t.eq(zone_of(id), zone_of(sign), "it joins the old sign's zone")
	t.eq(Homestead.on_offer(land.state), {"wood": [id]}, "and sells")


func test_old_plank_stockpiles_arent_kept_out(t):
	var state := old()
	var sign := put(state, "sign", Vector2i(20, 0), {"sells": ["wood"]})
	# Private by default.
	var planks := put(state, "planks_stockpile", Vector2i(23, 3))
	# Private by choice.
	var wood := put(state, "wood_stockpile", Vector2i(14, 3), {"is_private": true})
	stock(state, wood, {"wood": 50})
	open(state)
	t.ok(not land.state.builds[planks].has("is_private"), "nothing's private once it's sorted")
	t.ok(not Plot.cells_of(land.state.builds[planks]).any(func(cell): return land.state.kept_out.has(cell)), "planks aren't kept out")
	t.eq(zone_of(planks), zone_of(sign), "so they're in the shop")
	t.ok(Plot.cells_of(land.state.builds[wood]).all(func(cell): return land.state.kept_out.has(cell)), "wood made private is")
	t.eq(zone_of(wood), 0, "")
	t.eq(Homestead.on_offer(land.state), {}, "")


# A shop bigger than 600 tiles, from a big old diner, rubbed out all at once, still fits in one message.
func test_a_big_old_zone_rubbed_out_fits_one_message(t):
	var state := old()
	for y in [20, 27]:
		for x in range(3, 81, 7):
			put(state, "counter", Vector2i(x, y))
	open(state)
	t.eq(zone_ids(), [1], "")
	t.ok(land.state.zones[1].cells.size() > Zones.MOST_TILES, "over 600 tiles: %d" % land.state.zones[1].cells.size())
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START_SPOTS[0])
	land.take_changes()
	t.eq(land.request(SAM, "zone_paint", {"id": 1, "from": Vector2i.ZERO, "to": Plot.SIZE - Vector2i.ONE, "is_on": false}), "", "")
	var changes := land.take_changes().filter(func(change): return change.do == "zone_cells")
	t.eq(changes.size(), 1, "")
	t.ok(Messages.fits("changes", {"changes": changes}), "")
	t.eq(land.state.zones[1].cells.size(), 0, "")
