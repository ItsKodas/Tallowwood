extends "res://tests/playing_together.gd"

# The town with friends, each on a PC of their own: joining while friends are in town, the stop running with the host away,
# two PCs in town together, ten in one cab, dropping out mid-ride and coming back, a save from before the town and one from
# step 1, the keepers' memory for a joiner, and ten buying in Dot's at once.

const BUILD_MAIN := preload("res://tests/build_main.gd")
const TOWN_VIEW := preload("res://tests/test_town_view.gd")
const SAM := "Sam"
const JO := "Jo"
const KIM := "Kim"
const ALI := "Ali"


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


# Over to where the cab waits, by whoever rang, from wherever they are, and in.
func hop_in(session: Node) -> void:
	var by_the_cab := Vector2(Taxi.stand_of(host_of().state).x, -0.45)
	session.move(by_the_cab, PI, "", "", session.state.people[session.me].get("moves", 0))
	run_until(func(): return host_of().world.has_spot(session.me) and host_of().world.spot_of(session.me) == by_the_cab)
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
	t.eq(view.main.around.news.showing(), ["Sam and Jo are in town. Wal's cab is waiting by the highway."], "with the cab waiting, nobody can ring")
	# Once it's gone, ringing's how to join them.
	Session.state = kim.state.duplicate(true)
	Session.state.taxi.out = {}
	view.main.around.news.clear()
	view.main.around.arrive()
	t.eq(view.main.around.news.showing(), ["Sam and Jo are in town. Ring Wal's Cabs on your phone to join them."], "")
	# From four, nobody can ring for a cab to town.
	Session.state = kim.state.duplicate(true)
	Session.state.hour = 16.5
	Session.state.taxi.out = {}
	view.main.around.news.clear()
	view.main.around.arrive()
	t.eq(view.main.around.news.showing(), ["Sam and Jo are in town. It's too late to ring for a cab there today."], "")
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
	t.eq(Taxi.who_is_at(sam.world.state, Town.IN_TOWN), [], "")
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
	t.eq(Around.away_for(state, KIM, Town.IN_TOWN), [JO, "Bo"], "Jo in town, and Bo in the cab at the rank")
	state.taxi.out.doing = "going"
	t.eq(Around.away_for(state, KIM, Town.IN_TOWN), [SAM, JO, "Bo"], "Sam on the way")
	t.eq(Around.away_for(state, JO, Town.IN_TOWN), [SAM, "Bo"], "never me")


# A save from town step 1: a big find on one of Bert's shelves, trips as lists, and no memories.
func test_step_one_save_loads(t):  # Review Focus 5
	var sam := hosting()
	run(0.3)
	sam.save()
	var save: Dictionary = sam.saves()[0]
	sam.leave()
	var shown := ["find_bowser", "find_kero_lamp", "find_cream_can", "find_road_map", "old_milk_crate", "old_enamel_jug"]
	var found := {"find_mile_post": {"by": SAM, "day": 1}}
	save.state.day = 3
	save.state.town = {"shown": shown.duplicate(), "since": [1, 1, 1, 1, 1, 1], "found": found.duplicate(true), "changes_on": 4,
		"trips": {SAM: {"carried": ["neon_star"], "coming": []}}, "told": true}
	t.eq(sam.host({"name": SAM}, save, _port), OK, "")
	begin(sam)
	var town: Dictionary = sam.state.town
	t.eq(town.remembers, {}, "nobody's remembered")
	t.eq(town.trips[SAM], {"carried": {"neon_star": 1}, "coming": {}}, "the trip in counts")
	t.eq([town.shown, town.found, town.changes_on, town.told], [shown, found, 4, true], "the rest as it was")
	t.ok(not TownTrade.fits_slot("find_bowser", 0), "slot 0 is a shelf")
	# Tomorrow's the change day: big finds go up only on the floor, and the bowser keeps its shelf.
	var put_up: Array = sam.world.town_trade.morning()
	var big_on := []
	for slot in TownStock.SHOWS:
		var now: String = sam.state.town.shown[slot]
		if now != shown[slot] and TownStock.is_big(now):
			big_on.append(slot)
	t.eq(put_up.size(), TownStock.CHANGES, "%s" % [put_up])
	t.ok(not big_on.is_empty(), "a big find went up: %s" % [sam.state.town.shown])
	t.ok(big_on.all(func(slot): return slot in [3, 4, 5]), "only on floor spots: %s" % [big_on])
	t.eq(sam.state.town.shown[0], "find_bowser", "still on its shelf")
	# Sent to town, anyone can get to every display in Ray's, Col's and Dot's.
	sam.world.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	var from := Town.to_local(sam.world.spot_of(SAM))
	for shop in ["rays", "cols", "dots"]:
		for id in Town.displays(shop):
			var goals := {}
			for cell in Town.front_cells(Town.layout().builds[id]):
				goals[cell] = true
			t.ok(Route.find(from, goals, Town.blocked()) != null, "%s's display %d" % [shop, id])


# Someone joining gets what the keepers remember with the rest of the town.
func test_joiner_gets_the_shops_memory(t):
	var sam := hosting()
	var jo := joining(JO)
	sam.state.hour = 10.0
	sam.world.change({"do": "money", "money": 500})
	jo.ask("order", {"from": "radio", "goods": {"wireless": 1}, "way": Pages.EXPRESS})
	var radio := func() -> Array: return sam.state.orders.keys().filter(func(id): return sam.state.orders[id].from == "radio")
	run_until(func(): return not radio.call().is_empty())
	t.eq(_seen[jo].answers, [""], "Jo's order goes in")
	sam.world.orders.unload(radio.call()[0], 24.0)
	t.eq(sam.state.town.remembers.get("rays", {}).get("by", ""), JO, "Ray remembers Jo")
	var kim := joining(KIM)
	t.eq(kim.state.town.remembers, sam.state.town.remembers, "Kim's PC has it")
	t.eq(TownWords.remembers(kim.state, "rays", KIM), "Your mate Jo got the radio off me.")


# Up to MOST_PLAYERS spots in Dot's, half a tile apart, each within reach of the display, nearest first.
func spots_by(display: int) -> Array:
	var area := Town.area_of(Town.layout().builds[display])
	var blocked := Town.blocked()
	var out := []
	for cell in Plot.cells(Town.SHOPS.dots.rect):
		for corner in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
			var spot: Vector2 = Vector2(cell) + corner
			if Town.shop_at(spot) == "dots" and Town.can_walk(spot) and not blocked.cells.has(cell) \
					and Plot.far_from(spot, area) <= Homestead.REACH:
				out.append(spot)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return Plot.far_from(a, area) < Plot.far_from(b, area))
	return out.slice(0, Session.MOST_PLAYERS)


# Ten on ten PCs, each buying five radish seeds in Dot's in the same frame.
func test_ten_in_dots(t):  # Review Focus 3, across PCs
	var sam := hosting()
	var names := [SAM, JO, KIM, ALI, "Bo", "Cy", "Di", "Ed", "Fi", "Gus"]
	for name in names.slice(1):
		joining(name)
	open_at(sam)
	cab_waiting(sam)
	for session in _sessions:
		hop_in(session)
	sam.ask("taxi_go", {})
	t.ok(pass_until(func(): return _sessions.all(func(session): return names.all(func(name): return Homestead.where_of(session.state, name) == Town.IN_TOWN)), 20.0), "all ten in town")
	sam.state.hour = 10.0
	sam.world.change({"do": "money", "money": 500})
	var radish := -1
	for id in Town.displays("dots"):
		if Town.layout().builds[id].get("shows", "") == "radish_seeds":
			radish = id
	var spots := spots_by(radish)
	t.eq(spots.size(), names.size(), "ten half-tile spots in reach of the radishes")
	for i in names.size():
		walk_in_town(_sessions[i], spots[i])
	run_until(func(): return range(names.size()).all(func(i): return sam.world.spot_of(names[i]) == Town.to_sim(spots[i])))
	var before := {}
	for name in names:
		before[name] = Carry.count(sam.state.people[name], "radish_seeds")
		_seen[_sessions[names.find(name)]].answers.clear()
	for i in names.size():
		_sessions[i].ask("buy", {"display": radish, "deliver": false, "many": 5, "ask": 1})
	run_until(func(): return _sessions.all(func(session): return _seen[session].answers.size() == 1), 10.0)
	t.eq(_sessions.map(func(session): return _seen[session].answers), names.map(func(_name): return [""]), "every buy goes through")
	t.eq(sam.state.money, 450, "paid once each")
	for name in names:
		t.eq(Carry.count(sam.state.people[name], "radish_seeds") - before[name], 5, name)
		t.eq(sam.state.town.trips[name].carried, {"radish_seeds": 5}, name)
	var agrees := func(session: Node) -> bool:
		return session.state.money == 450 and session.state.town == sam.state.town \
				and names.all(func(name): return Carry.count(session.state.people[name], "radish_seeds") == Carry.count(sam.state.people[name], "radish_seeds"))
	run_until(func(): return _sessions.all(agrees), 10.0)
	for session in _sessions:
		t.ok(agrees.call(session), "%s's PC agrees" % session.me)


# A client's Buy whose answer is lost: the card wakes after ANSWER_WAIT, Buy is pressed again with the same ask, and the host has
# charged once. The answer isn't dropped on the wire, only never given to the card, which is all the card could tell.
func test_a_buy_asked_again_is_charged_once(t):
	var sam := hosting()
	var jo := joining(JO)
	open_at(sam)
	cab_waiting(sam)
	hop_in(sam)
	hop_in(jo)
	sam.ask("taxi_go", {})
	t.ok(pass_until(func(): return [sam, jo].all(func(session): return Homestead.where_of(session.state, session.me) == Town.IN_TOWN), 15.0), "")
	sam.state.hour = 10.0
	sam.world.change({"do": "money", "money": 500})
	var radish := -1
	for id in Town.displays("dots"):
		if Town.layout().builds[id].get("shows", "") == "radish_seeds":
			radish = id
	var spot: Vector2 = spots_by(radish)[0]
	walk_in_town(jo, spot)
	run_until(func(): return sam.world.spot_of(JO) == Town.to_sim(spot))
	var before := Carry.count(sam.state.people[JO], "radish_seeds")
	var was := [Session.state, Session.me]
	Session.state = jo.state
	Session.me = JO
	var card := BuyCard.new(radish)
	card.wants.connect(func(which: int, deliver: bool):
		jo.ask("buy", {"display": which, "deliver": deliver, "many": card.many, "ask": card.ask}, Main.buy_tag(which, card.ask)))
	var ask := card.ask
	_seen[jo].answers.clear()
	card.buy_button.pressed.emit()
	run_until(func(): return _seen[jo].answers.size() == 1)
	t.eq(_seen[jo].answers, [""], "the host answered, and the card never heard it")
	t.eq(sam.state.money, 500 - TownStock.price("radish_seeds"), "charged once")
	card._process(BuyCard.ANSWER_WAIT)
	t.ok(not card.is_asking and card.waiting and card.ask == ask, "awake, still the same ask")
	card.buy_button.pressed.emit()
	run_until(func(): return _seen[jo].answers.size() == 2)
	t.eq(_seen[jo].answers, ["", ""], "the same answer again")
	t.eq(Main.buy_tag(radish, ask), jo.answer_tag, "for that ask")
	t.eq(sam.state.money, 500 - TownStock.price("radish_seeds"), "still charged once")
	t.eq(Carry.count(sam.state.people[JO], "radish_seeds") - before, 1, "one lot in the bag")
	card.free()
	Session.state = was[0]
	Session.me = was[1]
