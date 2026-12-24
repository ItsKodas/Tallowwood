extends "res://tests/helper.gd"

# What the morning does: rain, dry days, tanks and sprinklers.

const TILE := Vector2i(10, 10)


# The first [number, day, weather] of this kind, looking from day 3 on.
func find_day(kind: String) -> Array:
	for n in range(1, 200):
		for d in range(3, 40):
			var w := Weather.day_of(n, d)
			if w.kind == kind:
				return [n, d, w]
	return []


# A bare land on a day of this weather, near its end.
func on_a(kind: String, hour := 27.0) -> Dictionary:
	var found := find_day(kind)
	start([SAM, JO])
	clear_land()
	land.state.number = found[0]
	land.state.day = found[1]
	land.state.hour = hour
	land.today.been_here = [SAM, JO]
	return found[2]


# A crop that was watered the day before, so it's dry today unless something waters it.
func crop(cell: Vector2i, by := "", ready_in := 10) -> void:
	var soil := Garden.plant("radishes", land.state.day, by)
	soil.watered = land.state.day - 1
	soil.ready = land.state.day + ready_in
	land.change({"do": "soil", "cell": cell, "soil": soil})


func put(what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0}.merged(extra, true)})
	return id


func tank(cell: Vector2i, water: int, extra := {}) -> int:
	return put("tank", cell, {"water": water}.merged(extra, true))


func water_of(id: int) -> int:
	return land.state.builds[id].water


func test_a_dry_day_waits(t) -> void:
	on_a("clear")
	crop(TILE)
	var ready: int = land.state.soil[TILE].ready
	land.end_day()
	t.eq([land.state.soil[TILE].ready, land.state.soil[TILE].dry], [ready + 1, 1])


func test_a_watered_crop_goes_on(t) -> void:
	on_a("clear")
	crop(TILE)
	land.state.soil[TILE].watered = land.state.day
	var ready: int = land.state.soil[TILE].ready
	land.end_day()
	t.eq([land.state.soil[TILE].ready, land.state.soil[TILE].dry], [ready, 0])


func test_rain_waters_and_fills(t) -> void:
	on_a("showers")
	var day: int = land.state.day
	var gain := Water.tank_gain(land.state.number, day, 27.0)
	t.ok(gain > 0, "it rained")
	crop(TILE)
	land.state.soil[TILE].dry = 2
	var ready: int = land.state.soil[TILE].ready
	var low := tank(Vector2i(14, 10), 10)
	var nearly := tank(Vector2i(18, 10), 98)
	var roofed := tank(Vector2i(14, 14), 10)
	land.state.roofs[Vector2i(14, 14)] = {}
	land.state.roofs[Vector2i(16, 14)] = {}
	crop(Vector2i(16, 14))
	land.end_day()
	t.eq([land.state.soil[TILE].dry, land.state.soil[TILE].ready], [0, ready])
	t.eq(water_of(low), mini(10 + Water.tank_gain(land.state.number, day, 27.0, Weather.DAY_START, null, 2.0), 100), "with the two little roofs beside it")
	t.eq(water_of(nearly), 100)
	t.eq(water_of(roofed), 10, "under a roof")
	t.eq(land.state.soil[Vector2i(16, 14)].dry, 1, "so is the crop there")


func test_a_roof_beside_a_tank_fills_it_faster(t) -> void:
	on_a("showers")
	var day: int = land.state.day
	var by_roof := tank(Vector2i(14, 10), 0)
	var alone := tank(Vector2i(24, 10), 0)
	for cell in Plot.cells(Rect2i(17, 9, 4, 4)):
		land.state.roofs[cell] = {}
	land.end_day()
	t.eq(water_of(alone), Water.tank_gain(land.state.number, day, 27.0), "a trickle")
	t.eq(water_of(by_roof), mini(Water.tank_gain(land.state.number, day, 27.0, Weather.DAY_START, null, 16.0), Water.TANK_HOLDS), "the roof's rain")
	t.ok(water_of(by_roof) > water_of(alone) * 4, "%d against %d" % [water_of(by_roof), water_of(alone)])


func test_a_tank_finished_after_the_rain_takes_none_of_the_roofs(t) -> void:
	var weather := on_a("showers")
	var day: int = land.state.day
	var spells: Array = weather.spells
	var early := tank(Vector2i(14, 10), 0)
	var late := tank(Vector2i(14, 13), 0, {"done_day": day, "done_hour": spells[spells.size() - 1].to})
	for cell in Plot.cells(Rect2i(10, 10, 4, 4)):
		land.state.roofs[cell] = {}
	land.end_day()
	t.eq(water_of(late), 0, "")
	t.eq(water_of(early), mini(Water.tank_gain(land.state.number, day, 27.0, Weather.DAY_START, null, 16.0), Water.TANK_HOLDS), "all the roof's")


func test_a_late_tank_counts_rain_after_it(t) -> void:
	var weather := on_a("showers")
	var spells: Array = weather.spells
	var late := tank(Vector2i(14, 10), 5, {"done_day": land.state.day, "done_hour": spells[spells.size() - 1].to})
	var early := tank(Vector2i(18, 10), 5, {"done_day": land.state.day - 1, "done_hour": 7.0})
	land.end_day()
	t.eq(water_of(late), 5, "nothing fell after it was done")
	t.eq(water_of(early), 5 + Water.tank_gain(land.state.number, land.state.day - 1, 27.0), "yesterday's counts the whole day")


func test_rain_after_bedtime_doesnt_count(t) -> void:
	var weather := on_a("showers")
	land.state.hour = weather.spells[0].from
	crop(TILE)
	var id := tank(Vector2i(14, 10), 5)
	land.end_day()
	t.eq(land.state.soil[TILE].dry, 1, "it waits")
	t.eq(water_of(id), 5)


func test_planter_away(t) -> void:
	on_a("clear")
	var number: int = land.state.number
	var day: int = land.state.day
	crop(TILE, JO)
	var ready: int = land.state.soil[TILE].ready
	for i in 7:
		land.state.number = number
		land.state.day = day
		land.today.been_here = [SAM]
		land.end_day()
	t.eq([land.state.soil[TILE].dry, land.state.soil[TILE].get("dead", false), land.state.soil[TILE].ready], [0, false, ready + 7], "Jo was away")
	var seen := on_a("clear")
	number = land.state.number
	day = land.state.day
	crop(TILE, JO)
	crop(Vector2i(12, 10))
	for i in 7:
		land.state.number = number
		land.state.day = day
		land.end_day()
	t.ok(Garden.is_dead(land.state.soil[TILE]), "Jo was here")
	t.ok(Garden.is_dead(land.state.soil[Vector2i(12, 10)]), "nobody's crop")


func ring(sprinkler: Vector2i) -> void:
	for offset in Water.SPRINKLES:
		crop(sprinkler + offset)


func test_sprinklers(t) -> void:
	on_a("clear")
	var day: int = land.state.day
	put("sprinkler", Vector2i(20, 10))
	ring(Vector2i(20, 10))
	var small := tank(Vector2i(24, 10), 5)
	land.end_day()
	for i in Water.SPRINKLES.size():
		var soil: Dictionary = land.state.soil[Vector2i(20, 10) + Water.SPRINKLES[i]]
		t.eq(soil.watered == day + 1, i < 5, "tile %d" % i)
	t.eq(water_of(small), 0)
	# With a second tank in reach, all of them.
	on_a("clear")
	day = land.state.day
	put("sprinkler", Vector2i(20, 10))
	ring(Vector2i(20, 10))
	small = tank(Vector2i(24, 10), 5)
	var big := tank(Vector2i(20, 14), 100)
	land.end_day()
	var all := Water.SPRINKLES.all(func(o: Vector2i) -> bool: return land.state.soil[Vector2i(20, 10) + o].watered == day + 1)
	t.ok(all, "all 12")
	t.eq([water_of(small), water_of(big)], [0, 93])


func test_sprinklers_skip_and_share(t) -> void:
	on_a("clear")
	var day: int = land.state.day
	put("sprinkler", Vector2i(20, 10))
	var growing := Vector2i(20, 9)
	crop(growing)
	var ripe := Vector2i(19, 10)
	crop(ripe, "", 0)
	var dead := Vector2i(21, 10)
	crop(dead)
	land.state.soil[dead].dead = true
	var bare := Vector2i(20, 11)
	land.change({"do": "soil", "cell": bare, "soil": Garden.BARE})
	var far := Vector2i(20, 14)
	crop(far)
	var id := tank(Vector2i(24, 10), 50)
	land.end_day()
	t.eq(land.state.soil[growing].watered, day + 1)
	for cell in [ripe, dead, far]:
		t.ok(land.state.soil[cell].watered < day + 1, "not %s" % cell)
	# It might have worn a little overnight.
	t.eq(land.state.soil[bare].what, "")
	t.eq(water_of(id), 49)
	# Unfinished.
	on_a("clear")
	put("sprinkler", Vector2i(20, 10), {"left": 2})
	crop(growing)
	id = tank(Vector2i(24, 10), 50)
	land.end_day()
	t.eq(water_of(id), 50)
	# Two overlapping sprinklers.
	on_a("clear")
	put("sprinkler", Vector2i(20, 10))
	put("sprinkler", Vector2i(23, 10))
	var cells := {}
	for centre in [Vector2i(20, 10), Vector2i(23, 10)]:
		for offset in Water.SPRINKLES:
			cells[centre + offset] = true
	for cell in cells:
		crop(cell)
	id = tank(Vector2i(24, 12), 100)
	land.end_day()
	t.ok(cells.size() < 24, "they overlap")
	t.eq(water_of(id), 100 - cells.size())
	# The lower id draws first, wherever it is.
	on_a("clear")
	day = land.state.day
	put("sprinkler", Vector2i(24, 10))
	put("sprinkler", Vector2i(20, 10))
	crop(Vector2i(24, 9))
	crop(Vector2i(20, 9))
	id = tank(Vector2i(22, 12), 1)
	land.end_day()
	t.eq(land.state.soil[Vector2i(24, 9)].watered, day + 1, "the first sprinkler")
	t.ok(land.state.soil[Vector2i(20, 9)].watered < day + 1, "the second finds it dry")
	t.eq(water_of(id), 0)


func test_one_change_for_the_garden(t) -> void:
	on_a("showers")
	crop(TILE)
	put("sprinkler", Vector2i(20, 10))
	crop(Vector2i(20, 9))
	var id := tank(Vector2i(24, 10), 10)
	land.take_changes()
	var copy := land.state.duplicate(true)
	land.end_day()
	var gardens := 0
	var morning := -1
	var all := land.take_changes()
	for i in all.size():
		if all[i].do == "garden":
			gardens += 1
			t.ok(morning < 0, "before the morning")
		elif all[i].do == "morning":
			morning = i
	t.eq(gardens, 1)
	for one in all:
		Homestead.apply(copy, one)
	t.ok(copy.soil == land.state.soil, "same soil")
	t.eq(copy.builds[id].water, water_of(id))


func test_sprinklers_read_the_morning_after(t) -> void:
	on_a("clear")
	var day: int = land.state.day
	put("sprinkler", Vector2i(20, 10))
	var id := tank(Vector2i(24, 10), 50)
	# Ripe tomorrow without a drink: nothing to water.
	crop(Vector2i(20, 9), "", 1)
	land.state.soil[Vector2i(20, 9)].watered = day
	# Dry and due tomorrow: waits a day, so it's growing tomorrow and gets watered.
	crop(Vector2i(19, 10), "", 1)
	# Dies tonight.
	crop(Vector2i(21, 10))
	land.state.soil[Vector2i(21, 10)].dry = Water.DIES_AT - 1
	land.end_day()
	t.eq(land.state.soil[Vector2i(20, 9)].watered, day, "ripe tomorrow gets none")
	var waiting: Dictionary = land.state.soil[Vector2i(19, 10)]
	t.eq([waiting.ready, waiting.watered], [day + 2, day + 1], "waited, then watered")
	t.ok(Garden.is_dead(land.state.soil[Vector2i(21, 10)]), "died")
	t.ok(land.state.soil[Vector2i(21, 10)].watered < day + 1, "and gets nothing")
	t.eq(water_of(id), 49, "only the one drink")


func test_an_unfinished_tank_gains_nothing(t) -> void:
	on_a("showers")
	var id := tank(Vector2i(14, 10), 5, {"left": 2})
	land.end_day()
	t.eq(water_of(id), 5)


# The can, the tank and the pond, by hand.

const CAN := "watering_can"
const BESIDE_TANK := Vector2(20.5, 4.5)


# The land with its starter tank, on a dry day at midday, with Sam beside the tank.
func ready() -> void:
	var found := find_day("clear")
	start([SAM, JO], true)
	clear_land()
	land.state.number = found[0]
	land.state.day = found[1]
	land.state.hour = 12.0
	# The starter tank goes where it was when everyone started back there.
	var tank: Dictionary = land.state.builds[starter()].duplicate()
	tank.cell += Vector2i(PLAYS_AT)
	land.change({"do": "build", "id": starter(), "build": tank})
	land.stand(SAM, BESIDE_TANK)
	land.stand(JO, Vector2(22.0, 4.5))


func starter() -> int:
	for id: int in land.state.builds:
		if land.state.builds[id].get("is_gift", false):
			return id
	return 0


func slot_of(name: String, item: String) -> int:
	var bar: Array = land.state.people[name].bar
	for i in bar.size():
		if bar[i] != null and bar[i].item == item:
			return i
	return -1


func water_on(name: String) -> int:
	return land.state.people[name].water


func pond_on(name: String) -> int:
	return land.state.people[name].get("pond", 0)


func with_can(name: String, water: int) -> void:
	give(name, {CAN: 1})
	land.set_person(name, {"water": water})


func fill(name: String, id: int) -> String:
	return land.request(name, "fill", {"id": id, "slot": slot_of(name, CAN)})


func pour(name: String, id: int) -> String:
	return land.request(name, "pour", {"id": id, "slot": slot_of(name, CAN)})


func tend(name: String, cell: Vector2i, does := "") -> String:
	land._time += 1.0
	return land.request(name, "tend", {"cell": cell, "slot": slot_of(name, CAN), "does": does})


func test_the_can(t) -> void:
	ready()
	t.eq(Things.RECIPES[CAN], {"takes": {"planks": 2, "stone": 1}, "gives": 1, "seconds": 3.0}, "made at a workbench")
	t.ok(Things.is_a_tool(CAN) and CAN in Things.STORABLE, "a tool that can be put away")
	give(SAM, {CAN: 1})
	t.eq(water_on(SAM), 0, "it starts empty")
	var id := starter()
	t.eq(fill(SAM, id), "")
	t.eq([water_of(id), water_on(SAM)], [90, 10])
	var cell := Vector2i(21, 6)
	crop(cell)
	t.eq(Farming.job(land.state, cell, CAN), "water")
	t.eq(tend(SAM, cell), "")
	t.eq([water_on(SAM), land.state.soil[cell].watered], [9, land.state.day])
	t.eq(Farming.job(land.state, cell, CAN), "", "watered already")
	t.eq(tend(SAM, cell), Watering.NOTHING_TO_WATER, "nothing to do")
	t.eq(tend(SAM, Vector2i(20, 6)), Watering.NOTHING_TO_WATER, "nor on grass")
	t.eq(water_on(SAM), 9, "and nothing spent")
	var other := Vector2i(22, 6)
	crop(other)
	give(JO, {CAN: 1})
	t.eq(tend(JO, other), Watering.CAN_EMPTY)
	t.eq(land.state.soil[other].watered, land.state.day - 1)


func test_two_at_once(t) -> void:
	ready()
	with_can(SAM, 5)
	with_can(JO, 5)
	var cell := Vector2i(21, 6)
	crop(cell)
	t.eq(tend(SAM, cell, "water"), "")
	t.eq(tend(JO, cell, "water"), Farming.TOO_LATE)
	t.eq([water_on(SAM), water_on(JO)], [4, 5])


func test_water_stays_with_the_person(t) -> void:
	ready()
	give(SAM, {CAN: 1})
	var id := starter()
	t.eq(fill(SAM, id), "")
	var crate := put("crate", Vector2i(21, 6), {"slots": Bag.empty(Things.BUILDS.crate.slots)})
	t.eq(land.request(SAM, "store", {"id": crate, "slot": slot_of(SAM, CAN), "many": 1}), "")
	t.eq(slot_of(SAM, CAN), -1, "put away")
	t.eq(land.request(JO, "fetch", {"id": crate, "slot": 0, "many": 1}), "")
	t.ok(slot_of(JO, CAN) >= 0, "Jo has it")
	t.eq([water_on(SAM), water_on(JO)], [10, 0])
	give(SAM, {CAN: 1})
	t.eq(fill(SAM, id), Watering.CAN_FULL, "a second can holds no more")
	t.eq([water_on(SAM), water_of(id)], [10, 90])


func test_water_a_row(t) -> void:
	ready()
	land.stand(SAM, Vector2(22.5, 7.0))
	with_can(SAM, 10)
	var cells := []
	for x in range(16, 28):
		crop(Vector2i(x, 8))
		cells.append(Vector2i(x, 8))
	land.take_changes()
	var slot := slot_of(SAM, CAN)
	t.eq(land.request(SAM, "water_row", {"slot": slot, "cells": cells}), "")
	var day: int = land.state.day
	for i in cells.size():
		t.eq(land.state.soil[cells[i]].watered == day, i < 10, "tile %d" % i)
	t.eq(water_on(SAM), 0)
	var all := land.take_changes()
	t.eq(all.filter(func(one: Dictionary) -> bool: return one.do == "garden").size(), 1, "one garden change")
	t.eq(all.filter(func(one: Dictionary) -> bool: return one.do == "person").size(), 1, "and one for Sam")
	var news := all.filter(func(one: Dictionary) -> bool: return one.do == "watered")
	t.eq(news, [{"do": "watered", "by": SAM, "cells": cells.slice(0, Water.CAN_HOLDS)}], "and one bit of news, with the tiles watered")
	t.eq(land.request(SAM, "water_row", {"slot": slot, "cells": cells}), Watering.CAN_EMPTY)


func test_a_row_skips_what_it_cant_reach(t) -> void:
	ready()
	land.stand(SAM, Vector2(22.5, 4.5))
	with_can(SAM, 3)
	var slot := slot_of(SAM, CAN)
	var near := Vector2i(20, 8)
	var wet := Vector2i(21, 8)
	var far := Vector2i(40, 30)
	var last := Vector2i(22, 8)
	for cell in [near, wet, far, last]:
		crop(cell)
	land.state.soil[wet].watered = land.state.day
	var cells := [near, near, wet, far, Vector2i(5, 5), last]
	land.take_changes()
	t.eq(land.request(SAM, "water_row", {"slot": slot, "cells": cells}), "")
	var news := land.take_changes().filter(func(one: Dictionary) -> bool: return one.do == "watered")
	t.eq(news.map(func(one: Dictionary) -> Array: return one.cells), [[near, last]], "the news has only the tiles watered")
	var day: int = land.state.day
	t.eq([land.state.soil[near].watered, land.state.soil[far].watered, land.state.soil[last].watered], [day, day - 1, day])
	t.eq(water_on(SAM), 1, "one each, and the same tile only once")
	t.eq(land.request(SAM, "water_row", {"slot": slot, "cells": [near, wet]}), Watering.NOTHING_TO_WATER)
	t.eq(water_on(SAM), 1)
	var many := []
	for x in Water.CAN_HOLDS * 2 + 1:
		many.append(Vector2i(x, 12))
	t.eq(land.request(SAM, "water_row", {"slot": slot, "cells": many}), Homestead.NONSENSE, "too many")
	t.eq(land.request(SAM, "water_row", {"slot": slot, "cells": [near, "x"]}), Homestead.NONSENSE, "not a tile")
	t.eq(land.request(SAM, "water_row", {"slot": 0, "cells": [near]}), Homestead.NONSENSE, "not a can")
	t.eq(land.request(SAM, "water_row", {"slot": slot, "cells": "x"}), Homestead.NONSENSE)


func test_pond_and_pour(t) -> void:
	ready()
	land.stand(SAM, Vector2(22.5, 4.5))
	give(SAM, {CAN: 1})
	var pond := put("pond", Vector2i(23, 6))
	land.take_changes()
	t.eq(fill(SAM, pond), "")
	t.eq(water_on(SAM), 10)
	t.eq(land.take_changes().filter(func(one: Dictionary) -> bool: return one.do == "poured"), [{"do": "poured", "by": SAM, "id": pond}], "friends hear it")
	t.eq(fill(SAM, pond), Watering.CAN_FULL)
	land.set_person(SAM, {"water": 3})
	t.eq(fill(SAM, pond), "", "a pond never runs dry")
	t.eq(water_on(SAM), 10)
	t.eq(pour(SAM, pond), Homestead.NONSENSE, "nothing goes into a pond")
	var tank_id := tank(Vector2i(20, 6), 0)
	t.eq(fill(SAM, tank_id), Watering.CAN_FULL)
	# Tank water from here on, so it can go back in.
	land.set_person(SAM, {"pond": 0})
	land.take_changes()
	t.eq(pour(SAM, tank_id), "")
	t.eq([water_of(tank_id), water_on(SAM)], [10, 0])
	t.eq(land.take_changes().filter(func(one: Dictionary) -> bool: return one.do == "poured"), [{"do": "poured", "by": SAM, "id": tank_id}], "pouring too")
	t.eq(pour(SAM, tank_id), Watering.CAN_EMPTY)
	land.set_build(tank_id, {"water": 0})
	t.eq(fill(SAM, tank_id), Watering.TANK_EMPTY)
	land.set_build(tank_id, {"water": 4})
	t.eq(fill(SAM, tank_id), "", "what's left")
	t.eq([water_of(tank_id), water_on(SAM)], [0, 4])
	land.set_build(tank_id, {"water": 98})
	t.eq(pour(SAM, tank_id), "", "as much as fits")
	t.eq([water_of(tank_id), water_on(SAM)], [100, 2])
	land.take_changes()
	t.eq(pour(SAM, tank_id), Homestead.FULL)
	t.eq(water_on(SAM), 2)
	t.ok(land.take_changes().is_empty(), "and nothing when nothing's poured")
	var unfinished := tank(Vector2i(25, 3), 50, {"left": 2})
	t.eq(fill(SAM, unfinished), Homestead.FINISH_IT)
	t.eq(pour(SAM, unfinished), Homestead.FINISH_IT)
	t.eq(fill(SAM, 999), Homestead.GONE)
	land.stand(SAM, Vector2(30.5, 4.5))
	t.eq(fill(SAM, starter()), Homestead.TOO_FAR)
	land.stand(SAM, Vector2(22.5, 4.5))
	t.eq(land.request(SAM, "fill", {"id": pond, "slot": 0}), Homestead.NONSENSE, "not a can")
	t.eq(land.request(SAM, "fill", {"id": pond}), Homestead.NONSENSE)
	t.eq(land.request(SAM, "pour", {"id": "x", "slot": slot_of(SAM, CAN)}), Homestead.NONSENSE)


func test_tanks_start_empty(t) -> void:
	ready()
	land.stand(SAM, Vector2(22.5, 4.5))
	land.state.hour = 13.5
	give(SAM, Things.BUILDS.tank.cost)
	t.eq(land.request(SAM, "place", {"what": "tank", "cell": Vector2i(23, 6), "turn": 0}), "")
	var id: int = land.state.next_id - 1
	t.eq([water_of(id), land.state.builds[id].has("done_day")], [0, false], "not done yet")
	for i in Things.BUILDS.tank.hits:
		land._time += 1.0
		land.request(SAM, "hammer", {"id": id})
	var built: Dictionary = land.state.builds[id]
	t.eq([built.left, built.water, built.done_day, built.done_hour], [0, 0, land.state.day, 13.5])
	var had := {}
	for item: String in Things.BUILDS.tank.cost:
		had[item] = bar_count(SAM, item) + pack_count(SAM, item)
	land.take_changes()
	t.eq(land.request(SAM, "take_down", {"id": starter()}), "")
	for item: String in Things.BUILDS.tank.cost:
		var cost: int = Things.BUILDS.tank.cost[item]
		t.eq(bar_count(SAM, item) + pack_count(SAM, item), had[item] + cost, "the starter tank gives back its %s" % item)
	var removed := land.take_changes().filter(func(one: Dictionary) -> bool: return one.do == "removed")
	t.eq(removed[0].gives, Things.BUILDS.tank.cost, "like any other tank")
	land.stand(SAM, BESIDE_TANK)
	var again := build(SAM, "tank", Water.STARTER_CELL + Vector2i(PLAYS_AT))
	t.ok(again > 0, "built again")
	t.eq([land.state.builds[again].left, water_of(again)], [0, 0], "and it's empty")


func test_the_can_ignores_rained_on_soil(t) -> void:
	var weather := on_a("showers")
	land.state.hour = weather.spells[0].from + 0.25
	crop(TILE)
	t.eq(Farming.job(land.state, TILE, CAN), "", "the rain's watering it")
	var roofed := Vector2i(12, 10)
	crop(roofed)
	land.state.roofs[roofed] = {}
	t.eq(Farming.job(land.state, roofed, CAN), "water", "not under a roof")


func tanks_in(state: Dictionary) -> Array:
	return state.builds.values().filter(func(one: Dictionary) -> bool: return one.what == "tank")


func is_clear_of_spots(tank_build: Dictionary) -> bool:
	return Plot.START_SPOTS.all(func(spot: Vector2) -> bool: return Plot.far_from(spot, Plot.area(tank_build)) > 1.5)


func test_the_starter_tank(t) -> void:
	for number in range(1, 13):
		var state := Homestead.start(number).state
		var tanks := tanks_in(state)
		t.eq(tanks.size(), 1, "save %d" % number)
		var one: Dictionary = tanks[0]
		t.eq([one.cell, one.turn, one.left, one.water, one.is_gift, one.by, state.gave_tank], [Water.STARTER_CELL, 0, 0, 100, true, "", true], "save %d" % number)
		t.ok(is_clear_of_spots(one), "nobody arrives on it, save %d" % number)
		# Where the first delivery would have gone without it.
		var without: Dictionary = state.duplicate(true)
		for id: int in without.builds.keys():
			without.builds.erase(id)
		var pallet := Orders.place_in(without, Plot.START.x, Orders.room_in(without), [])
		t.ok(not pallet.is_empty() and not Plot.is_clash(pallet, one), "out of the pallet's way, save %d" % number)
	# An old save, with a boulder where it would go.
	start([SAM])
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	save.state.erase("gave_tank")
	save.state.wild[Water.STARTER_CELL] = "boulder"
	var old := Homestead.new(save.state, save.today)
	var tanks := tanks_in(old.state)
	t.eq(tanks.size(), 1, "an old save gets one")
	var moved: Dictionary = tanks[0]
	t.ok(not Water.STARTER_CELL in Plot.cells_of(moved), "off the boulder")
	var off: Vector2i = (moved.cell - Water.STARTER_CELL).abs()
	t.ok(maxi(off.x, off.y) <= 2, "near where it would have gone: %s" % moved.cell)
	t.ok(is_clear_of_spots(moved), "clear of where everyone arrives")
	t.eq([moved.water, moved.is_gift, old.state.gave_tank], [100, true, true])
	var again := Homestead.new(bytes_to_var(var_to_bytes(old.saved().state)), {})
	t.eq(tanks_in(again.state).size(), 1, "and only one, however often it's opened")
	# One with a building where it would go.
	start([SAM])
	save = bytes_to_var(var_to_bytes(land.saved()))
	save.state.erase("gave_tank")
	var house := Rect2i(Water.STARTER_CELL - Vector2i(2, 1), Vector2i(5, 4))
	for cell in Plot.cells(house):
		save.state.wild.erase(cell)
		save.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		save.state.roofs[cell] = {"what": "flat", "of": "planks", "turn": 0, "by": SAM}
	old = Homestead.new(save.state, save.today)
	tanks = tanks_in(old.state)
	t.eq(tanks.size(), 1, "it still gets one")
	t.ok(not Plot.cells_of(tanks[0]).any(func(cell: Vector2i) -> bool: return house.has_point(cell)), "off the floor: %s" % tanks[0].cell)
	# One with a wall planned between two of the tank's tiles.
	start([SAM])
	save = bytes_to_var(var_to_bytes(land.saved()))
	save.state.erase("gave_tank")
	var inner := Edges.between(Water.STARTER_CELL, Water.STARTER_CELL + Vector2i.RIGHT)
	save.state.plans[inner] = {"what": "timber_wall", "by": SAM}
	old = Homestead.new(save.state, save.today)
	tanks = tanks_in(old.state)
	t.eq(tanks.size(), 1, "it gets one with a wall planned")
	t.ok(tanks[0].cell != Water.STARTER_CELL, "but not across the wall")
	t.ok(old.state.plans.has(inner), "and the plan's kept")
	# One with a dug bed where it would go.
	start([SAM])
	save = bytes_to_var(var_to_bytes(land.saved()))
	save.state.erase("gave_tank")
	save.state.soil[Water.STARTER_CELL] = Garden.BARE.duplicate()
	old = Homestead.new(save.state, save.today)
	tanks = tanks_in(old.state)
	t.eq(tanks.size(), 1, "it gets one with a bed dug")
	t.ok(not Water.STARTER_CELL in Plot.cells_of(tanks[0]), "off the bed: %s" % tanks[0].cell)
	t.eq(old.state.soil.get(Water.STARTER_CELL), Garden.BARE, "and the bed's still there")


func test_old_people_get_water(t) -> void:
	start([SAM, JO])
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	save.state.people[SAM].erase("water")
	save.state.people[JO].water = 50
	var old := Homestead.new(save.state, save.today)
	t.eq([old.state.people[SAM].water, old.state.people[JO].water], [0, Water.CAN_HOLDS])
	save.state.people[SAM].water = "lots"
	save.state.people[JO].water = -4
	old = Homestead.new(save.state, save.today)
	t.eq([old.state.people[SAM].water, old.state.people[JO].water], [0, 0])
	old.arrive("Kim", Looks.clean({"name": "Kim"}))
	t.eq(old.state.people["Kim"].water, 0, "a newcomer's can is empty")


func test_pond_water_stays_out_of_tanks(t) -> void:
	ready()
	land.stand(SAM, Vector2(22.5, 4.5))
	with_can(SAM, 4)
	var pond := put("pond", Vector2i(23, 6))
	var tank_id := tank(Vector2i(20, 6), 0)
	t.eq(fill(SAM, pond), "")
	t.eq([water_on(SAM), pond_on(SAM)], [10, 6], "4 from a tank and 6 from the pond")
	crop(Vector2i(21, 4))
	t.eq(tend(SAM, Vector2i(21, 4)), "")
	t.eq([water_on(SAM), pond_on(SAM)], [9, 5], "pond water goes on the garden first")
	t.eq(pour(SAM, tank_id), "", "only the tank water goes back in")
	t.eq([water_of(tank_id), water_on(SAM), pond_on(SAM)], [4, 5, 5])
	land.take_changes()
	t.eq(pour(SAM, tank_id), Watering.POND_WATER)
	t.ok(land.take_changes().is_empty(), "nothing changes")
	t.eq(fill(SAM, tank_id), "", "tank water on top of pond water")
	t.eq([water_of(tank_id), water_on(SAM), pond_on(SAM)], [0, 9, 5])
	var cells := []
	for x in range(18, 23):
		crop(Vector2i(x, 2))
		cells.append(Vector2i(x, 2))
	t.eq(land.request(SAM, "water_row", {"slot": slot_of(SAM, CAN), "cells": cells}), "")
	t.eq([water_on(SAM), pond_on(SAM)], [4, 0], "a row uses the pond water first too")
	t.eq(pour(SAM, tank_id), "")
	t.eq([water_of(tank_id), water_on(SAM), pond_on(SAM)], [4, 0, 0])


func test_pond_water_from_a_save(t) -> void:
	var person := {"water": 3, "pond": 7}
	Watering.fill_in(person)
	t.eq(person.pond, 3, "never more than the water")
	person = {"water": 5}
	Watering.fill_in(person)
	t.eq(person.pond, 0, "an older save has none")
	person = {"water": 5, "pond": "lots"}
	Watering.fill_in(person)
	t.eq(person.pond, 0)


func test_a_row_reaches_five_tiles(t) -> void:
	ready()
	land.stand(SAM, Vector2(22.5, 4.5))
	with_can(SAM, 10)
	var five := Vector2i(28, 4)
	var six := Vector2i(29, 4)
	crop(five)
	crop(six)
	t.eq(Water.ROW_REACH, 5.0)
	t.eq(land.request(SAM, "water_row", {"slot": slot_of(SAM, CAN), "cells": [five, six]}), "")
	var day: int = land.state.day
	t.eq([land.state.soil[five].watered == day, land.state.soil[six].watered == day], [true, false], "walk to the beds past 5")
	t.eq(water_on(SAM), 9)


# The host can set the weather from the console. What it says is what fell, for the tanks and the garden too.
func test_forced_weather_waters_and_fills(t) -> void:
	on_a("clear")
	var day: int = land.state.day
	land.state.forced_weather = {"day": day, "what": "rain", "from": 12.0}
	var forced: Variant = Weather.forced_in(land.state)
	t.eq(Water.rain_hours(land.state.number, day, 15.0, Weather.DAY_START, forced), {"light": 0.0, "heavy": 3.0}, "heavy rain from noon")
	t.eq(Water.rain_hours(land.state.number, day, 11.0, Weather.DAY_START, forced), {"light": 0.0, "heavy": 0.0}, "none before it")
	land.state.forced_weather = {"day": day, "what": "showers", "from": 12.0}
	t.eq(Water.rain_hours(land.state.number, day, 15.0, Weather.DAY_START, Weather.forced_in(land.state)), {"light": 3.0, "heavy": 0.0}, "showers are light")
	land.state.forced_weather = {"day": day, "what": "storm", "from": 12.0}
	crop(TILE)
	land.state.soil[TILE].dry = 2
	var low := tank(Vector2i(14, 10), 10)
	for cell in Plot.cells(Rect2i(17, 9, 4, 4)):
		land.state.roofs[cell] = {}
	land.end_day()
	t.eq(land.state.soil[TILE].dry, 0, "the storm watered it")
	t.eq(water_of(low), 100, "and filled the tank, off the roof beside it")


func test_forced_clear_stops_the_rain(t) -> void:
	on_a("wet")
	var day: int = land.state.day
	land.state.forced_weather = {"day": day, "what": "clear", "from": Weather.DAY_START}
	t.eq(Water.has_rained(land.state.number, day, 27.0, Weather.forced_in(land.state)), false)
	crop(TILE)
	var low := tank(Vector2i(14, 10), 10)
	land.end_day()
	t.eq(land.state.soil[TILE].dry, 1, "nothing fell, so it's dry")
	t.eq(water_of(low), 10, "and the tank's no fuller")
