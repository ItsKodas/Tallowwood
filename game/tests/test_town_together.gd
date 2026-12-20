extends "res://tests/playing_together.gd"

# The town with friends, each on a PC of their own: joining while friends are in town, the stop running with the host away,
# two PCs in town together, ten in one cab, dropping out mid-ride and coming back, and a save from before the town.

const BUILD_MAIN := preload("res://tests/build_main.gd")
const TOWN_VIEW := preload("res://tests/test_town_view.gd")
const SAM := "Sam"
const JO := "Jo"
const KIM := "Kim"
const ALI := "Ali"
# Where anyone at the stop can hop in from.
const BY_THE_CAB := Vector2(0.3, -0.45)


func host_of() -> Node:
	return _sessions.filter(func(session): return session.is_host())[0]


# The host's day at this hour, with money for fares.
func open_at(host: Node, hour := 9.0) -> void:
	host.state.hour = hour
	host.world.change({"do": "money", "money": 100})


# Runs, a step at a time, until the check comes true, for at most so many seconds of play.
func pass_until(check: Callable, seconds: float) -> bool:
	for i in ceili(seconds / STEP):
		if check.call():
			return true
		run(STEP)
	return check.call()


# Over to the stand, from wherever they are, and in.
func hop_in(session: Node) -> void:
	session.move(BY_THE_CAB, PI, "", "", session.state.people[session.me].get("moves", 0))
	run_until(func(): return host_of().world.has_spot(session.me) and host_of().world.spot_of(session.me) == BY_THE_CAB)
	session.ask("taxi_hop_in", {})
	run_until(func(): return Homestead.where_of(host_of().state, session.me) == Town.RIDING)


# Someone rings, and the cab pulls up at the stand.
func cab_waiting(by: Node) -> void:
	by.ask("ring_taxi", {})
	run_until(func(): return not Taxi.cab_of(host_of().state, "out").is_empty())
	pass_until(func(): return Taxi.cab_of(host_of().state, "out").get("doing", "") == "waiting", 10.0)


# Walks somewhere in town, as Folks would send it.
func walk_in_town(session: Node, local: Vector2) -> void:
	session.move(Town.to_sim(local), 0.0, "", "", session.state.people[session.me].get("moves", 0))


func is_on_the_land(host: Node, name: String) -> bool:
	return Homestead.where_of(host.state, name) == Town.STOP and Plot.is_land(Vector2i(host.world.spot_of(name).floor()))


func test_join_while_friends_in_town(t):
	var sam := hosting()
	var jo := joining(JO)
	var ali := joining(ALI)
	open_at(sam)
	cab_waiting(sam)
	hop_in(sam)
	hop_in(jo)
	sam.ask("taxi_go", {})
	t.ok(pass_until(func(): return [SAM, JO].all(func(name): return Homestead.where_of(sam.state, name) == Town.IN_TOWN), 40.0), "Sam and Jo get to town")
	# Ali, still at the stop, rings for another cab, and it's waiting when Kim joins.
	cab_waiting(ali)
	t.eq(sam.state.taxi.out.get("doing", ""), "waiting", "")
	var kim := joining(KIM)
	t.eq(kim.me, KIM, "")
	t.eq([Homestead.where_of(sam.state, KIM), Homestead.where_of(kim.state, KIM)], [Town.STOP, Town.STOP], "Kim arrives at the stop")
	var blocked := Plot.blocked(sam.state)
	var at: Vector2 = sam._places[KIM].position
	t.ok(Plot.START_SPOTS.any(func(spot): return Walking.way_out(spot, blocked) == at), "at a start spot: %s" % at)
	t.eq(sam.world.spot_of(KIM), at, "")
	t.eq(kim.state.taxi.out.get("doing", ""), "waiting", "Kim sees the cab waiting")
	t.eq([Homestead.where_of(kim.state, SAM), Homestead.where_of(kim.state, JO)], [Town.IN_TOWN, Town.IN_TOWN], "and knows who's in town")
	# Kim's screen, as it opens.
	var view := BUILD_MAIN.new()
	await view.open_main()
	Session.state = kim.state
	Session.me = KIM
	view.main.around.news.clear()
	view.main._on_joined(at, 0.0)
	t.eq(view.main.around.news.showing(), ["Sam and Jo are in town. Wal's cab is waiting by the road."], "with the cab waiting, nobody can ring")
	# Once it's gone, ringing's how to join them.
	Session.state = kim.state.duplicate(true)
	Session.state.taxi.out = {}
	view.main.around.news.clear()
	view.main.around.arrive()
	t.eq(view.main.around.news.showing(), ["Sam and Jo are in town. Ring Wal's Cabs on your phone to join them."], "")
	# From four, they'll be back by five.
	Session.state = kim.state.duplicate(true)
	Session.state.hour = 16.5
	view.main.around.news.clear()
	view.main.around.arrive()
	t.eq(view.main.around.news.showing(), ["Sam and Jo are in town, back by five."], "")
	view.close_main()


# Nobody in town, nothing's said.
func test_join_with_nobody_in_town_says_nothing_of_it(t):
	var sam := hosting()
	var jo := joining(JO)
	run(0.3)
	var view := BUILD_MAIN.new()
	await view.open_main()
	Session.state = jo.state
	Session.me = JO
	view.main.around.news.clear()
	view.main._on_joined(sam._places[JO].position, 0.0)
	t.eq(view.main.around.news.showing(), [], "")
	view.close_main()


# A counter selling wood from a crate in its zone, with a road sign out the front, on the host's land. Gives the counter.
func counter_stall(host: Node) -> int:
	var world: Homestead = host.world
	for x in range(16, 32):
		for y in range(0, 14):
			if world.state.wild.has(Vector2i(x, y)):
				set_up(host, Vector2i(x, y), "")
	put(world, "sign", Vector2i(20, 1))
	var counter := put(world, "counter", Vector2i(23, 8), {"till": Tills.only(["wood"])})
	var crate := put(world, "crate", Vector2i(26, 10))
	world.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	world.traffic.else_roll = 0.9
	return counter


func put(world: Homestead, what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = world.state.next_id
	world.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(extra)})
	return id


func test_host_in_town_runs_the_stop(t):
	var sam := hosting()
	var jo := joining(JO)
	var counter := counter_stall(sam)
	sam.state.hour = 12.0
	sam.world.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	var behind := Dishes.behind(sam.state, sam.state.builds[counter])
	jo.move(behind, 0.0, "", "", jo.state.people[JO].get("moves", 0))
	run_until(func(): return sam.world.spot_of(JO) == behind)
	t.eq(sam.world.people_here(), [JO], "only Jo's at the stop")
	t.ok(sam.world.traffic.could_serve(counter), "Jo could serve")
	_seen[jo].traffic = 0
	var hour: float = sam.state.hour
	var money: int = sam.state.money
	var car: Dictionary = sam.world.traffic.add(true, "car", ["wood"])
	car.many = 4
	t.ok(pass_until(func(): return sam.state.builds[counter].get("ticket") != null, 180.0), "a driver queues at Jo's counter")
	t.ok(_seen[jo].traffic > 3, "Jo hears the road")
	jo.ask("serve", {"id": counter})
	t.ok(pass_until(func(): return sam.state.money > money, 5.0), "Jo serves, and it's paid for")
	t.eq(_seen[jo].answers.filter(func(why): return why != ""), [], "")
	t.ok(sam.world.today.sold.get("wood", {}).get("many", 0) > 0, "wood sold")
	t.ok(sam.state.hour > hour, "the clock runs with the host in town")
	t.eq(Homestead.where_of(sam.state, SAM), Town.IN_TOWN, "")


# Both in town: each PC draws the other where the other's PC has them, in the town's own cells.
func test_two_pcs_see_the_same_town(t):
	var sam := hosting()
	var jo := joining(JO)
	open_at(sam)
	cab_waiting(sam)
	hop_in(sam)
	hop_in(jo)
	sam.ask("taxi_go", {})
	t.ok(pass_until(func(): return [sam, jo].all(func(session): return Homestead.where_of(session.state, session.me) == Town.IN_TOWN), 15.0), "")
	walk_in_town(sam, Vector2(24.5, 20.5))
	walk_in_town(jo, Vector2(20.5, 20.5))
	var heard := func(session: Node, other: String, local: Vector2) -> bool:
		return _seen[session].places.get(other, {}).get("position") == Town.to_sim(local)
	run_until(func(): return heard.call(sam, JO, Vector2(20.5, 20.5)) and heard.call(jo, SAM, Vector2(24.5, 20.5)))
	var was := [Session.state, Session.me]
	var tree: SceneTree = Engine.get_main_loop()
	for pair in [[sam, JO, Vector2(20.5, 20.5)], [jo, SAM, Vector2(24.5, 20.5)]]:
		var session: Node = pair[0]
		var other: String = pair[1]
		Session.state = session.state
		Session.me = session.me
		TOWN_VIEW.dressed(session.state)
		var folks := Folks.new()
		tree.root.add_child(folks)
		folks.enter(Plot.START, 0.0)
		var mine: Dictionary = session.state.people[session.me]
		folks.go_to_place(Town.IN_TOWN, mine.landed, mine.moves)
		folks.hear(other, _seen[session].places[other])
		folks.change(other)
		t.ok(folks.person_of(other) != null, "%s's PC draws %s" % [session.me, other])
		t.eq(folks._walks[other].latest(), pair[2], "heard in the town's own cells")
		# Drawn a moment behind what's heard, so it settles there within a fraction of a second.
		for i in 50:
			folks.step(0.02)
			OS.delay_msec(20)
		var drawn: Variant = folks.spot_of(other)
		t.ok(drawn is Vector2 and drawn.distance_to(pair[2]) < 0.05, "%s's PC has %s at %s: %s" % [session.me, other, pair[2], drawn])
		folks.free()
	Session.state = was[0]
	Session.me = was[1]


# The most there can be, on ten PCs, in one cab.
func test_ten_in_town(t):
	var sam := hosting()
	var names := [SAM, JO, KIM, ALI, "Bo", "Cy", "Di", "Ed", "Fi", "Gus"]
	for name in names.slice(1):
		joining(name)
	t.eq(sam.world.connected().size(), Session.MOST_PLAYERS, "")
	open_at(sam)
	cab_waiting(sam)
	for session in _sessions:
		hop_in(session)
	t.eq(sam.state.taxi.out.riders, names, "everyone's in")
	var money: int = sam.state.money
	sam.ask("taxi_go", {})
	t.ok(pass_until(func(): return names.all(func(name): return Homestead.where_of(sam.state, name) == Town.IN_TOWN), 15.0), "all ten get to town")
	t.eq(sam.state.money, money - Taxi.FARE, "one fare")
	var spots := {}
	for i in names.size():
		t.eq(Town.to_local(sam.world.spot_of(names[i])), Town.ARRIVES[i], names[i])
		spots[sam.world.spot_of(names[i])] = true
	t.eq(spots.size(), 10, "each on their own spot")
	run_until(func(): return _sessions.all(func(session): return Homestead.where_of(session.state, session.me) == Town.IN_TOWN))
	t.ok(_sessions.all(func(session): return names.all(func(name): return Homestead.where_of(session.state, name) == Town.IN_TOWN)), "every PC has all ten in town")
	t.eq(sam.state.town.trips.keys(), names, "")


func test_rejoining_mid_ride(t):
	var sam := hosting()
	var jo := joining(JO)
	open_at(sam)
	cab_waiting(jo)
	hop_in(jo)
	jo.ask("taxi_go", {})
	t.ok(pass_until(func(): return sam.state.taxi.out.get("doing", "") == "going", 15.0), "off to town without Sam")
	var money: int = sam.state.money
	jo.leave()
	run(1.0)
	t.eq([sam.state.people[JO].here, Homestead.where_of(sam.state, JO)], [false, Town.STOP], "")
	var again := joining(JO)
	t.eq(again.me, JO, "")
	run(Taxi.RIDE * Day.SECONDS_AN_HOUR + 2.0)
	t.eq(sam.state.taxi.out, {}, "the cab's got there")
	t.eq(Homestead.where_of(sam.state, JO), Town.STOP, "Jo's at the stop, not pulled into town")
	t.ok(is_on_the_land(sam, JO), "on the land: %s" % sam.world.spot_of(JO))
	t.eq(Homestead.where_of(again.state, JO), Town.STOP, "Jo's own PC agrees")
	t.eq(sam.state.town.trips, {}, "nobody's been to town")
	t.eq(sam.state.money, money, "and nobody's paid again")


# A save from before the town: no town, nobody's where, and no cabs.
func test_old_save_plays_the_same(t):
	var sam := hosting()
	var jo := joining(JO)
	run(0.3)
	sam.save()
	var save: Dictionary = sam.saves()[0]
	jo.leave()
	sam.leave()
	save.state.erase("town")
	save.state.erase("taxi")
	for person in save.state.people.values():
		for field in ["where", "landed", "moves"]:
			person.erase(field)
	t.eq(sam.host({"name": SAM}, save, _port), OK, "")
	begin(sam)
	var again := joining(JO)
	t.eq(sam.state.town.shown.size(), TownStock.SHOWS, "Bert's shelves are filled")
	t.eq([sam.state.town.found, sam.state.town.trips], [{}, {}], "")
	t.eq(sam.state.taxi, Taxi.none(), "no cabs")
	for name in [SAM, JO]:
		t.eq(Homestead.where_of(sam.state, name), Town.STOP, name)
		t.ok(is_on_the_land(sam, name), "%s on the land" % name)
	t.eq(Taxi.who_is_in_town(sam.world.state), [], "")
	run_until(func(): return again.state.town == sam.state.town)
	t.eq(again.state.town, sam.state.town, "Jo has the same town")
	sam.world.change({"do": "money", "money": 1000})
	var order := {"from": "seeds", "goods": {"radish_seeds": 1}, "way": "standard"}
	for i in Pages.MOST_ORDERS:
		t.eq(sam.world.request(SAM if i % 2 == 0 else JO, "order", order), "", "order %d" % (i + 1))
	t.eq(sam.world.request(JO, "order", order), Orders.TOO_MANY % Pages.MOST_ORDERS, "the seventh waits, as always")


# Someone still in the cab at the stand is at the stop, as the joiner can see, and someone in a cab home is nearly back.
func test_the_note_names_only_those_away(t):
	var state: Dictionary = Homestead.start(7).state
	for name in [SAM, JO, KIM, ALI, "Bo"]:
		state.people[name] = {"here": true, "where": Town.STOP}
	state.people[SAM].where = Town.RIDING
	state.people[JO].where = Town.IN_TOWN
	state.people[ALI].where = Town.RIDING
	state.people["Bo"].where = Town.RIDING
	state.taxi = Taxi.none()
	state.taxi.out = {"by": SAM, "doing": "waiting", "riders": [SAM], "holds": {}}
	state.taxi.home = {"by": ALI, "doing": "going", "riders": [ALI], "holds": {}}
	state.taxi.last = {"by": "Bo", "doing": "waiting", "riders": ["Bo"], "holds": {}}
	t.eq(Around.in_town_for(state, KIM), [JO, "Bo"], "Jo in town, and Bo in the cab at the rank")
	state.taxi.out.doing = "going"
	t.eq(Around.in_town_for(state, KIM), [SAM, JO, "Bo"], "Sam on the way")
	t.eq(Around.in_town_for(state, JO), [SAM, "Bo"], "never me")
