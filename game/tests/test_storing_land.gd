extends "res://tests/helper.gd"

# What storage takes: setting it up on the host, keeping it in saves, and what a request can carry.

const HERE := Vector2i(23, 5)


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 5.5))


func put(what: String, cell := HERE) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build})
	return id


func set_tag(name: String, ids: Array, tag: String, is_on := true) -> String:
	return land.request(name, "takes", {"ids": ids, "tag": tag, "item": "", "is_on": is_on})


func test_one_tag_on_many_crates(t):
	begin()
	var a := put("crate", HERE)
	var b := put("crate", HERE + Vector2i(2, 0))
	var fridge := put("fridge", HERE + Vector2i(4, 0))
	t.eq(set_tag(SAM, [a, b, fridge], "Wood"), "", "")
	for id in [a, b]:
		t.eq(land.state.builds[id].get("takes"), {"tags": ["Wood"], "items": [], "by": SAM}, "crate %d" % id)
	t.ok(not land.state.builds[fridge].has("takes"), "the fridge was skipped, it can't hold Wood")


func test_two_friends_tags_both_stay(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	set_tag(JO, [id], "Wood")
	var takes: Dictionary = land.state.builds[id].takes
	t.eq([takes.tags.has("Food"), takes.tags.has("Wood"), takes.by], [true, true, JO], "")


func test_paste_replaces_and_anything_clears(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	t.eq(land.request(JO, "paste_takes", {"ids": [id], "takes": {"tags": ["Wood"], "items": []}}), "", "")
	t.eq(land.state.builds[id].takes, {"tags": ["Wood"], "items": [], "by": JO}, "replaced, not added to")
	t.eq(land.request(SAM, "paste_takes", {"ids": [id], "takes": null}), "", "")
	t.ok(not land.state.builds[id].has("takes"), "Anything erases it")
	t.eq(land.request(SAM, "paste_takes", {"ids": [id], "takes": null}), "", "again is fine")


func test_takes_follows_a_moved_crate_and_goes_with_it(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	t.eq(land.request(SAM, "move", {"id": id, "cell": Vector2i(25, 7), "turn": 0}), "", "")
	t.eq([land.state.builds[id].cell, land.state.builds[id].takes.tags], [Vector2i(25, 7), ["Food"]], "")
	land.change({"do": "build", "id": id, "build": null})
	t.ok(not land.state.builds.has(id), "taken down")
	t.eq(set_tag(SAM, [id], "Wood"), "", "a gone one is skipped")


func test_bad_takes_requests_are_refused(t):
	begin()
	var id := put("crate")
	var wall := put("wall", HERE + Vector2i(3, 0))
	var pile := put("pile", HERE + Vector2i(5, 0))
	var before: Dictionary = land.state.builds.duplicate(true)
	t.eq(set_tag(SAM, [id], "Nope"), Homestead.NONSENSE, "no such tag")
	t.eq(land.request(SAM, "takes", {"ids": [id], "tag": "", "item": "axe", "is_on": true}), "", "an axe can't go in a crate")
	var many := []
	for i in Storing.MOST_AT_ONCE + 1:
		many.append(id)
	t.eq(set_tag(SAM, many, "Food"), Homestead.NONSENSE, "one id too many")
	t.eq(land.request(SAM, "takes", {"ids": [id], "tag": "Food", "item": "", "is_on": "yes"}), Homestead.NONSENSE, "is_on a string")
	t.eq(land.request(SAM, "takes", {"ids": [id, "x"], "tag": "Food", "item": "", "is_on": true}), Homestead.NONSENSE, "an id that isn't a number")
	t.eq(land.request(SAM, "paste_takes", {"ids": [id], "takes": "Food"}), Homestead.NONSENSE, "a paste that isn't a setup")
	t.eq(set_tag(SAM, [wall, pile], "Food"), "", "walls and piles are skipped")
	t.eq(land.state.builds, before, "nothing changed")
	land.request(SAM, "paste_takes", {"ids": [id], "takes": {"tags": ["Wood"], "items": [], "by": JO}})
	t.eq(land.state.builds[id].takes.by, SAM, "the pasted by is the asker's")


func test_the_largest_paste_fits_a_request(t):
	var ids := []
	for i in Storing.MOST_AT_ONCE:
		ids.append(1000000 + i)
	var pasted := ids.slice(0, Storing.PASTED_AT_ONCE)
	# A setup names only what its own kind can hold, and town things go only by their tag: the fullest kind's setup fits.
	for what in Things.BUILDS:
		if Storing.items_for(what).is_empty():
			continue
		var takes := {"tags": Storing.tags_for(what).duplicate(), "items": Storing.nameable(what).duplicate()}
		t.ok(Messages.fits("request", {"action": "paste_takes", "args": {"ids": pasted, "takes": takes}, "tag": ""}), "paste for %s" % what)
	t.ok(Messages.fits("request", {"action": "takes", "args": {"ids": ids, "tag": "Building", "item": "", "is_on": true}, "tag": ""}), "one tag")
	t.eq(StorageApp.requests_for(ids, {"takes": {"tags": [], "items": []}}).map(func(body): return body.ids.size()), [30, 30, 20], "a paste goes in smaller lots")


# Paste leaves out storage that can hold none of it, and a setup that isn't one is refused.
func test_paste_leaves_out_what_cant_take_it(t):
	begin()
	var fridge := put("fridge", HERE)
	var crate := put("crate", HERE + Vector2i(3, 0))
	land.request(SAM, "paste_takes", {"ids": [fridge], "takes": {"tags": ["Meal"], "items": []}})
	t.eq(land.state.builds[fridge].takes.tags, ["Meal"], "")
	t.eq(land.request(JO, "paste_takes", {"ids": [fridge, crate], "takes": {"tags": ["Wood"], "items": []}}), "", "")
	t.eq(land.state.builds[fridge].takes, {"tags": ["Meal"], "items": [], "by": SAM}, "the fridge keeps Meal")
	t.eq(land.state.builds[crate].takes, {"tags": ["Wood"], "items": [], "by": JO}, "the crate takes Wood")
	var before: Dictionary = land.state.builds.duplicate(true)
	for bad in [{"tags": "Wood", "items": []}, {"tags": ["Wood"]}, {"tags": ["Nope"], "items": []}, {"tags": [], "items": ["nothing"]}, {"tags": [], "items": [], "by": 3}]:
		t.eq(land.request(JO, "paste_takes", {"ids": [fridge, crate], "takes": bad}), Homestead.NONSENSE, "refused: %s" % bad)
	t.eq(land.state.builds, before, "nothing changed")
	t.eq(land.request(JO, "paste_takes", {"ids": [fridge, crate], "takes": null}), "", "")
	t.ok(not land.state.builds[fridge].has("takes") and not land.state.builds[crate].has("takes"), "a null paste is still Anything")


# The Storage app sends a box of 130 in chunks, and every one of them is set.
func test_a_chip_on_130_crates_sets_them_all(t):
	begin()
	var crates := []
	for i in 130:
		crates.append(put("crate", Vector2i(10 + i % 13 * 2, 20 + i / 13 * 2)))
	var bodies := StorageApp.requests_for(crates, {"tag": "Food", "item": "", "is_on": true})
	t.eq(bodies.size(), ceili(130.0 / Storing.MOST_AT_ONCE), "")
	for body in bodies:
		t.eq(land.request(SAM, "takes", body), "", "")
	t.ok(crates.all(func(id): return land.state.builds[id].get("takes", {}).get("tags") == ["Food"]), "all 130 take Food")


func test_a_save_with_takes_loads_and_checks(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	var found := {"format": Session.SAVE_FORMAT, "saved_at": 0.0, "state": save.state, "today": save.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}
	t.ok(Session._is_usable(found), "a setup passes")
	save.state.builds[id].takes.tags = ["Nope"]
	t.ok(not Session._is_usable(found), "a tag that doesn't exist fails")
	save.state.builds[id].takes = {"tags": "Food", "items": []}
	t.ok(not Session._is_usable(found), "a tag list that isn't a list fails")
	save.state.builds[id].erase("takes")
	t.ok(Session._is_usable(found), "an old save with none loads")


func food_crate_and_sam() -> int:
	begin()
	var id := put("crate")
	land.request(SAM, "paste_takes", {"ids": [id], "takes": {"tags": ["Food"], "items": []}})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	give(SAM, {"wood": 3, "tomatoes": 2})
	return id


func test_a_food_crate_refuses_wood_by_hand(t):
	var id := food_crate_and_sam()
	var bar: Array = land.state.people[SAM].bar
	var wood_slot := bar.find_custom(func(s): return s != null and s.item == "wood")
	t.eq(land.request(SAM, "store", {"id": id, "slot": wood_slot, "many": 3}), Homestead.WONT_TAKE, "wood refused")
	t.eq(land.request(SAM, "store_all", {"id": id, "only_matching": false}), "", "")
	t.eq(Bag.count(land.state.builds[id].slots, "tomatoes"), 2, "tomatoes in")
	t.eq(Bag.count(land.state.builds[id].slots, "wood"), 0, "wood not")
	t.eq(bar_count(SAM, "wood"), 3, "wood still carried")
	t.eq(land.request(SAM, "store_all", {"id": id, "only_matching": false}), Homestead.WONT_TAKE, "only wood left")


func test_hold_f_skips_what_doesnt_go_in(t):
	var id := food_crate_and_sam()
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	slots[0] = {"item": "tomatoes", "count": 1}
	land.set_build(id, {"slots": slots})
	var after := Homestead.after_putting_in(land.carried(SAM), land.state.builds[id])
	t.ok(not after.is_empty(), "the tomatoes would go in")
	var left := 0
	for bar in [after.bar, after.pack]:
		for s in bar:
			if s != null and s.item == "wood":
				left += s.count
	t.eq(left, 3, "wood stays carried")


# Putting away: storage set up for it first.

func at_a_bench(near_takes: Variant, far_takes: Variant) -> Array:
	begin()
	var bench := build(SAM, "workbench", Vector2i(23, 5))
	var near := put("crate", Vector2i(23, 8))
	var far := put("crate", Vector2i(27, 8))
	for pair in [[near, near_takes], [far, far_takes]]:
		if pair[1] != null:
			land.request(SAM, "paste_takes", {"ids": [pair[0]], "takes": pair[1]})
	give(SAM, {"wood": 6})
	land.request(SAM, "make", {"id": bench, "item": "planks", "many": 3})
	land.stand(SAM, Vector2(40.0, 30.0))
	var order := Homestead.storage_for(land.state, Plot.middle_of(land.state.builds[bench]), true)
	var nearer: bool = order.find(near) < order.find(far)
	for i in 400:
		land.making.step(0.05)
	return [near, far, nearer]


func test_planks_go_to_the_wood_crate_first(t):
	var ids := at_a_bench({"tags": ["Food"], "items": []}, {"tags": ["Wood"], "items": []})
	t.ok(ids[2], "the Food crate is the nearer")
	t.eq([Bag.count(land.state.builds[ids[0]].slots, "planks"), Bag.count(land.state.builds[ids[1]].slots, "planks")], [0, 6], "planks in the Wood crate")


func test_a_set_crate_beats_a_nearer_anything_crate(t):
	var ids := at_a_bench(null, {"tags": ["Wood"], "items": []})
	t.ok(ids[2], "the bare crate is the nearer")
	t.eq([Bag.count(land.state.builds[ids[0]].slots, "planks"), Bag.count(land.state.builds[ids[1]].slots, "planks")], [0, 6], "planks in the Wood crate")


func test_put_away_falls_back_to_any_storage(t):
	begin()
	var crate := put("crate", Vector2i(23, 8))
	land.request(SAM, "paste_takes", {"ids": [crate], "takes": {"tags": ["Food"], "items": []}})
	var at := Edges.of_cell(Vector2i(23, 6))
	land.change({"do": "piece", "at": at, "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	land.change({"do": "piece", "at": Edges.between(Vector2i(23, 6), Vector2i(24, 6)), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	var wall := Edges.between(Vector2i(23, 6), Vector2i(24, 6))
	land.stand(SAM, Vector2(23.5, 7.0))
	var bar := Bag.empty(Things.BAR)
	for i in Things.BAR:
		bar[i] = {"item": "bricks", "count": Things.STACK}
	land.set_person(SAM, {"bar": bar})
	fill_pack(SAM)
	t.eq(land.request(SAM, "take_piece", {"at": wall}), "", "taken down")
	t.ok(Bag.count(land.state.builds[crate].slots, "planks") > 0, "the planks went to the crate anyway")
	t.eq(Storing.strays(land.state.builds[crate]), ["planks"], "and show as strays")


# Put away overnight for someone who's gone: storage set up for it first, wherever it is in line, and none of it lost.

func two_crates() -> Array:
	var near := put("crate", Vector2i(23, 8))
	var far := put("crate", Vector2i(30, 8))
	land.request(SAM, "paste_takes", {"ids": [far], "takes": {"tags": ["Wood"], "items": []}})
	return [near, far]


func test_what_the_absent_were_making_goes_to_the_set_crate(t):
	begin()
	var crates := two_crates()
	give(SAM, {"wood": 5})
	t.eq(land.request(SAM, "make", {"id": 0, "item": "sticks", "many": 5}), "", "making by hand")
	fill_bar(SAM)
	fill_pack(SAM)
	land.go_away(SAM)
	var inside := land.making.inside(SAM)
	t.eq(inside, {"wood": 5}, "no room to take it home")
	var before: int = all_of("wood") + inside.wood
	t.ok(land.making.store_for(SAM), "")
	t.eq([Bag.count(land.state.builds[crates[0]].slots, "wood"), Bag.count(land.state.builds[crates[1]].slots, "wood")], [0, 5], "all of it in the Wood crate, not the bare one first in line")
	t.eq(all_of("wood") + land.making.inside(SAM).get("wood", 0), before, "none lost or made twice")


func test_what_the_absent_carried_goes_to_the_set_crate(t):
	begin()
	var crates := two_crates()
	give(JO, {"wood": 30})
	land.go_away(JO)
	var before := all_of("wood")
	t.eq(before, 30, "")
	land._look_after_the_absent()
	t.eq([Bag.count(land.state.builds[crates[0]].slots, "wood"), Bag.count(land.state.builds[crates[1]].slots, "wood")], [0, 30], "all of it in the Wood crate, not the bare one first in line")
	t.eq([bar_count(JO, "wood"), all_of("wood")], [0, before], "none lost or made twice")


# Holding F: wood that no storage around holds goes in a crate set up for Wood, never one open to Anything. Once a crate
# around holds wood, wood goes there and not to the one set up for it.
func test_hold_f_puts_what_has_no_home_where_it_s_set_up_to_go(t):
	begin()
	var set_up := put("crate", HERE)
	var open := put("crate", HERE + Vector2i(2, 0))
	t.eq(set_tag(SAM, [set_up], "Wood"), "", "")
	give(SAM, {"wood": 5})
	var no_home := Homestead.with_no_home(land.state, land.spot_of(SAM), land.in_the_way(), land.carried(SAM))
	t.ok(no_home.has("wood"), "no crate around holds wood: %s" % [no_home])
	t.ok(not Homestead.after_putting_in(land.carried(SAM), land.state.builds[set_up], no_home).is_empty(), "it'd go in the one set up for it")
	t.ok(Homestead.after_putting_in(land.carried(SAM), land.state.builds[open], no_home).is_empty(), "not the one open to Anything")
	t.eq(land.request(SAM, "store_matching", {"id": open}), Homestead.NOTHING_MATCHES, "")
	t.eq(land.request(SAM, "store_matching", {"id": set_up}), "", "")
	t.eq(Bag.count(land.state.builds[set_up].slots, "wood"), 5, "in it")
	give(SAM, {"wood": 2})
	var slots: Array = land.state.builds[open].slots.duplicate(true)
	slots[0] = {"item": "wood", "count": 1}
	land.set_build(open, {"slots": slots})
	land.set_build(set_up, {"slots": Bag.empty(Things.BUILDS.crate.slots)})
	t.eq(land.request(SAM, "store_matching", {"id": set_up}), Homestead.NOTHING_MATCHES, "wood has a home now, in the other crate")
	t.eq(land.request(SAM, "store_matching", {"id": open}), "", "")
	t.eq(Bag.count(land.state.builds[open].slots, "wood"), 3, "")


# Two crates set up for Wood, and more wood than one holds: what doesn't fit in the first goes in the second, on the host
# and as my PC works it out, however soon the first crate's news gets back.
func test_hold_f_carries_on_to_a_second_crate_set_up_for_it(t):
	begin()
	var a := put("crate", HERE)
	var b := put("crate", HERE + Vector2i(2, 0))
	t.eq(set_tag(SAM, [a, b], "Wood"), "", "")
	var room := Bag.room_for(land.state.builds[a].slots, "wood")
	give(SAM, {"wood": room + 5})
	var before := land.carried(SAM)
	var after := Homestead.after_putting_in(before, land.state.builds[a], Homestead.with_no_home(land.state, land.spot_of(SAM), land.in_the_way(), before, [a]))
	t.ok(not after.is_empty(), "")
	var next := Homestead.with_no_home(land.state, land.spot_of(SAM), land.in_the_way(), after, [a, b])
	t.ok(next.has("wood"), "before the host's news, crate a's been at, so it's no home")
	t.eq(land.request(SAM, "store_matching", {"id": a}), "", "")
	t.eq(Bag.room_for(land.state.builds[a].slots, "wood"), 0, "a's full")
	t.ok(Homestead.with_no_home(land.state, land.spot_of(SAM), land.in_the_way(), land.carried(SAM), [b]).has("wood"), "after it, a full crate's no home either")
	t.eq(land.request(SAM, "store_matching_near", {"id": b}), "", "")
	t.eq(Bag.count(land.state.builds[b].slots, "wood"), 5, "the rest's in b")

