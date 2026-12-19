extends "res://tests/build_main.gd"

# Folks, on a whole game screen: round a wall and into bed from its free side, out of a side that's free, a friend seen
# already asleep, and lying down on the ground without spinning round or sliding off as I get up.

const STEP := 0.05


func tell() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


# A bed just north of me, its foot towards me, with a wall all along its west side. I'm a little west of its middle, so
# that's the side nearer me.
func walled_bed() -> int:
	clear_land()
	var me := Vector2i(main.folks.spot.floor())
	main.folks.spot = Vector2(me) + Vector2(0.2, 0.6)
	land.stand(SAM, main.folks.spot)
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "bed", "cell": me + Vector2i(0, -2), "turn": 0, "left": 0, "by": SAM}})
	wall(id, Vector2i.LEFT)
	tell()
	main.folks.step(STEP)
	return id


func wall(id: int, way: Vector2i) -> void:
	var rect := Plot.area(land.state.builds[id])
	for cell in Plot.cells(rect):
		if not rect.has_point(cell + way):
			land.change({"do": "piece", "at": Edges.between(cell, cell + way), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})


func ask(name: String, action: String, args := {}) -> void:
	t_said = land.request(name, action, args)
	tell()


var t_said := ""


# Steps everyone along until done says so, or for at most this long. Gives how many steps it took.
func until(done: Callable, longest := 6.0, each := Callable()) -> int:
	var steps := 0
	while not done.call() and steps * STEP < longest:
		main.folks.step(STEP)
		if each.is_valid():
			each.call()
		steps += 1
	return steps


# The big turns in these that come all at once: turning smoothly, each step turns them part of the rest of the way, so a big
# step is followed by a smaller one the same way.
static func snaps(turns: Array) -> Array:
	var out := []
	for i in turns.size():
		var next: float = turns[i + 1] if i + 1 < turns.size() else 0.0
		if absf(turns[i]) > 0.4 and not (signf(next) == signf(turns[i]) and absf(next) > absf(turns[i]) * 0.2):
			out.append([i, turns[i], next])
	return out


func me() -> Person:
	return main.folks.person_of(SAM)


func where(person: Person) -> Vector2:
	return Vector2(person.position.x, person.position.z)


func test_into_bed_round_the_wall(t):
	await open_main()
	var id := walled_bed()
	var bed: Dictionary = land.state.builds[id]
	var blocked := Plot.blocked(land.state)
	ask(SAM, "lie_down", {"bed": id})
	t.eq(t_said, "", "allowed to lie down")
	var was := [where(me())]
	var crossed := []
	var sat_at := []
	until(func(): return me().lying() >= 1.0, 8.0, func():
		var now := where(me())
		if not Edges.is_clear(was[0], now, blocked.edges):
			crossed.append([was[0], now])
		if me()._sits >= 0.0 and sat_at.is_empty():
			sat_at.append(now)
		was[0] = now)
	t.eq(crossed, [], "never through the wall")
	t.eq(me().lying(), 1.0, "lying in it")
	t.ok(not sat_at.is_empty() and sat_at[0].x > Plot.middle_of(bed).x, "sat on the east edge, the free one: %s" % [sat_at])
	until(func(): return id in main.folks.tucked_in(), 1.0)
	t.ok(id in main.folks.tucked_in(), "tucked in")
	close_main()


func test_out_of_the_free_side(t):
	await open_main()
	var id := walled_bed()
	ask(SAM, "lie_down", {"bed": id})
	until(func(): return me().lying() >= 1.0, 8.0)
	ask(SAM, "get_up")
	until(func(): return not main.folks._bedding.has(SAM), 4.0)
	var free := ToBed.way_in(land.state.builds[id], Plot.middle_of(land.state.builds[id]) + Vector2.RIGHT, Plot.blocked(land.state))
	t.ok(main.folks.spot.distance_to(free.stand) < 0.05, "standing beside the east side: %s" % main.folks.spot)
	t.near(angle_difference(main.folks.facing, free.side.angle()), 0.0, "facing out")
	close_main()


func test_wall_built_while_asleep(t):
	await open_main()
	var id := walled_bed()
	ask(SAM, "lie_down", {"bed": id})
	until(func(): return me().lying() >= 1.0, 8.0)
	wall(id, Vector2i.RIGHT)
	tell()
	main.folks._is_blocked_old = true
	var bed: Dictionary = land.state.builds[id]
	# Walls both sides now, so out over the foot.
	ask(SAM, "get_up")
	until(func(): return not main.folks._bedding.has(SAM), 4.0)
	var feet := Vector2.from_angle(Plot.angle_of(bed) + PI / 2.0)
	t.ok((main.folks.spot - Plot.middle_of(bed)).dot(feet) > 1.0, "out over the foot: %s" % main.folks.spot)
	close_main()


func test_friend_already_asleep(t):
	await open_main()
	var id := walled_bed()
	land.arrive(JO, Looks.clean({"name": JO, "gender": "female"}))
	land.stand(JO, Plot.middle_of(land.state.builds[id]) + Vector2(1.0, 0.0))
	land.set_person(JO, {"asleep": true, "bed": id})
	tell()
	# Where she is comes over the network, now and then, as it does for anyone.
	var heard := func():
		if main.folks.person_of(JO) != null:
			main.folks.hear(JO, {"position": land._spots[JO], "facing": 0.0, "held": "", "work": ""})
	until(func(): return main.folks.person_of(JO) != null and main.folks.person_of(JO).visible, 2.0, heard)
	var jo: Person = main.folks.person_of(JO)
	t.ok(jo != null, "there")
	t.eq(jo.lying(), 1.0, "lying in bed the first time I see her")
	t.ok(main.folks._bedding.get(JO, {}).get("done", false), "in it, not getting in")
	t.ok(id in main.folks.tucked_in(), "under the covers")
	ask(JO, "get_up")
	until(func(): return not main.folks._bedding.has(JO), 4.0, heard)
	t.ok(where(jo).x > Plot.middle_of(land.state.builds[id]).x, "got out of the east side, the free one: %s" % where(jo))
	close_main()


func test_ground_no_spin_and_no_sliding(t):
	await open_main()
	clear_land()
	tell()
	ask(SAM, "lie_down", {"bed": 0})
	var jumps := [0.0]
	var was := [me().aim()]
	until(func(): return me().lying() >= 1.0, 3.0, func():
		jumps[0] = maxf(jumps[0], absf(angle_difference(was[0], me().aim())))
		was[0] = me().aim())
	t.ok(jumps[0] < 0.5, "turns smoothly as they go down: at most %.2f a step" % jumps[0])
	var lay := me().aim()
	ask(SAM, "get_up")
	var from := main.folks.spot
	Input.action_press("move_right")
	var moved := [false]
	until(func(): return me().lying() <= 0.0, 3.0, func():
		jumps[0] = maxf(jumps[0], absf(angle_difference(was[0], me().aim())))
		was[0] = me().aim()
		if me().lying() > 0.0 and main.folks.spot != from:
			moved[0] = true)
	main.folks.step(STEP)
	Input.action_release("move_right")
	t.ok(not moved[0], "stayed put until up")
	t.ok(jumps[0] < 0.5, "no spin getting up: at most %.2f a step" % jumps[0])
	t.near(angle_difference(main.folks.facing, lay), 0.0, "facing the way I lay")
	close_main()


# A friend lying on the ground, as I see them: they lie across my screen, and getting up they turn smoothly round to the
# way they're heard facing, never in a snap.
func test_friend_gets_up_off_the_ground_smoothly(t):
	await open_main()
	clear_land()
	land.arrive(JO, Looks.clean({"name": JO, "gender": "female"}))
	land.stand(JO, main.folks.spot + Vector2(2.0, 0.0))
	tell()
	var heard := [2.0]
	var hear := func():
		if main.folks.person_of(JO) != null:
			main.folks.hear(JO, {"position": land._spots[JO], "facing": heard[0], "held": "", "work": ""})
	until(func(): return main.folks.person_of(JO) != null and main.folks.person_of(JO).visible, 2.0, hear)
	var jo: Person = main.folks.person_of(JO)
	ask(JO, "lie_down", {"bed": 0})
	until(func(): return jo.lying() >= 1.0, 3.0, hear)
	# On her own PC she's turned to the way she lay on hers.
	heard[0] = -1.0
	ask(JO, "get_up")
	var was := [jo.aim()]
	var jumps := [0.0]
	until(func(): return jo.lying() <= 0.0 and absf(angle_difference(jo.aim(), PI / 2.0 - -1.0)) < 0.1 and not main.folks._lay.has(JO), 4.0, func():
		hear.call()
		jumps[0] = maxf(jumps[0], absf(angle_difference(was[0], jo.aim())))
		was[0] = jo.aim())
	# Turning round all at once would be a step of 2.1.
	t.ok(jumps[0] < 0.8, "no snap getting up: at most %.2f a step" % jumps[0])
	t.ok(not main.folks._lay.has(JO), "up and done")
	close_main()


# Off to bed while still getting up off the ground: up first, then round to it and in, and out of it again properly.
func test_to_bed_while_getting_up(t):
	await open_main()
	var id := walled_bed()
	ask(SAM, "lie_down", {"bed": 0})
	until(func(): return me().lying() >= 1.0, 3.0)
	ask(SAM, "get_up")
	until(func(): return me().lying() < 0.6, 2.0)
	ask(SAM, "lie_down", {"bed": id})
	t.eq(t_said, "", "allowed back to bed")
	t.ok(where(me()).distance_to(Plot.middle_of(land.state.builds[id])) > 0.9, "not in the bed at once: %s" % where(me()))
	t.ok(main.is_getting_into_bed() if main.has_method("is_getting_into_bed") else main.folks.is_getting_into_bed(), "the night waits for me")
	var was := [me().aim()]
	var turns := []
	until(func(): return main.folks._bedding.get(SAM, {}).get("done", false), 8.0, func():
		if main.folks._bedding.get(SAM, {}).get("t", -1.0) < 0.0:
			turns.append(angle_difference(was[0], me().aim()))
		was[0] = me().aim())
	t.eq(snaps(turns), [], "turns smoothly all the way there")
	t.ok(main.folks._bedding.get(SAM, {}).get("done", false), "got into it")
	t.ok(not main.folks._lay.has(SAM), "not lying on the ground any more")
	t.ok(where(me()).is_equal_approx(main.folks._bedding.get(SAM, {}).get("lies_at", Vector2.INF)), "lying where a bed sleeper lies")
	ask(SAM, "get_up")
	until(func(): return not main.folks._bedding.has(SAM), 4.0)
	until(func(): return me().lying() <= 0.0, 2.0)
	t.eq(me()._lie_how, "bed", "got up out of a bed")
	for i in 20:
		main.folks.step(STEP)
	t.ok(me()._head.position.y + me()._neck.position.y + me()._chest.position.y > 1.0, "standing on the floor, not on a mattress that isn't there")
	close_main()


# Woken on the way round to bed, they stay where they'd got to.
func test_woken_on_the_way(t):
	await open_main()
	var id := walled_bed()
	ask(SAM, "lie_down", {"bed": id})
	until(func(): return where(me()).distance_to(main.folks.spot) > 0.5, 3.0)
	var got_to := where(me())
	ask(SAM, "get_up")
	main.folks.step(STEP)
	t.ok(not main.folks._bedding.has(SAM), "not going to bed")
	t.ok(main.folks.spot.distance_to(got_to) < 0.1, "still there: %s, got to %s" % [main.folks.spot, got_to])
	close_main()
