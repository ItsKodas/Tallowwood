extends "res://tests/helper.gd"

# Rain, tanks and sprinklers.


# The first [number, day, weather] of this kind, looking from day 3 on.
func find_day(kind: String) -> Array:
	for n in range(1, 200):
		for d in range(3, 40):
			var w := Weather.day_of(n, d)
			if w.kind == kind:
				return [n, d, w]
	return []


func test_the_diamond(t) -> void:
	t.eq(Water.SPRINKLES.size(), 12)
	t.ok(not Water.SPRINKLES.has(Vector2i.ZERO), "not under itself")
	var seen := {}
	for offset in Water.SPRINKLES:
		t.ok(absi(offset.x) + absi(offset.y) <= 2, str(offset))
		seen[offset] = true
	t.eq(seen.size(), 12, "no duplicates")
	for i in 4:
		t.eq(absi(Water.SPRINKLES[i].x) + absi(Water.SPRINKLES[i].y), 1, "one step")


func test_rain_hours_count_only_what_fell(t) -> void:
	for kind in ["showers", "storm"]:
		var found := find_day(kind)
		t.ok(not found.is_empty(), kind)
		var spell: Dictionary = found[2].spells[0]
		var key := "heavy" if kind == "storm" else "light"
		var length: float = spell.to - spell.from
		var other := "light" if key == "heavy" else "heavy"
		var before := Water.rain_hours(found[0], found[1], spell.from)
		t.near(before.light + before.heavy, 0.0)
		var half := Water.rain_hours(found[0], found[1], spell.from + length / 2.0)
		t.near(half[key], length / 2.0)
		t.near(half[other], 0.0)
		var all := Water.rain_hours(found[0], found[1], 27.0)
		var total := 0.0
		for each: Dictionary in found[2].spells:
			total += each.to - each.from
		t.near(all[key], total)
		t.near(all[other], 0.0)
		t.ok(Water.has_rained(found[0], found[1], 27.0), kind)
		t.ok(not Water.has_rained(found[0], found[1], spell.from), "not yet")


func test_tank_gain_rates(t) -> void:
	var storm := find_day("storm")
	var heavy: float = Water.rain_hours(storm[0], storm[1], 27.0).heavy
	t.eq(Water.tank_gain(storm[0], storm[1], 27.0), roundi(heavy * Water.HEAVY_TIMES * Water.LID_FILLS), "a trickle off its lid")
	var clear := find_day("clear")
	t.eq(Water.tank_gain(clear[0], clear[1], 27.0), 0)
	for d in [1, 2]:
		for n in range(1, 30):
			t.eq(Water.tank_gain(n, d, 27.0), 0, "first days of save %d" % n)
	var last: float = storm[2].spells[storm[2].spells.size() - 1].to
	t.eq(Water.tank_gain(storm[0], storm[1], 27.0, last), 0)
	var showers := find_day("showers")
	var light: float = Water.rain_hours(showers[0], showers[1], 27.0).light
	t.eq(Water.tank_gain(showers[0], showers[1], 27.0), roundi(light * Water.LID_FILLS))
	t.eq(Water.tank_gain(showers[0], showers[1], 27.0, Weather.DAY_START, null, 16.0), roundi(light * (Water.LID_FILLS + 16.0 * Water.ROOF_FILLS)), "and more off a roof")
	t.eq(Water.tank_gain(storm[0], storm[1], 27.0, Weather.DAY_START, null, 16.0), roundi(heavy * Water.HEAVY_TIMES * (Water.LID_FILLS + 16.0 * Water.ROOF_FILLS)), "twice in heavy rain")


func _roof(cells: Rect2i) -> Dictionary:
	var out := {}
	for cell in Plot.cells(cells):
		out[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": "Sam"}
	return out


func _tank_at(cell: Vector2i, extra := {}) -> Dictionary:
	return {"what": "tank", "cell": cell, "turn": 0, "left": 0, "water": 0}.merged(extra, true)


func test_roofs_join_up_side_by_side(t) -> void:
	var roofs := _roof(Rect2i(0, 0, 3, 2))
	roofs.merge(_roof(Rect2i(10, 10, 2, 2)))
	roofs[Vector2i(3, 2)] = roofs[Vector2i(0, 0)]
	var found := Water.roofs_of({"roofs": roofs})
	var sizes := found.map(func(roof): return roof.size())
	sizes.sort()
	t.eq(sizes, [1, 4, 6], "corner to corner is two roofs")


func test_tanks_catch_rain_off_roofs_beside_them(t) -> void:
	var state := {"roofs": _roof(Rect2i(10, 10, 4, 4)), "builds": {
		1: _tank_at(Vector2i(14, 10)),
		2: _tank_at(Vector2i(8, 12)),
		3: _tank_at(Vector2i(20, 10)),
		4: _tank_at(Vector2i(16, 13)),
		5: _tank_at(Vector2i(10, 15), {"left": 2}),
		6: _tank_at(Vector2i(10, 17)),
		7: _tank_at(Vector2i(16, 15)),
		8: _tank_at(Vector2i(11, 11)),
	}}
	var caught := Water.catches(state)
	t.ok(not caught.has(5), "not one still being built")
	t.ok(not caught.has(8), "nor one under the roof")
	t.near(caught[1], 16.0 / 3.0, "beside it, shared three ways")
	t.near(caught[2], 16.0 / 3.0, "")
	t.near(caught[4], 16.0 / 3.0, "two tiles off still catches it")
	t.near(caught[3], 0.0, "too far off")
	t.near(caught[6], 0.0, "three tiles off is too far")
	t.near(caught[7], 0.0, "and so's two along and one across, corner to corner")
	var lone := Water.catches({"roofs": state.roofs, "builds": {1: state.builds[1]}})
	t.near(lone[1], 16.0, "a roof to itself")
	var placing := Water.catches({"roofs": state.roofs, "builds": {1: state.builds[1]}}, _tank_at(Vector2i(8, 10)))
	t.near(placing[-1], 8.0, "one being placed would share it")
	t.ok(not Water.catches(state, _tank_at(Vector2i(12, 12))).has(-1), "and one placed under it gets nothing")
	t.near(Water.catches({"roofs": state.roofs, "builds": {1: state.builds[1], 2: state.builds[2]}}, {}, [2])[1], 16.0, "one left out doesn't share it")


func test_a_tank_between_two_roofs_gets_some_of_each(t) -> void:
	var roofs := _roof(Rect2i(0, 0, 4, 4))
	roofs.merge(_roof(Rect2i(7, -2, 2, 2)))
	var state := {"roofs": roofs, "builds": {1: _tank_at(Vector2i(4, 0)), 2: _tank_at(Vector2i(4, 2))}}
	var caught := Water.catches(state)
	t.near(caught[1], 8.0 + 4.0, "half the big one and all the small one, which is too far from the other")
	t.near(caught[2], 8.0, "")


func test_what_a_tank_says_it_gets(t) -> void:
	t.eq(Hands.catch_words(-1.0), Hands.UNDER_ROOF)
	t.eq(Hands.catch_words(0.0), Hands.NO_ROOF % 1)
	t.eq(Hands.catch_words(0.4), Hands.NO_ROOF % 1, "not 0 tiles of roof")
	t.eq(Hands.catch_words(16.0), Hands.OFF_ROOF % [16, 9])
	t.eq(Hands.catch_words(5.333), Hands.OFF_ROOF % [5, 4], "a share")


func test_covered(t) -> void:
	var state := {"roofs": {Vector2i(3, 3): {}}}
	t.ok(Water.is_covered(state, [Vector2i(2, 2), Vector2i(3, 3)]), "one under a roof")
	t.ok(not Water.is_covered(state, [Vector2i(2, 2)]), "none")
	t.ok(not Water.is_covered({"roofs": {}}, [Vector2i(3, 3)]), "no roofs")


func test_tanks_for_and_why_idle(t) -> void:
	var state := {"builds": {
		1: {"what": "sprinkler", "cell": Vector2i(10, 10), "turn": 0, "left": 0},
		2: {"what": "tank", "cell": Vector2i(14, 10), "turn": 0, "left": 0, "water": 0},
		3: {"what": "tank", "cell": Vector2i(19, 10), "turn": 0, "left": 0, "water": 0},
		4: {"what": "tank", "cell": Vector2i(12, 10), "turn": 0, "left": 3, "water": 0},
	}}
	var sprinkler: Dictionary = state.builds[1]
	# The tank 4 tiles off (from the sprinkler's middle, 3.5) is in reach, the one 9 off isn't, and the unbuilt one doesn't count.
	t.eq(Water.tanks_for(state, sprinkler), [2])
	t.eq(Water.why_idle(state, sprinkler), Water.TANK_DRY)
	state.builds[2].water = 1
	t.eq(Water.why_idle(state, sprinkler), "")
	state.builds.erase(2)
	t.eq(Water.why_idle(state, sprinkler), Water.NO_TANK)


func test_nearest_tank_first_then_lower_id(t) -> void:
	var state := {"builds": {
		1: {"what": "sprinkler", "cell": Vector2i(10, 10), "turn": 0, "left": 0},
		7: {"what": "tank", "cell": Vector2i(14, 10), "turn": 0, "left": 0},
		5: {"what": "tank", "cell": Vector2i(14, 10), "turn": 0, "left": 0},
		9: {"what": "tank", "cell": Vector2i(12, 10), "turn": 0, "left": 0},
	}}
	t.eq(Water.tanks_for(state, state.builds[1]), [9, 5, 7])


func test_looks_watered(t) -> void:
	var rainy := find_day("storm")
	var crop := Garden.plant("carrot" if Things.CROPS.has("carrot") else Things.CROPS.keys()[0], 1)
	var state := {"number": rainy[0], "day": rainy[1], "hour": 27.0, "roofs": {Vector2i(5, 5): {}},
		"soil": {Vector2i(4, 4): Garden.BARE.duplicate(), Vector2i(5, 5): Garden.BARE.duplicate(), Vector2i(6, 6): crop.duplicate()}}
	t.ok(Water.looks_watered(state, Vector2i(4, 4)), "rained on")
	t.ok(not Water.looks_watered(state, Vector2i(5, 5)), "under a roof")
	t.ok(not Water.looks_watered(state, Vector2i(9, 9)), "no soil")
	state.hour = 6.0
	t.ok(not Water.looks_watered(state, Vector2i(4, 4)), "before the rain")
	state.soil[Vector2i(6, 6)].watered = state.day
	t.ok(Water.looks_watered(state, Vector2i(6, 6)), "watered by hand")
	# Weather set from the console counts too: a clear day forced on stops the storm, and rain forced on wets it.
	state.hour = 27.0
	state.forced_weather = {"day": state.day, "what": "clear", "from": Weather.DAY_START}
	t.ok(not Water.looks_watered(state, Vector2i(4, 4)), "forced clear")
	var dry := find_day("clear")
	state.number = dry[0]
	state.day = dry[1]
	state.hour = 15.0
	state.forced_weather = {"day": state.day, "what": "rain", "from": 12.0}
	t.ok(Water.looks_watered(state, Vector2i(4, 4)), "forced rain")


func test_needs_water(t) -> void:
	var rainy := find_day("showers")
	var spell: Dictionary = rainy[2].spells[0]
	var clear := find_day("clear")
	var crop := Garden.plant("radishes", clear[1])
	var cell := Vector2i(4, 4)
	var state := {"number": clear[0], "day": clear[1], "hour": 12.0, "roofs": {}, "soil": {cell: crop.duplicate()}}
	state.soil[cell].watered = state.day - 1
	t.ok(Water.needs_water(state, cell), "watered yesterday, clear day")
	state.soil[cell].watered = state.day
	t.ok(not Water.needs_water(state, cell), "watered today")
	state.soil[cell].watered = state.day - 1
	state.day = state.soil[cell].ready
	t.ok(not Water.needs_water(state, cell), "ripe")
	state.day = clear[1]
	state.soil[cell].dead = true
	t.ok(not Water.needs_water(state, cell), "dead")
	state.soil[cell] = Garden.BARE.duplicate()
	t.ok(not Water.needs_water(state, cell), "bare")
	t.ok(not Water.needs_water(state, Vector2i(9, 9)), "no soil")
	var wet := {"number": rainy[0], "day": rainy[1], "hour": spell.from + 0.5, "roofs": {Vector2i(5, 5): {}}, "soil": {}}
	for each in [cell, Vector2i(5, 5)]:
		wet.soil[each] = Garden.plant("radishes", rainy[1] - 1)
		wet.soil[each].ready = rainy[1] + 3
		wet.soil[each].watered = rainy[1] - 1
	t.ok(not Water.needs_water(wet, cell), "the rain has started")
	t.ok(Water.needs_water(wet, Vector2i(5, 5)), "under a roof")
