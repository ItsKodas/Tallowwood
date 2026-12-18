extends "res://tests/stocking_land.gd"

# The short note: what a shop is short of first, and where some is.


# Paints in or rubs out one tile of the shop's zone.
func paint(cell: Vector2i, is_on: bool) -> void:
	assert(land.request(SAM, "zone_paint", {"id": zone, "from": cell, "to": cell, "is_on": is_on}) == "")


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


# The shop named Cafe, selling tomatoes with 14 on hand and no menu: 6 short of a stack.
func cafe_short_of_tomatoes() -> void:
	shop()
	land.change({"do": "zone_name", "by": SAM, "id": zone, "name": "Cafe"})
	land.kitchen.set_menu(SAM, board, [], true)
	put("sign", Vector2i(24, 1), {"sells": ["tomatoes"]})
	fill(crate_in, {"tomatoes": 14})


# The spec's three lines, exactly.
func test_the_notes_words(t):
	shop()
	land.change({"do": "zone_name", "by": SAM, "id": zone, "name": "Cafe"})
	land.kitchen.set_menu(SAM, board, [], true)
	put("sign", Vector2i(24, 1), {"sells": ["tomatoes"]})
	fill(crate_in, {"tomatoes": 14})
	land.state.soil[Vector2i(61, 42)] = {"what": ""}
	fill(back, {"tomatoes": 9})
	t.eq(Stocking.note(land.state, zone), "Cafe is short: 6 tomatoes. 9 in the crate by the garden.")
	land.kitchen.set_menu(SAM, board, ["salad_sandwich"], true)
	fill(crate_in, {"tomatoes": 20, "lettuces": 2})
	pallet_of({"loaves": 4}, Vector2i(40, 30))
	t.eq(Stocking.note(land.state, zone), "Salad sandwiches: no loaves of bread here. 4 on the pallet.")
	fill(crate_in, {"tomatoes": 20, "lettuces": 2, "loaves": 2})
	t.eq(Stocking.note(land.state, zone), "Cafe has all it needs.")


func test_the_note_counts_what_the_tables_reach(t):
	shop()
	land.change({"do": "zone_name", "by": SAM, "id": zone, "name": "Cafe"})
	var near_back := put("crate", Vector2i(24, 14))
	if Zones.zone_of(land.state, near_back) != 0:
		paint(Vector2i(24, 14), false)
	t.eq(Zones.zone_of(land.state, near_back), 0, "a back-store crate")
	t.ok(near_back in Stocking.reach(land.state, zone), "5 from the table")
	fill(near_back, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	t.eq(Stocking.note(land.state, zone), "Cafe has all it needs.", "")
	fill(near_back, {})
	var far_in := put("crate", Vector2i(60, 12))
	paint(Vector2i(60, 12), true)
	t.eq(Zones.zone_of(land.state, far_in), zone, "a zone crate")
	t.ok(not far_in in Stocking.reach(land.state, zone), "40 from the table")
	fill(far_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	t.eq(Stocking.note(land.state, zone), "Garden salads: no radishes here. None in the back store.", "")


func test_ingredients_come_before_sign_goods(t):
	shop()
	land.change({"do": "zone_name", "by": SAM, "id": zone, "name": "Cafe"})
	put("sign", Vector2i(24, 1), {"sells": ["wood"]})
	pile_of("wood", 7, Vector2i(40, 30))
	fill(crate_in, {"tomatoes": 2, "radishes": 2})
	t.eq(Stocking.note(land.state, zone), "Garden salads: no lettuces here. None in the back store.", "an ingredient it can't make a lot without")
	fill(crate_in, {"lettuces": 1, "tomatoes": 2, "radishes": 2})
	t.eq(Stocking.note(land.state, zone), "Cafe is short: 20 wood. 7 on a pile.", "a sold-out sign before a top-up")
	fill(crate_in, {"lettuces": 1, "tomatoes": 2, "radishes": 2, "wood": 5})
	t.eq(Stocking.note(land.state, zone), "Cafe is short: 1 lettuce. None in the back store.", "a top-up before a sign that has some")


func test_where_words(t):
	shop()
	var pile := pile_of("tomatoes", 20, Vector2i(70, 30))
	t.eq(Stocking.where_words(land.state, pile, "tomatoes"), "20 on a pile.", "")
	var shelves := put("shelves", Vector2i(70, 2))
	fill(shelves, {"tomatoes": 20, "wood": 3})
	t.eq(Stocking.landmark(land.state, land.state.builds[shelves]), "road", "")
	t.eq(Stocking.where_words(land.state, shelves, "tomatoes"), "20 on the shelves by the road.", "")
	fill(back, {"tomatoes": 20})
	t.eq(Stocking.where_words(land.state, back, "tomatoes"), "20 in the crate out back.", "")
	var rack := put("wood_rack", Vector2i(40, 40))
	fill(rack, {"wood": 20})
	put("workbench", Vector2i(43, 40))
	t.eq(Stocking.where_words(land.state, rack, "wood"), "20 in the wood rack by the workbench.", "")
	# The nearest landmark, and only a finished one.
	put("help_wanted", Vector2i(42, 42))
	t.eq(Stocking.landmark(land.state, land.state.builds[rack]), "help wanted sign", "")
	var bed := put("bed", Vector2i(40, 41))
	land.set_build(bed, {"left": 5})
	t.eq(Stocking.landmark(land.state, land.state.builds[rack]), "help wanted sign", "a bed still being built isn't one")
	land.set_build(bed, {"left": 0})
	t.eq(Stocking.landmark(land.state, land.state.builds[rack]), "bed", "until it's finished")


func test_another_shop_has_some(t):
	cafe_short_of_tomatoes()
	var sign := put("sign", Vector2i(50, 20), {"sells": ["pumpkins"]})
	var farm := Zones.zone_of(land.state, sign)
	t.ok(farm != 0 and farm != zone, "")
	land.change({"do": "zone_name", "by": SAM, "id": farm, "name": "Farm"})
	var crate := put("crate", Vector2i(50, 22))
	t.eq(Zones.zone_of(land.state, crate), farm, "")
	fill(crate, {"tomatoes": 6})
	t.eq(Stocking.note(land.state, zone), "Cafe is short: 6 tomatoes. None spare. 6 in Farm.")


func test_none_in_the_back_store(t):
	cafe_short_of_tomatoes()
	t.eq(Stocking.note(land.state, zone), "Cafe is short: 6 tomatoes. None in the back store.")


func test_a_zone_with_no_shop_has_no_note(t):
	shop()
	t.eq(Stocking.note(land.state, 0), "", "the back store")
	# A zone with only a crate of tomatoes in it, and a sign still being built.
	var other: int = land.state.next_zone
	land.change({"do": "zone", "id": other, "zone": {"name": "Shed", "cells": {Vector2i(50, 20): true, Vector2i(51, 20): true, Vector2i(50, 22): true}, "by": SAM, "is_auto": false, "is_painted": true}})
	var crate := put("crate", Vector2i(50, 22))
	fill(crate, {"tomatoes": 3})
	var sign := put("sign", Vector2i(50, 20), {"sells": ["tomatoes"]})
	land.set_build(sign, {"left": 5})
	t.eq([Zones.zone_of(land.state, crate), Zones.zone_of(land.state, sign)], [other, other], "")
	t.eq(Stocking.note(land.state, other), "", "no finished shop")
	t.eq(Stocking.note(land.state, other + 1), "", "no zone at all")


func test_the_note_is_quick_on_a_full_land(t):
	full_land()
	var state := land.state
	t.ok(Stocking.note(state, 1) != "", "")
	# The best of five, so a busy PC doesn't fail it: it's the code being timed.
	var cold := 1 << 30
	var warm := 1 << 30
	for i in 5:
		Zones.builds_changed()
		var began := Time.get_ticks_usec()
		Stocking.note(state, 1)
		cold = mini(cold, Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		Stocking.note(state, 1)
		warm = mini(warm, Time.get_ticks_usec() - began)
	print("  the note took %d us cold, %d us warm" % [cold, warm])
	t.ok(cold < 20000, "cold under 20 ms: %d us" % cold)
	t.ok(warm < 5000, "warm under 5 ms: %d us" % warm)
