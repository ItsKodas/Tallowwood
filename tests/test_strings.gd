extends "res://tests/helper.gd"

# Strings of lights hung between posts and walls: the rules, the host, old saves and visitors.

const WALL := {"what": "timber_wall", "drew": SAM, "built": SAM}


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 6.5))


func put(build: Dictionary) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": build.merged({"left": 0}, false)})
	return id


# A post placed freely, at a spot.
func post_at(spot: Vector2, left := 0) -> int:
	return put({"what": Strings.POST, "cell": Vector2i(spot.floor()), "turn": 0, "at": spot, "angle": 0, "left": left, "by": SAM})


# A string put straight into the state, without asking the host.
func strung(from: Variant, to: Variant, what := "string_lights") -> int:
	var id: int = land.state.next_id
	land.state.strings[id] = {"what": what, "from": from, "to": to, "by": SAM}
	land.state.next_id = id + 1
	return id


func wall(a: Vector2i, b: Vector2i) -> Vector2i:
	var edge := Edges.between(a, b)
	land.state.walls[edge] = WALL.duplicate()
	return edge


func test_sag_and_bulbs(t):
	begin()
	t.ok(is_equal_approx(Strings.sag(2.0), 0.1), "a short one barely sags")
	t.ok(is_equal_approx(Strings.sag(10.0), 0.4), "no more than 0.4")
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	var c := post_at(Vector2(25.0, 6.5))
	var long := strung(a, b)
	var bulbs := Strings.bulbs(land.state, land.state.strings[long])
	t.eq(bulbs.size(), 9, "one every half tile on 4 tiles")
	t.ok(bulbs[0].is_equal_approx(Vector3(20.5, Strings.HOOK_HIGH, 6.5)), "starts at a hook: %s" % bulbs[0])
	t.ok(bulbs[8].is_equal_approx(Vector3(24.5, Strings.HOOK_HIGH, 6.5)), "ends at the other")
	t.ok(is_equal_approx(bulbs[4].y, Strings.HOOK_HIGH - Strings.sag(4.0)), "dips most in the middle: %f" % bulbs[4].y)
	for bulb in bulbs:
		t.ok(bulb.y >= Strings.LOWEST - 0.001, "above everyone's head")
	t.eq(Strings.bulbs(land.state, land.state.strings[strung(b, c)]).size(), 3, "at least three")


func test_why_not_span(t):
	begin()
	var from := Vector2(20.5, 6.5)
	t.eq(Strings.why_not_span(land.state, from, from + Vector2(8.0, 0.0), []), "", "8 is fine")
	t.eq(Strings.why_not_span(land.state, from, from + Vector2(8.01, 0.0), []), Strings.TOO_LONG, "")
	var edge := wall(Vector2i(22, 6), Vector2i(23, 6))
	t.eq(Strings.why_not_span(land.state, from, from + Vector2(4.0, 0.0), []), Strings.WALL_IN_WAY, "through a wall")
	t.eq(Strings.why_not_span(land.state, from, from + Vector2(4.0, 0.0), [edge]), "", "unless it's hung on it")
	put({"what": "parking_bay", "cell": Vector2i(20, 10), "turn": 0})
	t.eq(Strings.why_not_span(land.state, Vector2(19.5, 12.5), Vector2(24.5, 12.5), []), Strings.OVER_PARKING, "")
	t.eq(Strings.why_not_span(land.state, Vector2(19.5, 18.5), Vector2(24.5, 18.5), []), "", "clear of it")


func test_why_not_hooks(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(23.5, 6.5))
	var unfinished := post_at(Vector2(20.5, 8.5), 1)
	t.eq(Strings.why_not(land.state, "string_lights", a, b), "", "two finished posts")
	t.eq(Strings.why_not(land.state, "string_lights", a, unfinished), Homestead.GONE, "not finished")
	t.eq(Strings.why_not(land.state, "string_lights", a, 999), Homestead.GONE, "not there")
	t.eq(Strings.why_not(land.state, "string_lights", a, a), Strings.SAME_HOOK, "")
	t.eq(Strings.why_not(land.state, "lantern", a, b), Homestead.NONSENSE, "not a string")
	strung(a, b)
	t.eq(Strings.why_not(land.state, "christmas_lights", b, a), Strings.ALREADY, "either way round")
	for i in 3:
		strung(a, post_at(Vector2(20.5 + i, 4.5)))
	t.eq(Strings.on_hook(land.state, a).size(), 4, "")
	t.eq(Strings.why_not(land.state, "string_lights", a, post_at(Vector2(19.5, 8.5))), Strings.POST_FULL, "a fifth")
	land.state.plans[Edges.between(Vector2i(25, 6), Vector2i(26, 6))] = {"what": "timber_wall", "by": SAM}
	t.eq(Strings.why_not(land.state, "string_lights", b, Edges.between(Vector2i(25, 6), Vector2i(26, 6))), Homestead.GONE, "only drawn")
	var edge := wall(Vector2i(25, 8), Vector2i(26, 8))
	t.eq(Strings.why_not(land.state, "string_lights", b, edge), "", "a built wall")
	for bad in ["5", 5.0, {"post": b}, Vector2i(51, 13), Vector2(25.0, 8.0), null]:
		t.ok(Strings.why_not(land.state, "string_lights", bad, b) in [Homestead.NONSENSE, Homestead.GONE], "refused: %s" % [bad])


func test_wall_hook_stands_off_the_side_facing_the_other_end(t):
	begin()
	var edge := wall(Vector2i(25, 6), Vector2i(26, 6))
	t.ok(Strings.flat_of(land.state, edge, Vector2(20.0, 6.5)).is_equal_approx(Vector2(26.0 - Strings.HOOK_OUT, 6.5)), "on the left side")
	t.ok(Strings.flat_of(land.state, edge, Vector2(30.0, 6.5)).is_equal_approx(Vector2(26.0 + Strings.HOOK_OUT, 6.5)), "on the right side")


func test_crossing(t):
	begin()
	var edge := Edges.between(Vector2i(22, 6), Vector2i(23, 6))
	var over := strung(post_at(Vector2(20.5, 6.5)), post_at(Vector2(24.5, 6.5)))
	var other := wall(Vector2i(26, 8), Vector2i(27, 8))
	var on_it := strung(post_at(Vector2(24.5, 8.5)), other)
	t.eq(Strings.crossing(land.state, edge), [over], "")
	t.eq(Strings.crossing(land.state, other), [], "hung on it doesn't count: %d" % on_it)


func test_middle_and_far(t):
	begin()
	var id := strung(post_at(Vector2(20.5, 6.5)), post_at(Vector2(24.5, 6.5)))
	var string: Dictionary = land.state.strings[id]
	t.ok(Strings.middle(land.state, string).is_equal_approx(Vector2(22.5, 6.5)), "")
	t.ok(is_equal_approx(Strings.far_from(land.state, string, Vector2(24.5, 9.5)), 3.0), "to the nearest point")
	t.ok(is_equal_approx(Strings.far_from(land.state, string, Vector2(27.5, 6.5)), 3.0), "past the end")


func hang(name: String, from: Variant, to: Variant, what := "string_lights") -> String:
	return land.request(name, "hang", {"what": what, "from": from, "to": to})


func test_hang_and_pay(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	give(SAM, {"grass": 3})
	land.take_changes()
	t.eq(hang(SAM, a, b), "", "")
	t.eq(bar_count(SAM, "grass"), 1, "paid 2")
	t.eq(land.state.strings.values(), [{"what": "string_lights", "from": a, "to": b, "by": SAM}], "")
	var copy := {"strings": {}, "next_id": 1}
	for change in land.take_changes():
		if change.do == "string":
			Homestead.apply(copy, change)
	t.eq(copy.strings, land.state.strings, "every PC gets it")
	t.eq(copy.next_id, land.state.next_id, "and counts on from it")
	t.eq(hang(SAM, a, b), Strings.ALREADY, "")


func test_christmas_needs_glass(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	give(SAM, {"grass": 2})
	t.eq(hang(SAM, a, b, "christmas_lights"), Homestead.NOT_ENOUGH, "")
	give(SAM, {"glass": 1})
	t.eq(hang(SAM, a, b, "christmas_lights"), "", "")
	t.eq(bar_count(SAM, "glass"), 0, "")


func test_bad_hooks_are_refused(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	give(SAM, {"grass": 20})
	for bad in ["5", 5.0, {"post": a}, Vector2i(3, 3), Vector2(20.5, 6.5), [a], null, true]:
		t.ok(hang(SAM, bad, a) in [Homestead.NONSENSE, Homestead.GONE], "from %s" % [bad])
		t.ok(hang(SAM, a, bad) in [Homestead.NONSENSE, Homestead.GONE], "to %s" % [bad])
	t.eq(land.request(SAM, "hang", {"what": 5, "from": a, "to": a}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "hang", {"what": "bench", "from": a, "to": post_at(Vector2(21.5, 6.5))}), Homestead.NONSENSE, "")
	t.eq(land.state.strings, {}, "nothing stored")
	t.eq(bar_count(SAM, "grass"), 20, "nothing paid")


func test_hanging_from_a_post_taken_down_is_refused(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	give(SAM, {"grass": 2})
	t.eq(land.request(JO, "take_down", {"id": a}), "", "")
	t.eq(hang(SAM, a, b), Homestead.GONE, "")


func test_reach(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	give(SAM, {"grass": 2})
	land.stand(SAM, Vector2(36.5, 6.5))
	t.eq(hang(SAM, a, b), Homestead.TOO_FAR, "the second hook is too far off")
	t.eq(hang(SAM, b, a), Homestead.TOO_FAR, "")


func test_unhang_gives_back(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	give(SAM, {"grass": 2})
	hang(SAM, a, b)
	var id: int = land.state.strings.keys()[0]
	t.eq(land.request(JO, "unhang", {"id": 999}), Homestead.GONE, "")
	land.stand(JO, Vector2(22.5, 18.5))
	t.eq(land.request(JO, "unhang", {"id": id}), Homestead.TOO_FAR, "measured to the nearest point")
	land.stand(JO, Vector2(22.5, 14.0))
	t.eq(land.request(JO, "unhang", {"id": id}), "", "")
	t.eq(bar_count(JO, "grass"), 2, "")
	t.eq(land.state.strings, {}, "")
	var removed: Array = land.take_changes().filter(func(change): return change.do == "removed")
	t.eq(removed.size(), 1, "")
	t.eq([removed[0].what, removed[0].gives, removed[0].by], ["string_lights", {"grass": 2}, JO], "")


func test_taking_down_a_post_takes_its_strings(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	var c := post_at(Vector2(20.5, 9.5))
	give(SAM, {"grass": 2, "glass": 1})
	give(JO, {"grass": 2})
	hang(SAM, a, b, "christmas_lights")
	hang(JO, c, a)
	fill_bar(SAM)
	fill_pack(SAM)
	t.ok(land.request(SAM, "take_down", {"id": a}) != "", "no room")
	t.eq([land.state.strings.size(), land.state.builds.has(a)], [2, true], "nothing came down")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR), "pack": Bag.empty(land.state.people[SAM].pack.size())})
	land.take_changes()
	t.eq(land.request(SAM, "take_down", {"id": a}), "", "")
	var changes := land.take_changes()
	var order := changes.map(func(change): return change.do + (str(change.id) if change.has("id") else ""))
	var post_goes: int = order.find("build%d" % a)
	var last_string := -1
	for i in order.size():
		if order[i].begins_with("string"):
			last_string = i
	t.ok(post_goes > last_string and last_string >= 0, "strings first: %s" % [order])
	t.eq(changes.filter(func(change): return change.do == "string").size(), 2, "")
	t.eq([bar_count(SAM, "grass"), bar_count(SAM, "glass"), bar_count(SAM, "wood")], [4, 1, 1], "everything came back")
	t.eq(land.state.strings, {}, "")


func test_wall_taken_down_takes_its_strings(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var edge := wall(Vector2i(24, 6), Vector2i(25, 6))
	give(SAM, {"grass": 2})
	t.eq(hang(SAM, a, edge), "", "")
	t.eq(land.request(SAM, "take_piece", {"at": edge}), "", "")
	t.eq([land.state.strings, land.state.walls.has(edge)], [{}, false], "")
	t.eq(bar_count(SAM, "grass"), 2, "")


func test_wall_cant_be_built_across_a_string(t):
	begin()
	strung(post_at(Vector2(20.5, 6.5)), post_at(Vector2(24.5, 6.5)))
	var edge := Edges.between(Vector2i(22, 6), Vector2i(23, 6))
	land.state.floors[Vector2i(22, 6)] = {"what": "timber_floor", "drew": SAM, "built": SAM}
	t.eq(Carpentry.why_not(land.state, "timber_wall", edge, []), Strings.IN_THE_WAY, "")
	var beside := Edges.between(Vector2i(22, 6), Vector2i(22, 7))
	t.eq(Carpentry.why_not(land.state, "timber_wall", beside, []), "", "a wall beside it is fine")


func test_moving_a_post_keeps_or_refuses_its_strings(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	strung(a, b)
	t.eq(land.request(SAM, "move", {"id": b, "cell": Vector2i(26, 6), "turn": 0, "at": Vector2(26.5, 6.5), "angle": 0}), "", "")
	t.eq(land.state.strings.size(), 1, "the string went with it")
	t.eq(land.request(SAM, "move", {"id": b, "cell": Vector2i(29, 6), "turn": 0, "at": Vector2(29.5, 6.5), "angle": 0}), Strings.TOO_LONG, "")
	t.eq(Plot.middle_of(land.state.builds[b]), Vector2(26.5, 6.5), "it stayed")


# What a move is shown as before it's asked for (Hands) agrees with what the host says.
func test_a_move_is_previewed_as_the_host_sees_it(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	strung(a, b)
	var to := Homestead.where(Strings.POST, {"cell": Vector2i(29, 6), "turn": 0, "at": Vector2(29.5, 6.5), "angle": 0})
	t.eq(Homestead.why_not_move(land.state, b, to, []), Strings.TOO_LONG, "too long")
	wall(Vector2i(22, 8), Vector2i(22, 9))
	wall(Vector2i(21, 8), Vector2i(21, 9))
	to = Homestead.where(Strings.POST, {"cell": Vector2i(21, 10), "turn": 0, "at": Vector2(21.5, 10.5), "angle": 0})
	t.eq(Homestead.why_not_move(land.state, b, to, []), Strings.WALL_IN_WAY, "a wall in the way")
	to = Homestead.where(Strings.POST, {"cell": Vector2i(25, 7), "turn": 0, "at": Vector2(25.5, 7.5), "angle": 0})
	t.eq(Homestead.why_not_move(land.state, b, to, []), "", "near enough")


func test_string_kinds_cant_be_placed_or_planned(t):
	begin()
	give(SAM, {"grass": 2})
	t.eq(land.request(SAM, "place", {"what": "string_lights", "cell": Vector2i(22, 8), "turn": 0}), Homestead.NONSENSE, "")
	land.state.wanted[50] = {"what": "string_lights", "cell": Vector2i(22, 8), "turn": 0, "by": SAM}
	Carpentry.drop_bad_plans(land.state)
	t.ok(not land.state.wanted.has(50), "")


func test_race_for_the_last_place(t):
	begin()
	var a := post_at(Vector2(22.5, 8.5))
	for i in 3:
		strung(a, post_at(Vector2(20.5 + i, 4.5)))
	give(SAM, {"grass": 2})
	give(JO, {"grass": 2})
	t.eq(hang(JO, a, post_at(Vector2(20.5, 10.5))), "", "first")
	t.eq(hang(SAM, a, post_at(Vector2(24.5, 10.5))), Strings.POST_FULL, "second")
	t.eq(bar_count(SAM, "grass"), 2, "")


# The land as an old save had it: string lights as builds, and no strings.
func reopen() -> Homestead:
	var old: Dictionary = land.state.duplicate(true)
	old.erase("strings")
	old.erase("strings_from_builds")
	return Homestead.new(old, {})


func old_light(build: Dictionary) -> int:
	var id: int = land.state.next_id
	land.state.builds[id] = build.merged({"what": "string_lights", "left": 0, "by": JO}, false)
	land.state.next_id = id + 1
	return id


func posts_of(state: Dictionary) -> Array:
	var out: Array = state.builds.values().filter(func(build): return build.what == Strings.POST)
	out.sort_custom(func(a, b): return a.at.x + a.at.y < b.at.x + b.at.y)
	return out


func test_old_light_becomes_posts_and_a_string(t):
	begin()
	old_light({"cell": Vector2i(20, 5), "turn": 0})
	old_light({"cell": Vector2i(30, 3), "turn": 1, "left": 2})
	old_light({"cell": Vector2i(25, 12), "turn": 0, "at": Vector2(26.5, 12.5), "angle": 30})
	var opened := reopen()
	var state := opened.state
	t.ok(not state.builds.values().any(func(build): return build.what == "string_lights"), "no old ones left")
	t.eq(posts_of(state).size(), 6, "two posts each")
	t.eq(state.strings.size(), 3, "one string each")
	for string in state.strings.values():
		t.eq([string.what, string.by], ["string_lights", JO], "kept who made it")
		t.ok(Strings.is_hook(state, string.from) and Strings.is_hook(state, string.to), "finished posts")
	var flat := posts_of(state).map(func(post): return post.at)
	t.ok(flat.has(Vector2(20.2, 5.5)) and flat.has(Vector2(22.8, 5.5)), "lined up: %s" % [flat])
	t.ok(flat.any(func(at): return at.is_equal_approx(Vector2(30.5, 5.8))) and flat.any(func(at): return at.is_equal_approx(Vector2(30.5, 3.2))), "turned")
	var turned := Vector2(1.3, 0.0).rotated(deg_to_rad(30))
	t.ok(flat.any(func(at): return at.is_equal_approx(Vector2(26.5, 12.5) + turned)), "free, along its angle")
	t.eq(state.strings_from_builds, true, "")


# An old light whose end tile is the only way into a fenced-off yard: a post there would shut the yard, so it isn't put
# there.
func test_an_old_light_never_shuts_a_way(t):
	begin()
	var yard := Rect2i(16, 3, 4, 5)
	for cell in Plot.cells(yard):
		for side in Plot.SIDES:
			if not yard.has_point(cell + side) and cell + side != Vector2i(20, 5):
				wall(cell, cell + side)
	old_light({"cell": Vector2i(20, 5), "turn": 0})
	var state := reopen().state
	var blocked := Plot.blocked(state)
	for post in posts_of(state):
		t.ok(Orders.leaves_a_way(post, blocked), "post at %s leaves a way" % post.at)
	t.ok(not posts_of(state).any(func(post): return Plot.cells_of(post).has(Vector2i(20, 5))), "nothing in the gateway")


# One placed freely could have a wall built right across it. Its string would go through the wall, so it becomes piles.
func test_an_old_light_across_a_wall_becomes_piles(t):
	begin()
	wall(Vector2i(22, 6), Vector2i(23, 6))
	old_light({"cell": Vector2i(21, 6), "turn": 0, "at": Vector2(22.5, 6.5), "angle": 0})
	var state := reopen().state
	t.eq([posts_of(state).size(), state.strings.size()], [0, 0], "no string through the wall")
	t.ok(state.builds.values().any(func(build): return Things.is_pile(build.what)), "left in piles")


# A wall someone has planned is kept clear, so a friend's lights can't stop it being built.
func test_cant_hang_across_a_planned_wall(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	land.state.plans[Edges.between(Vector2i(22, 6), Vector2i(23, 6))] = {"what": "timber_wall", "by": JO}
	t.eq(Strings.why_not(land.state, "string_lights", a, b), Strings.WALL_IN_WAY, "")


func test_old_light_with_no_room_becomes_piles(t):
	begin()
	put({"what": "crate", "cell": Vector2i(20, 5), "turn": 0})
	put({"what": "crate", "cell": Vector2i(22, 5), "turn": 0})
	old_light({"cell": Vector2i(20, 5), "turn": 0})
	var state := reopen().state
	t.eq([posts_of(state).size(), state.strings.size()], [0, 0], "no posts")
	var piles: Array = state.builds.values().filter(func(build): return build.what == "pile")
	var held := {}
	for pile in piles:
		for slot in pile.slots:
			if slot != null:
				held[slot.item] = held.get(slot.item, 0) + slot.count
	t.eq(held, {"wood": 2, "grass": 4}, "what it cost, in piles")


func test_old_plan_becomes_two_post_plans(t):
	begin()
	land.state.wanted[land.state.next_id] = {"what": "string_lights", "cell": Vector2i(20, 8), "turn": 0, "by": JO}
	land.state.next_id += 1
	var state := reopen().state
	var wants: Array = state.wanted.values()
	t.eq(wants.map(func(want): return want.what), [Strings.POST, Strings.POST], "")
	t.eq(wants.map(func(want): return want.by), [JO, JO], "")


func test_conversion_runs_once(t):
	begin()
	old_light({"cell": Vector2i(20, 5), "turn": 0})
	var state := reopen().state
	var again := Homestead.new(state.duplicate(true), {}).state
	t.eq(posts_of(again).size(), 2, "")
	t.eq(again.strings.size(), 1, "")


func test_drop_bad_strings(t):
	begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	var good := strung(a, b)
	strung(a, 999)
	strung(a, Edges.between(Vector2i(25, 8), Vector2i(26, 8)))
	land.state.strings[land.state.next_id] = {"what": "lantern", "from": a, "to": b, "by": SAM}
	land.state.next_id += 1
	land.state.strings[land.state.next_id] = {"what": "string_lights", "from": a, "to": b}
	land.state.next_id += 1
	land.state.strings[land.state.next_id] = "nonsense"
	land.state.next_id += 1
	var state := Homestead.new(land.state.duplicate(true), {}).state
	t.eq(state.strings.keys(), [good], "")
	# A save whose count of ids fell behind its strings: the next thing made never takes a string's id.
	land.state.strings = {good: land.state.strings[good]}
	land.state.next_id = good
	state = Homestead.new(land.state.duplicate(true), {}).state
	t.ok(state.next_id > good, "ids go on past the strings")


func worth_of(kind: String, at: Vector2) -> Array:
	return Rest.around(land.state, at, 22.0).filter(func(one): return one.kind == kind).map(func(one): return snappedf(one.worth, 0.01))


func test_strings_count_from_their_middle(t):
	begin()
	strung(post_at(Vector2(18.5, 6.5)), post_at(Vector2(26.5, 6.5)))
	t.eq(worth_of("string_lights", Vector2(22.5, 11.5)), [0.6], "5 from the middle")
	t.eq(worth_of("string_lights", Vector2(27.5, 10.5)), [], "near an end but far from the middle")
	strung(post_at(Vector2(20.5, 9.5)), post_at(Vector2(24.5, 9.5)), "christmas_lights")
	t.eq(worth_of("string_lights", Vector2(22.5, 11.5)), [0.6, 0.18], "Christmas lights are string lights too, and only one counts in full")
	t.eq(Rest.around(land.state, Vector2(22.5, 11.5), 12.0).filter(func(one): return one.kind == "string_lights").map(func(one): return snappedf(one.worth, 0.01)), [0.1, 0.03], "by day")
	land.state.floors[Vector2i(22, 6)] = {"what": "timber_floor", "drew": SAM, "built": SAM}
	t.eq(worth_of("string_lights", Vector2(22.5, 11.5)), [0.6], "one indoors doesn't count")


func test_praise_names_who_hung_them(t):
	begin()
	var id := strung(post_at(Vector2(20.5, 6.5)), post_at(Vector2(24.5, 6.5)))
	put({"what": "pond", "cell": Vector2i(22, 9), "turn": 0})
	t.eq(Homestead.by_of(land.state, id), SAM, "")
	var luck := RandomNumberGenerator.new()
	var heard := {}
	for i in 40:
		luck.seed = i
		heard[Rest.remark(land.state, Vector2(22.5, 8.0), 22.0, luck)] = true
	t.ok(heard.keys().any(func(words): return "Sam" in words), "someone says who hung them: %s" % [heard.keys()])
