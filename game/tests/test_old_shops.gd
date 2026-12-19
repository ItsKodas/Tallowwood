extends "res://tests/helper.gd"

# Saves from before tills: signs that sold goods and boards that set counters' menus become each shop's own list.


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# Put straight into the state as an old save had it. Gives its id.
func old(build: Dictionary) -> int:
	var id: int = land.state.next_id
	if Things.BUILDS[build.what].has("slots") and not build.has("slots"):
		build.slots = Bag.empty(Things.BUILDS[build.what].slots)
	land.change({"do": "build", "id": id, "build": build.merged({"turn": 0, "left": 0, "by": SAM})})
	return id

func holding(what: String, goods: Dictionary) -> Array:
	var slots := Bag.empty(Things.BUILDS[what].slots)
	for item in goods:
		Bag.put(slots, item, goods[item])
	return slots

# A zone painted over these tiles, as one grown from a sign was. Gives it.
func zone_over(area: Rect2i) -> int:
	var cells := {}
	for cell in Plot.cells(area):
		cells[cell] = true
	land.state.zones[1] = {"name": "Stall", "cells": cells, "by": SAM, "is_auto": true, "is_painted": false}
	land.state.next_zone = 2
	Zones.changed()
	return 1

# Saved, then opened as a save from before tills. Gives the morning lines.
func reopen_old(waits := true, drop := ["has_tills"]) -> Array:
	var save := land.saved()
	for key in drop:
		save.state.erase(key)
	save.state.awaits_start = waits
	land = Homestead.new(save.state, save.today)
	return land.state.report.get("news", [])

func all_of_kind(what: String) -> Array:
	return land.state.builds.keys().filter(func(id): return land.state.builds[id].what == what)

# A stall that sold wood and stone from its sign, with wood in a crate.
func old_stall(sells := ["wood", "stone"]) -> int:
	start()
	clear_land()
	var zone := zone_over(Rect2i(18, 0, 14, 10))
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": sells})
	old({"what": "crate", "cell": Vector2i(26, 4), "slots": holding("crate", {"wood": 10})})
	return zone

# An old save can hold several signs, and none of them can be moved until the conversion takes the extras down.
func test_several_signs_become_one(t):
	start()
	clear_land()
	var first := old({"what": "sign", "cell": Vector2i(20, 1), "sells": []})
	var second := old({"what": "sign", "cell": Vector2i(50, 1), "sells": []})
	land.state.wanted[land.state.next_id] = {"what": "sign", "cell": Vector2i(70, 1), "turn": 0, "by": SAM}
	var lines := reopen_old()
	t.eq([land.state.builds.has(first), land.state.builds.has(second)], [true, false], "the oldest stays")
	t.eq(land.state.wanted.values().filter(func(w): return w.what == "sign"), [], "planned signs go too")
	var pallet: Dictionary = land.state.builds[all_of_kind("pallet")[0]]
	t.eq([Bag.count(pallet.slots, "wood"), Bag.count(pallet.slots, "sticks")], [5, 2], "")
	t.ok(OldShops.ONE_SIGN_NOW in lines, "")
	t.ok(not land.state.builds[first].has("sells"), "")

func test_no_sign_means_its_materials_on_a_pallet(t):
	start()
	clear_land()
	var lines := reopen_old()
	var pallet: Dictionary = land.state.builds[all_of_kind("pallet")[0]]
	t.eq([Bag.count(pallet.slots, "wood"), Bag.count(pallet.slots, "sticks")], [5, 2], "")
	t.ok(OldShops.NEED_A_SIGN in lines, "")

func test_a_selling_sign_gives_its_zone_an_honesty_box(t):
	var zone := old_stall()
	var lines := reopen_old()
	var boxes := all_of_kind("honesty_box")
	t.eq(boxes.size(), 1, "")
	t.eq(Zones.zone_of(land.state, boxes[0]), zone, "")
	t.eq(land.state.builds[boxes[0]].till, {"items": ["wood", "stone"], "every_dish": false, "everything": false, "is_open": true}, "")
	t.ok(OldShops.BOXES_NOW in lines, "")
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "selling again")

func test_menu_boards_become_the_counters_lists(t):
	start()
	clear_land()
	var counter := old({"what": "counter", "cell": Vector2i(23, 8)})
	old({"what": "menu_board", "cell": Vector2i(25, 7), "menu": ["garden_salad"], "is_open": true})
	# Both boards are within MENU_WITHIN (4 tiles) of this counter and nowhere near the other.
	old({"what": "menu_board", "cell": Vector2i(22, 7), "menu": ["fruit_cup"], "is_open": false})
	var lonely := old({"what": "counter", "cell": Vector2i(60, 30)})
	reopen_old()
	t.eq(land.state.builds[counter].till, {"items": ["garden_salad", "fruit_cup"], "every_dish": false, "everything": false, "is_open": true}, "")
	t.eq(land.state.builds[lonely].till, {"items": [], "every_dish": false, "everything": false, "is_open": false}, "")

func test_a_zone_that_sold_from_a_stockpile_gets_a_crate(t):
	start()
	clear_land()
	var zone := zone_over(Rect2i(18, 0, 14, 10))
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": ["wood"]})
	old({"what": "wood_stockpile", "cell": Vector2i(26, 4), "slots": holding("wood_stockpile", {"wood": 40})})
	var lines := reopen_old()
	var crates := all_of_kind("crate").filter(func(id): return Zones.zone_of(land.state, id) == zone)
	t.eq(crates.size(), 1, "")
	t.eq(land.state.builds[crates[0]].takes, {"tags": [], "items": ["wood"]}, "")
	t.ok("Stockpiles don't sell now. Put wood in the new crate by the stall to sell it." in lines, "")

func test_the_conversion_runs_once(t):
	old_stall()
	reopen_old()
	reopen_old(true, [])
	t.eq(all_of_kind("honesty_box").size(), 1, "")
	t.eq(land.state.report.news.count(OldShops.BOXES_NOW), 1, "")

func test_a_new_game_is_never_converted(t):
	start()
	t.eq(land.state.has_tills, true, "")
	t.eq(land.state.report.get("news", []), [], "")

func test_a_mid_day_load_tells_the_next_morning(t):
	start()
	clear_land()
	var lines := reopen_old(false)
	t.eq(land.today.news, lines, "")
	land.end_day()
	t.eq(MorningCard.notes(land.state.report)[0], OldShops.NEED_A_SIGN, "")

func test_an_old_zone_from_a_sign_keeps_its_tiles(t):
	start()
	clear_land()
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": ["wood"]})
	var crate := old({"what": "crate", "cell": Vector2i(24, 4), "slots": holding("crate", {"wood": 10})})
	reopen_old(true, ["zones", "kept_out", "next_zone", "has_tills"])
	var zone := Zones.zone_of(land.state, crate)
	t.ok(zone != 0, "from_old made it first")
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "and its box sells")
	start()
	clear_land()
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": []})
	crate = old({"what": "crate", "cell": Vector2i(24, 4)})
	reopen_old(true, ["zones", "kept_out", "next_zone", "has_tills"])
	zone = Zones.zone_of(land.state, crate)
	t.ok(zone != 0 and not land.state.zones[zone].cells.is_empty(), "keeps its tiles")
	t.eq(Stocking.note(land.state, zone), Stocking.NO_TILL, "")


func test_an_old_zone_is_not_cleared_when_it_loses_its_last_till(t):
	var zone := old_stall(["wood"])
	reopen_old()
	var box: int = all_of_kind("honesty_box")[0]
	land.change({"do": "build", "id": box, "build": null})
	t.ok(land.state.zones.has(zone), "kept")
	t.eq(Stocking.note(land.state, zone), Stocking.NO_TILL, "")
