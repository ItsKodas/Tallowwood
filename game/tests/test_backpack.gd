extends "res://tests/helper.gd"

# The backpack: what doesn't fit in the hotbar goes in it, and everything that uses what you carry sees it.

const TREE := Vector2i(22, 5)


func open_up(names := [SAM]) -> void:
	start(names)
	clear_land()
	land.traffic._until_next = [1e9, 1e9]


func chop(name: String, cell := TREE) -> String:
	var why := ""
	for i in Things.WILD[land.state.wild[cell]].hits:
		why = swing(name, 0, [cell])
	return why


func person(stuff: Dictionary) -> Dictionary:
	var out := {"bar": Bag.empty(Things.BAR), "back": Things.STARTING_PACK, "pack": Bag.empty(8)}
	out.merge(stuff, true)
	return out


func test_fill_in_an_old_person(t):
	var old := {"bar": Bag.starting_bar()}
	Carry.fill_in(old)
	t.eq([old.back, old.pack.size()], ["small_pack", 8], "a small pack")
	var odd := {"bar": [], "back": "nonsense", "pack": range(20).map(func(_i): return {"item": "wood", "count": 3})}
	Carry.fill_in(odd)
	t.eq([odd.back, odd.pack.size(), Bag.count(odd.pack, "wood")], ["small_pack", 20, 60], "nothing in it is lost")


func test_tops_up_the_backpack_before_an_empty_hotbar_slot(t):
	var one := person({})
	one.pack[3] = {"item": "wood", "count": 15}
	t.eq(Carry.put(one, "wood", 5), 0, "")
	t.eq([one.pack[3], Bag.is_empty(one.bar)], [{"item": "wood", "count": 20}, true], "")


func test_overflows_into_the_backpack(t):
	var one := person({"bar": range(Things.BAR).map(func(_i): return {"item": "bricks", "count": 20})})
	t.eq(Carry.put(one, "stone", 30), 0, "")
	t.eq([one.pack[0], one.pack[1]], [{"item": "stone", "count": 20}, {"item": "stone", "count": 10}], "")


func test_slots_past_the_pack_stay_empty(t):
	var one := person({"bar": range(Things.BAR).map(func(_i): return {"item": "bricks", "count": 20}), "pack": Bag.empty(12)})
	t.eq(Carry.put(one, "stone", 20 * 12), 20 * 4, "only eight slots of a small pack")
	t.eq(one.pack.slice(8), [null, null, null, null], "")


func test_takes_from_the_backpack_first(t):
	var one := person({})
	one.bar[0] = {"item": "wood", "count": 5}
	one.pack[0] = {"item": "wood", "count": 5}
	t.eq(Carry.take(one, "wood", 6), 6, "")
	t.eq([one.bar[0], one.pack[0]], [{"item": "wood", "count": 4}, null], "")


func test_a_new_arrival_has_a_small_pack(t):
	open_up()
	t.eq([land.state.people[SAM].back, land.state.people[SAM].pack], ["small_pack", Bag.empty(8)], "")


func test_chopping_spills_into_the_backpack(t):
	open_up()
	var axe: Variant = land.state.people[SAM].bar[0]
	fill_bar(SAM)
	land.state.people[SAM].bar[0] = axe
	land.set_person(SAM, {"bar": land.state.people[SAM].bar})
	grow(TREE, "gum")
	t.eq(chop(SAM), "", "")
	t.eq([pack_count(SAM, "wood"), pack_count(SAM, "sticks")], [3, 1], "")


func test_no_room_only_once_both_are_full(t):
	open_up()
	var axe: Variant = land.state.people[SAM].bar[0]
	fill_bar(SAM)
	fill_pack(SAM)
	land.state.people[SAM].bar[0] = axe
	grow(TREE, "gum")
	t.eq(chop(SAM), Homestead.NO_ROOM_YET, "build a crate first")
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	t.eq(swing(SAM, 0, [TREE]), Homestead.NO_ROOM, "then put things in storage")


func test_one_stack_counts_the_backpack(t):
	open_up()
	land.set_person(SAM, {"pack": [{"item": "wood", "count": 20}] + Bag.empty(7)})
	grow(TREE, "log")
	t.eq(chop(SAM), Homestead.ONE_STACK, "")


func test_picking_spills_into_the_backpack(t):
	open_up()
	land.stand(SAM, Vector2(22.5, 4.0))
	fill_bar(SAM)
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[0] = {"item": "hoe", "count": 1}
	land.set_person(SAM, {"bar": bar})
	land.change({"do": "soil", "cell": TREE, "soil": Garden.plant("radishes", land.state.day - Things.CROPS.radishes.days)})
	land._time += 1.0
	t.eq(land.request(SAM, "tend", {"cell": TREE, "slot": 0}), "", "")
	t.eq(pack_count(SAM, "radishes"), 1, "")


func test_fetching_and_storing_use_the_backpack(t):
	open_up()
	var crate := build(SAM, "crate", Vector2i(24, 3))
	fill_bar(SAM)
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, {"item": "stone", "count": 5}, null, null]})
	t.eq(land.request(SAM, "fetch", {"id": crate, "slot": 0, "many": 20}), "", "")
	t.eq(pack_count(SAM, "wood"), 20, "into the backpack")
	t.eq(land.request(SAM, "store", {"id": crate, "slot": 0, "many": 5, "list": "pack"}), "", "")
	t.eq([pack_count(SAM, "wood"), Bag.count(land.state.builds[crate].slots, "wood")], [15, 5], "and back from it")
	t.eq(land.request(SAM, "store", {"id": crate, "slot": 0, "many": 5, "list": "pockets"}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "store", {"id": crate, "slot": 8, "many": 5, "list": "pack"}), Homestead.NONSENSE, "")


func test_putting_everything_in_empties_the_backpack_but_not_tools_or_packs(t):
	open_up()
	var crate := build(SAM, "crate", Vector2i(24, 3))
	land.set_build(crate, {"slots": Bag.empty(8)})
	land.set_person(SAM, {"pack": [{"item": "wood", "count": 7}, {"item": "hoe", "count": 1}, {"item": "day_pack", "count": 1}] + Bag.empty(5)})
	t.eq(land.request(SAM, "store_all", {"id": crate}), "", "")
	t.eq([pack_count(SAM, "wood"), pack_count(SAM, "hoe"), pack_count(SAM, "day_pack")], [0, 1, 1], "")
	land.set_person(SAM, {"pack": [{"item": "wood", "count": 3}] + Bag.empty(7)})
	t.eq(land.request(SAM, "store_matching", {"id": crate}), "", "")
	t.eq(pack_count(SAM, "wood"), 0, "what matches, too")


func test_building_from_the_backpack(t):
	open_up()
	land.set_person(SAM, {"pack": [{"item": "wood", "count": Things.BUILDS.crate.cost.wood}] + Bag.empty(7)})
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": Vector2i(24, 3), "turn": 0}), "", "")
	t.eq(pack_count(SAM, "wood"), 0, "paid from the backpack")


func test_crafting_takes_from_the_backpack_first(t):
	open_up()
	give(SAM, {"wood": 3})
	land.set_person(SAM, {"pack": [{"item": "wood", "count": 3}] + Bag.empty(7)})
	t.eq(land.request(SAM, "make", {"id": 0, "item": "sticks", "many": 4}), "", "")
	t.eq([pack_count(SAM, "wood"), bar_count(SAM, "wood")], [0, 2], "")


func test_leaving_mid_craft_hands_back_into_the_backpack(t):
	open_up()
	give(SAM, {"wood": 5})
	land.request(SAM, "make", {"id": 0, "item": "sticks", "many": 5})
	fill_bar(SAM)
	var inside := land.making.inside(SAM)
	var wood: int = pack_count(SAM, "wood") + inside.get("wood", 0)
	var sticks: int = pack_count(SAM, "sticks") + inside.get("sticks", 0)
	t.ok(not inside.is_empty(), "it was mid-craft")
	land.go_away(SAM)
	t.ok(not land.state.work.has(SAM), "there was room in the backpack")
	t.eq([pack_count(SAM, "wood"), pack_count(SAM, "sticks")], [wood, sticks], "all of it, in the backpack")


func test_taking_down_spills_into_the_backpack(t):
	open_up()
	var crate := build(SAM, "crate", Vector2i(24, 3))
	fill_bar(SAM)
	t.eq(land.request(SAM, "take_down", {"id": crate}), "", "")
	t.eq(pack_count(SAM, "wood"), Things.BUILDS.crate.cost.wood, "")


func test_an_absent_backpack_goes_into_storage_overnight(t):
	open_up([SAM, JO])
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "shelves", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "slots": Bag.empty(8)}})
	land.set_person(SAM, {"pack": [{"item": "wood", "count": 9}, {"item": "small_pack", "count": 1}] + Bag.empty(6)})
	land.go_away(SAM)
	land.end_day()
	t.eq([pack_count(SAM, "wood"), pack_count(SAM, "small_pack"), all_of("wood")], [0, 1, 9], "the pack stays with them")


func test_an_old_save_loads_with_backpacks(t):
	open_up([SAM, JO])
	give(SAM, {"wood": 4})
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	for one in save.state.people.values():
		one.erase("back")
		one.erase("pack")
	t.ok(Session._is_usable({"format": Session.SAVE_FORMAT, "saved_at": 0.0, "state": save.state, "today": save.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}), "the save opens")
	land = Homestead.new(save.state, save.today)
	for name in [SAM, JO]:
		t.eq([land.state.people[name].back, land.state.people[name].pack.size()], ["small_pack", 8], name)
	t.eq(bar_count(SAM, "wood"), 4, "")


func test_an_odd_backpack_in_a_save_loses_nothing(t):
	open_up([SAM, JO])
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	save.state.people[SAM].back = "nonsense"
	save.state.people[SAM].pack = range(20).map(func(_i): return {"item": "stone", "count": 3})
	land = Homestead.new(save.state, save.today)
	t.eq([land.state.people[SAM].back, land.state.people[SAM].pack.size(), pack_count(SAM, "stone")], ["small_pack", 20, 60], "")
	t.eq(Carry.room_in(land.state.people[SAM]), 8, "only the first eight can be filled")


func test_hints_count_the_backpack(t):
	open_up()
	land.set_person(SAM, {"pack": [{"item": "wood", "count": 6}] + Bag.empty(7)})
	t.eq(Bag.count(Guide._everything(land.state), "wood"), 6, "")


# Moving things between the hotbar and the backpack.

func set_up_moves() -> void:
	open_up()
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}] + Bag.empty(Things.BAR - 2), "pack": [{"item": "wood", "count": 15}, {"item": "gravel", "count": 3}] + Bag.empty(6)})


func move(from_list: String, from: int, to_list: String, to: int, item: String) -> String:
	return land.request(SAM, "carry_move", {"from_list": from_list, "from": from, "to_list": to_list, "to": to, "item": item})


# Everything, counting the backpacks people are wearing.
func totals() -> Array:
	return ["wood", "stone", "gravel", "small_pack", "day_pack", "hiking_pack", "axe"].map(func(item): return all_of(item) + land.state.people.values().filter(func(one): return one.back == item).size())


func test_moving_swaps_and_tops_up(t):
	set_up_moves()
	var before := totals()
	t.eq(move("bar", 1, "pack", 1, "stone"), "", "")
	t.eq([land.state.people[SAM].bar[1], land.state.people[SAM].pack[1]], [{"item": "gravel", "count": 3}, {"item": "stone", "count": 4}], "swapped")
	t.eq(move("bar", 0, "pack", 0, "wood"), "", "")
	t.eq([land.state.people[SAM].bar[0], land.state.people[SAM].pack[0]], [{"item": "wood", "count": 7}, {"item": "wood", "count": 20}], "topped up")
	t.eq(move("pack", 1, "pack", 5, "stone"), "", "")
	t.eq(land.state.people[SAM].pack[5], {"item": "stone", "count": 4}, "within the backpack")
	t.eq(totals(), before, "nothing lost or made")


func test_a_stale_move_changes_nothing(t):
	set_up_moves()
	var before: Dictionary = land.state.people[SAM].duplicate(true)
	t.eq(move("bar", 1, "pack", 1, "wood"), Homestead.NONSENSE, "it's stone there now")
	t.eq(move("bar", 99, "pack", 1, "stone"), Homestead.NONSENSE, "")
	t.eq(move("bar", 1, "pack", -1, "stone"), Homestead.NONSENSE, "")
	t.eq(move("bar", 1, "hands", 1, "stone"), Homestead.NONSENSE, "")
	t.eq(land.state.people[SAM], before, "")


func test_a_move_after_a_top_up_still_works(t):
	set_up_moves()
	give(SAM, {"stone": 3})
	t.eq(move("bar", 1, "pack", 4, "stone"), "", "")
	t.eq(land.state.people[SAM].pack[4], {"item": "stone", "count": 7}, "")


func test_nothing_goes_past_the_backpack(t):
	set_up_moves()
	land.set_person(SAM, {"pack": land.state.people[SAM].pack + [{"item": "flowers", "count": 2}, null]})
	var before := totals()
	t.eq(move("bar", 1, "pack", 9, "stone"), Homestead.NONSENSE, "an empty slot past the end")
	t.eq(move("pack", 8, "bar", 1, "flowers"), Homestead.NONSENSE, "a swap would put stone past the end")
	t.eq(move("pack", 8, "bar", 5, "flowers"), "", "but it can come out")
	t.eq([land.state.people[SAM].pack[8], totals()], [null, before], "")


func test_sending_across_both_ways(t):
	set_up_moves()
	t.eq(land.request(SAM, "carry_send", {"list": "bar", "slot": 0, "item": "wood"}), "", "")
	t.eq([land.state.people[SAM].bar[0], land.state.people[SAM].pack[0], land.state.people[SAM].pack[2]], [null, {"item": "wood", "count": 20}, {"item": "wood", "count": 7}], "onto the wood, then an empty slot")
	t.eq(land.request(SAM, "carry_send", {"list": "pack", "slot": 1, "item": "gravel"}), "", "")
	t.eq(bar_count(SAM, "gravel"), 3, "and back")
	t.eq(land.request(SAM, "carry_send", {"list": "pack", "slot": 1, "item": "gravel"}), Homestead.NONSENSE, "it's gone")
	fill_pack(SAM)
	t.eq(land.request(SAM, "carry_send", {"list": "bar", "slot": 1, "item": "stone"}), Homestead.NO_ROOM_THERE, "")
	land.set_person(SAM, {"pack": [{"item": "stone", "count": 18}] + range(7).map(func(_i): return {"item": "planks", "count": 20})})
	t.eq(land.request(SAM, "carry_send", {"list": "bar", "slot": 1, "item": "stone"}), "", "")
	t.eq([pack_count(SAM, "stone"), bar_count(SAM, "stone")], [20, 2], "what fits goes, and the rest stays")


func test_wearing_a_bigger_pack(t):
	set_up_moves()
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[3] = {"item": "day_pack", "count": 1}
	land.set_person(SAM, {"bar": bar})
	var before := totals()
	t.eq(land.request(SAM, "wear_pack", {"list": "bar", "slot": 3, "item": "day_pack"}), "", "")
	var me: Dictionary = land.state.people[SAM]
	t.eq([me.back, me.pack.size(), me.pack[0], me.bar[3]], ["day_pack", 12, {"item": "wood", "count": 15}, {"item": "small_pack", "count": 1}], "the old one where the new one was")
	t.eq(totals(), before, "")


func test_wearing_a_smaller_pack_that_fits(t):
	set_up_moves()
	land.set_person(SAM, {"back": "hiking_pack", "pack": Bag.empty(16)})
	var pack: Array = land.state.people[SAM].pack.duplicate(true)
	pack[3] = {"item": "wood", "count": 2}
	pack[10] = {"item": "stone", "count": 5}
	pack[15] = {"item": "small_pack", "count": 1}
	land.set_person(SAM, {"pack": pack})
	var before := totals()
	t.eq(land.request(SAM, "wear_pack", {"list": "pack", "slot": 15, "item": "small_pack"}), "", "")
	var me: Dictionary = land.state.people[SAM]
	t.eq([me.back, me.pack], ["small_pack", [{"item": "wood", "count": 2}, {"item": "stone", "count": 5}, {"item": "hiking_pack", "count": 1}, null, null, null, null, null]], "packed into the first slots")
	t.eq(totals(), before, "")


func test_wearing_a_smaller_pack_that_does_not_fit(t):
	set_up_moves()
	land.set_person(SAM, {"back": "day_pack", "pack": range(12).map(func(_i): return {"item": "planks", "count": 1})})
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[3] = {"item": "small_pack", "count": 1}
	land.set_person(SAM, {"bar": bar})
	var before: Dictionary = land.state.people[SAM].duplicate(true)
	t.eq(land.request(SAM, "wear_pack", {"list": "bar", "slot": 3, "item": "small_pack"}), Homestead.WONT_FIT, "")
	t.eq(land.state.people[SAM], before, "nothing changed")
	t.eq(land.request(SAM, "wear_pack", {"list": "bar", "slot": 0, "item": "wood"}), Homestead.NONSENSE, "not a backpack")
