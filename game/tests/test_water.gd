extends "res://tests/helper.gd"

# Rain, the tank and sprinklers.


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


func test_what_an_hour_of_rain_brings(t) -> void:
	var state := {"roofs": _roof(Rect2i(10, 10, 4, 4)), "pipes": {}, "builds": {1: _tank_at(Vector2i(20, 10))}}
	t.near(Water.fills_an_hour(state), Water.LID_FILLS, "a trickle off its lid")
	_pipe(state, Rect2i(14, 10, 6, 1))
	t.near(Water.fills_an_hour(state), Water.LID_FILLS + 16.0 * Water.ROOF_FILLS, "and more off a roof that's joined")
	t.eq(Water.brings_a_day(state), 17, "")
	state.roofs[Vector2i(21, 11)] = {}
	Pipes.changed()
	t.near(Water.fills_an_hour(state), 16.0 * Water.ROOF_FILLS, "nothing off its lid under a roof")
	t.near(Water.fills_an_hour({"roofs": {}, "pipes": {}, "builds": {}}), 0.0, "no tank")


# What the numbers on the tank go by.
func test_rain_a_day_is_what_falls(t) -> void:
	var hours := 0.0
	var days := 0
	for n in range(1, 60):
		for d in range(3, 40):
			var fell := Water.rain_hours(n, d, 23.0)
			hours += fell.light + fell.heavy * Water.HEAVY_TIMES
			days += 1
	t.ok(absf(hours / days - Water.RAIN_A_DAY) < 0.2, "%.2f" % (hours / days))


func _roof(cells: Rect2i) -> Dictionary:
	var out := {}
	for cell in Plot.cells(cells):
		out[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": "Sam"}
	return out


func _tank_at(cell: Vector2i, extra := {}) -> Dictionary:
	return {"what": "tank", "cell": cell, "turn": 0, "left": 0, "water": 0}.merged(extra, true)


func _pipe(state: Dictionary, cells: Rect2i) -> void:
	for cell in Plot.cells(cells):
		state.pipes[cell] = true
	Pipes.changed()


func test_roofs_join_up_side_by_side(t) -> void:
	var roofs := _roof(Rect2i(0, 0, 3, 2))
	roofs.merge(_roof(Rect2i(10, 10, 2, 2)))
	roofs[Vector2i(3, 2)] = roofs[Vector2i(0, 0)]
	var found := Water.roofs_of({"roofs": roofs})
	var sizes := found.map(func(roof): return roof.size())
	sizes.sort()
	t.eq(sizes, [1, 4, 6], "corner to corner is two roofs")


func test_covered(t) -> void:
	var state := {"roofs": {Vector2i(3, 3): {}}}
	t.ok(Water.is_covered(state, [Vector2i(2, 2), Vector2i(3, 3)]), "one under a roof")
	t.ok(not Water.is_covered(state, [Vector2i(2, 2)]), "none")
	t.ok(not Water.is_covered({"roofs": {}}, [Vector2i(3, 3)]), "no roofs")


func test_joined_and_why_idle(t) -> void:
	var state := {"roofs": {}, "pipes": {}, "builds": {
		1: {"what": "sprinkler", "cell": Vector2i(10, 10), "turn": 0, "left": 0},
		2: _tank_at(Vector2i(14, 10)),
		3: {"what": "garden_tap", "cell": Vector2i(12, 11), "turn": 0, "left": 0},
	}}
	Pipes.changed()
	t.eq(Water.why_idle(state, 1), Pipes.NOT_JOINED)
	t.eq(Pipes.left_out(state), [1, 3])
	_pipe(state, Rect2i(11, 10, 3, 1))
	t.eq(Pipes.left_out(state), [], "beside a pipe is joined")
	t.eq(Water.why_idle(state, 1), Water.TANK_DRY)
	t.eq(Water.why_idle(state, 3), "", "a tap always gives water")
	state.builds[2].water = 1
	t.eq(Water.why_idle(state, 1), "")
	state.pipes.erase(Vector2i(13, 10))
	Pipes.changed()
	t.eq(Pipes.left_out(state), [1, 3], "a gap in the pipe")


func test_joining_up_uses_the_pipes_there_are(t) -> void:
	var state := {"roofs": {}, "pipes": {}, "builds": {
		1: {"what": "sprinkler", "cell": Vector2i(10, 10), "turn": 0, "left": 0},
		2: _tank_at(Vector2i(20, 10)),
		3: {"what": "sprinkler", "cell": Vector2i(10, 12), "turn": 0, "left": 0},
	}}
	Pipes.changed()
	var cells := Pipes.way_to_all(state, [1, 3])
	for cell in cells:
		state.pipes[cell] = true
	Pipes.changed()
	t.eq(Pipes.left_out(state), [], "both")
	t.ok(cells.size() <= 12, "the second goes on from the first: %d" % cells.size())
	t.eq(Pipes.way_to_all(state, [1, 3]), [] as Array[Vector2i], "nothing more to lay")
	state.builds.erase(2)
	Pipes.changed()
	t.eq(Pipes.way_to_all(state, [1, 3]), [] as Array[Vector2i], "nor without a tank")
	t.eq(Pipes.lay_to(state, [{Vector2i(3, 3): true}]), [] as Array[Vector2i], "")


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
