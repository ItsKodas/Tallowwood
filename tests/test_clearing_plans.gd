extends "res://tests/building_land.gd"

# Clearing plans: your own from anywhere, a friend's only from close by, and planned builds only when asked.
# Sam and Jo stand up by the road, a long way from FAR_CELL.

const FAR_CELL := Vector2i(12, 30)


func near_cell() -> Vector2i:
	return Vector2i(land.spot_of(SAM).floor()) + Vector2i(1, 2)


func clear(at: Vector2i, name := SAM, extra := {}) -> String:
	return land.request(name, "unplan", {"from": at, "to": at}.merged(extra))


func want(name: String, cell: Vector2i) -> int:
	land.request(name, "want", {"what": "crate", "cell": cell, "turn": 0})
	for id in land.state.wanted:
		if land.state.wanted[id].cell == cell:
			return id
	return 0


func test_own_plans_clear_from_anywhere(t):
	begin()
	var at := Edges.of_cell(FAR_CELL)
	draw("timber_floor", at)
	t.eq(clear(at), "", "")
	t.eq(land.state.plans, {}, "Sam's own, far away")


func test_a_friends_far_plan_stays(t):
	begin()
	var at := Edges.of_cell(FAR_CELL)
	draw("timber_floor", at, at, false, JO)
	t.eq(clear(at), "", "no complaint")
	t.ok(land.state.plans.has(at), "Jo's plan is still there")


func test_a_friends_near_plan_clears_unless_mine_only(t):
	begin()
	var at := Edges.of_cell(near_cell())
	draw("timber_floor", at, at, false, JO)
	clear(at, SAM, {"mine_only": true})
	t.ok(land.state.plans.has(at), "mine_only leaves it")
	clear(at)
	t.ok(not land.state.plans.has(at), "close by, it goes")


func test_unplan_leaves_wants_unless_asked(t):
	begin()
	var mine := want(SAM, FAR_CELL)
	var jos := want(JO, FAR_CELL + Vector2i(4, 0))
	t.ok(mine != 0 and jos != 0, "both planned")
	var low := Edges.of_cell(FAR_CELL - Vector2i(2, 2))
	var high := Edges.of_cell(FAR_CELL + Vector2i(8, 4))
	land.request(SAM, "unplan", {"from": low, "to": high})
	t.eq(land.state.wanted.size(), 2, "no flag, no wants cleared")
	land.request(SAM, "unplan", {"from": low, "to": high, "my_wants": true})
	t.eq(land.state.wanted.keys(), [jos], "only Sam's own want goes")


func test_a_friends_far_want_stays(t):
	begin()
	var id := want(JO, FAR_CELL)
	t.eq(land.request(SAM, "unwant", {"id": id}), "", "")
	t.ok(land.state.wanted.has(id), "too far to clear Jo's")
	land.stand(SAM, Vector2(FAR_CELL) + Vector2(-1.5, 0.5))
	land.request(SAM, "unwant", {"id": id})
	t.ok(not land.state.wanted.has(id), "standing beside it, it goes")


func test_own_want_clears_from_anywhere(t):
	begin()
	var id := want(SAM, FAR_CELL)
	land.request(SAM, "unwant", {"id": id})
	t.ok(not land.state.wanted.has(id), "")


# Lots of people each with as much planned as they can have, on a land that's been lived in, can still be sent to someone
# joining.
func test_six_planners_can_still_join(t):
	start(["P0", "P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8", "P9"])
	clear_land()
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	var goods := Things.ITEMS.keys().filter(func(item): return Things.ITEMS[item].get("stack", Things.STACK) > 1)
	for i in 60:
		var cell := Vector2i(2 + (i % 12) * 3, Plot.SIZE.y - 3 - (i / 12) * 3)
		var slots := []
		for s in Things.BUILDS.crate.slots:
			slots.append({"item": goods[luck.randi() % goods.size()], "count": Things.STACK})
		land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": cell, "turn": 0, "left": 0, "by": "P0", "slots": slots}})
	# Every tile and every edge of the land planned, which is more than any one person may plan, shared out between them.
	var plans := {}
	var wanted := {}
	var n := 0
	for x in Plot.SIZE.x:
		for y in Plot.SIZE.y:
			var cell := Vector2i(x, y)
			for at in [Edges.of_cell(cell), Edges.between(cell, cell + Vector2i.RIGHT), Edges.between(cell, cell + Vector2i.DOWN)]:
				plans[at] = {"what": "timber_floor" if Edges.is_cell(at) else "timber_wall", "by": "P%d" % (n % 10)}
				n += 1
	for p in 10:
		for i in Carpentry.MOST_WANTED:
			wanted[land.state.next_id + p * 1000 + i] = {"what": "crate", "cell": Vector2i(luck.randi_range(0, Plot.SIZE.x - 1), luck.randi_range(0, Plot.SIZE.y - 1)), "turn": luck.randi() % 4, "by": "P%d" % p}
	land.state.plans = plans
	land.state.wanted = wanted
	t.ok(not Messages.is_too_big("welcome", {"state": land.state}), "ten full planners, sent to someone joining")


# Dragging the clearing tool counts and clears only my own plans.
func test_the_clear_tool_counts_only_mine(t):
	begin()
	var mine := Edges.of_cell(FAR_CELL)
	var jos := Edges.of_cell(FAR_CELL + Vector2i(1, 0))
	draw("timber_floor", mine)
	draw("timber_floor", jos, jos, false, JO)
	want(SAM, FAR_CELL + Vector2i(0, 2))
	want(JO, FAR_CELL + Vector2i(1, 2))
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var asked := []
	var hear := func(action, _why): asked.append(action)
	Session.answered.connect(hear)
	var drafting := Drafting.new(StandardMaterial3D.new())
	drafting.clear(Vector2(FAR_CELL) + Vector2(0.5, 0.5), true, true)
	drafting.clear(Vector2(FAR_CELL) + Vector2(1.5, 2.5), false, true)
	t.eq(drafting.note, "Clear 2 plans", "my floor and my crate, not Jo's")
	drafting.clear(Vector2(FAR_CELL) + Vector2(1.5, 2.5), false, false)
	t.eq(asked, ["unplan"], "one request")
	t.ok(land.state.plans.has(jos) and land.state.wanted.values().any(func(one): return one.by == JO), "Jo's are still there")
	t.ok(not land.state.plans.has(mine) and not land.state.wanted.values().any(func(one): return one.by == SAM), "mine are gone")
	Session.answered.disconnect(hear)
	drafting.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
