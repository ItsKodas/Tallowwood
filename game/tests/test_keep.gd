extends "res://tests/helper.gd"

# Holding some back from drivers.

var crate := 0
var sign := 0
var box := 0


func open_up(stock: Dictionary) -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	crate = build(SAM, "crate", Vector2i(24, 3))
	give(SAM, stock)
	land.request(SAM, "store_all", {"id": crate})
	sign = build(SAM, "sign", Vector2i(20, 1))
	box = till_selling(["wood"], Vector2i(22, 3))


func keep(many: int, item := "wood") -> String:
	return land.request(SAM, "keep", {"item": item, "many": many})


# What's in the shop storage of the till's zone.
func stock_by(till: int, item := "wood") -> int:
	var shelves := Tills.shop_storage(land.state, Zones.zone_of(land.state, till))
	return shelves.reduce(func(sum, id): return sum + Bag.count(land.state.builds[id].slots, item), 0)


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


func test_drivers_leave_what_is_kept(t):
	open_up({"wood": 10})
	t.eq(keep(7), "", "")
	for i in 3:
		land.traffic.add(true, "car", ["wood"]).many = 5
		drive(60.0)
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 7, "never below seven")
	t.eq(paid(), 3 * Things.ITEMS.wood.price, "only the spare three were sold")
	t.eq(land.today.stopped, 1, "nobody else stops for nothing")


func test_keeping_as_many_as_there_are_sells_nothing(t):
	open_up({"wood": 10})
	keep(10)
	t.eq(Homestead.on_offer(land.state), {}, "")
	keep(9)
	t.eq(Homestead.on_offer(land.state), {"wood": [crate]}, "one spare")
	keep(0)
	t.eq(land.state.keeps, {}, "none kept leaves nothing behind")


func test_it_counts_everything_in_the_zone(t):
	open_up({"wood": 10})
	var other := build(SAM, "crate", Vector2i(25, 3))
	land.set_build(other, {"slots": [{"item": "wood", "count": 6}, null, null, null]})
	keep(12)
	t.eq(land.sell("wood", 9, crate, Vector2.ZERO), 4, "16 in both, so four are spare")
	t.eq(land.sell("wood", 9, other, Vector2.ZERO), 0, "and then none")


# Storage is in one zone, so a till in another zone neither counts it nor sells from it.
func test_tills_in_other_zones_dont_share_storage(t):
	open_up({"wood": 8})
	land.stand(SAM, Vector2(18.0, 5.0))
	var mine := build(SAM, "crate", Vector2i(16, 3))
	land.set_build(mine, {"slots": [{"item": "wood", "count": 3}, null, null, null]})
	land.stand(SAM, Vector2(33.0, 5.0))
	var far := build(SAM, "crate", Vector2i(34, 3))
	land.set_build(far, {"slots": [{"item": "wood", "count": 50}, null, null, null]})
	land.stand(SAM, Vector2(40.5, 4.0))
	var other := till_selling(["wood"], Vector2i(40, 3))
	t.eq([crate, mine, far].map(func(id): return Zones.zone_of(land.state, id)), [1, 1, 2], "the far crate is in the other box's zone")
	t.eq([stock_by(box), stock_by(other)], [11, 50], "each box counts its own zone")
	land.stand(SAM, Plot.START_SPOTS[0] + PLAYS_AT)
	t.eq(keep(10), "", "")
	t.eq(land.sell("wood", 9, crate, Vector2.ZERO), 1, "the first box only has one spare")
	t.eq(stock_by(box), 10, "")
	t.eq(Homestead.on_offer(land.state), {"wood": [far]}, "so nobody walks to it for nothing")
	land.request(SAM, "till_sells", {"id": box, "what": "stone", "is_on": true})
	land.request(SAM, "till_sells", {"id": box, "what": "wood", "is_on": false})
	t.eq(Homestead.can_spare(land.state, "wood", far), 40, "the ten kept come out of the far crate's 50")
	t.eq(land.sell("wood", 9, crate, Vector2.ZERO), 0, "and the other zone's box doesn't sell from this one")


# on_offer counts everything at once, and can_spare one crate at a time. The builds go straight in, so the zones are
# painted by hand: three rectangles a round, which may overlap.
func test_what_is_on_offer_is_what_can_be_spared(t):
	start()
	clear_land()
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	var rounds_selling := 0
	for round in 60:
		land.state.builds.clear()
		land.state.zones = {}
		land.state.kept_out = {}
		Zones.changed()
		for zone in range(1, 4):
			var from := Vector2i(luck.randi_range(5, 38), luck.randi_range(0, 9))
			var cells := Plot.cells(Rect2i(from, Vector2i(luck.randi_range(4, 20), luck.randi_range(2, 10))))
			land.change({"do": "zone", "id": zone, "zone": {"name": "Shop %d" % zone, "cells": {}, "by": SAM, "is_auto": false, "is_painted": true}})
			land.change({"do": "zone_cells", "id": zone, "cells": cells, "is_on": true, "by_hand": true})
		for id in range(1, 13):
			var one := {"what": "crate", "cell": Vector2i(luck.randi_range(5, 38), luck.randi_range(0, 9)), "turn": 0, "left": 0}
			if id < 5:
				one.merge({"what": Tills.BOX, "till": Tills.only([["wood"], ["wood", "stone"], ["stone"], []][luck.randi() % 4]), "coins": 0, "notes": []}, true)
			else:
				one.merge({"slots": [{"item": ["wood", "stone"][luck.randi() % 2], "count": luck.randi_range(1, 20)}, null, null, null]})
			land.state.builds[id] = one
		land.state.keeps = [{}, {"wood": 15}, {"wood": 30, "stone": 8}][round % 3]
		var offer := Homestead.on_offer(land.state)
		if not offer.is_empty():
			rounds_selling += 1
		for item in ["wood", "stone"]:
			var tills: Array = land.state.builds.values().filter(func(one): return item in one.get("till", {}).get("items", []))
			for id in range(5, 13):
				var zone := Zones.zone_of(land.state, id)
				var is_near := zone != 0 and tills.any(func(till): return Zones.zone_at(land.state, Zones.cell_of(land.state, till)) == zone)
				t.eq(id in offer.get(item, []), is_near and Homestead.can_spare(land.state, item, id) > 0, "round %d, %s, crate %d" % [round, item, id])
	t.ok(rounds_selling >= 20, "most rounds have something on offer: %d" % rounds_selling)


# The land's old number keeps coming while mine's on its way.
func test_the_number_stays_put_until_everyone_has_it(t):
	var box := KeepBox.new()
	var sent := []
	box.changed.connect(func(many): sent.append(many))
	box._add(1)
	box._add(1)
	box._send()
	box.show_many(0)
	t.eq(box.many, 2, "old news")
	box._add(1)
	box._send()
	box.show_many(2)
	t.eq([box.many, sent], [3, [2, 3]], "news of the one before")
	box.show_many(3)
	box.show_many(7)
	t.eq(box.many, 7, "heard, so a friend's change shows")
	box._add(1)
	box._send()
	box.show_many(7)
	box._process(KeepBox.HEARS_WITHIN + 0.1)
	t.eq(box.many, 7, "never heard, so back to what everyone has")
	box._way = 1
	box.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	t.eq(box._way, 0, "losing the window lets go")
	box.free()


# In the phone book nobody else has a number to put it back to.
func test_a_number_thats_only_mine_stays(t):
	var box := KeepBox.new()
	box.is_shared = false
	box._add(5)
	for i in 100:
		box._process(0.1)
	t.eq(box.many, 5, "")
	box.free()


func test_kept_while_someone_is_walking_over(t):
	open_up({"wood": 10})
	land.traffic.add(true, "car", ["wood"])
	while land.traffic.shoppers.is_empty():
		drive(0.1)
	keep(10)
	drive(60.0)
	t.eq([paid(), Bag.count(land.state.builds[crate].slots, "wood"), land.traffic.vehicles.size()], [0, 10, 0], "they leave with nothing")


# Not for sale, it's in the back store.
func test_storage_not_for_sale_is_left_alone(t):
	open_up({"wood": 10})
	var shop := Zones.zone_of(land.state, box)
	t.eq(land.request(SAM, "not_for_sale", {"id": crate}), "", "")
	t.eq(Zones.zone_of(land.state, crate), 0, "")
	land.traffic.add(true, "car", ["wood"])
	drive(40.0)
	t.eq([land.today.stopped, land.sell("wood", 3, crate, Vector2.ZERO)], [0, 0], "nobody stops, and nothing's sold")
	give(SAM, {"sticks": 4})
	t.ok(Homestead.can_afford(land.state, SAM, Plot.START_SPOTS[0] + PLAYS_AT, "wood_rack"), "we can still build with it")
	t.eq(land.request(SAM, "put_in_zone", {"id": crate, "zone": shop}), "", "")
	t.eq(Homestead.on_offer(land.state), {"wood": [crate]}, "for sale again")
	t.eq(land.request(SAM, "not_for_sale", {"id": sign}), Homestead.NONSENSE, "a sign isn't storage")
	t.eq(land.request(SAM, "not_for_sale", {"id": str(crate)}), Homestead.NONSENSE, "")


func test_made_not_for_sale_while_someone_is_walking_over(t):
	open_up({"wood": 10})
	land.traffic.add(true, "car", ["wood"])
	while land.traffic.shoppers.is_empty():
		drive(0.1)
	land.request(SAM, "not_for_sale", {"id": crate})
	drive(60.0)
	t.eq([paid(), land.traffic.vehicles.size()], [0, 0], "they leave with nothing")


func test_nonsense_is_turned_down(t):
	open_up({"wood": 10})
	for bad in [[-1, "wood"], [Homestead.MOST_KEPT + 1, "wood"], [3, "axe"], [3, ""]]:
		t.eq(keep(bad[0], bad[1]), Homestead.NONSENSE, str(bad))
	t.eq(land.request(SAM, "keep", {"id": sign, "item": "wood", "many": "3"}), Homestead.NONSENSE, "words for a number")
	t.eq(land.state.keeps, {}, "")


func test_keep_from_anywhere(t):
	open_up({"wood": 10})
	land.stand(SAM, Vector2(40.0, 20.0))
	t.eq(land.request(SAM, "keep", {"id": crate, "item": "wood", "many": 3}), "", "an old id is ignored")
	t.eq(land.state.keeps, {"wood": 3}, "")


func test_a_land_from_before_there_was_any_keeping(t):
	open_up({"wood": 10})
	var old := land.state.duplicate(true)
	old.erase("keeps")
	land = Homestead.new(old, land.today)
	land.stand(SAM, Plot.START_SPOTS[0] + PLAYS_AT)
	t.eq(Homestead.on_offer(land.state), {"wood": [crate]}, "sells the same as before")
	t.eq(keep(4), "", "and can keep some now")
