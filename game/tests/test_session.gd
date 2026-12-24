extends "res://tests/playing_together.gd"

# Several PCs playing together, each a Session of its own, over a real connection on this one.

const CAR_PARK_CARS := preload("res://tests/test_car_park_cars.gd")


func test_someone_joins_midway_and_sees_the_same(t):
	var sam := hosting()
	var cell := Vector2i(Plot.START.floor()) + Vector2i(2, -1)
	set_up(sam, cell, "")
	sam.world.set_person("Sam", {"bar": [{"item": "wood", "count": 20}, null, null, null, null, null, null, null, null]})
	sam.move(Plot.START, 0.0, "", "")
	sam.ask("place", {"what": "crate", "cell": cell, "turn": 1})
	run(2.0)
	var jo := joining("Jo")
	t.eq([jo.me, jo.is_host()], ["Jo", false], "in")
	run(1.5)
	for session in [sam, jo]:
		t.ok(absf(session.state.cook_clock - sam.state.cook_clock) <= Homestead.CLOCK_SECONDS + 0.01, "the cook clock is within a change of the host's")
	for session in [sam, jo]:
		session.state.hour = 0.0
		session.state.cook_clock = 0.0
	t.ok(jo.state == sam.state, "the same land, the same crate and the same people")
	t.eq(jo.people_here(), ["Sam", "Jo"], "")
	run_until(func(): return _seen[jo].traffic > 3)
	t.ok(_seen[jo].traffic > 3, "and the same traffic")


# A car parked in a car space before someone joins is in the land they're sent, and they draw it there, parked, even after
# their screen's emptied for them and the road's news, which never has parked cars, comes in.
func test_a_joiner_sees_the_parked_car(t):
	var sam := hosting()
	var space: int = sam.state.next_id
	sam.world.change({"do": "build", "id": space, "build": {"what": Parking.SPACE, "cell": Vector2i(30, 16), "turn": 0, "left": 0}})
	var car: Dictionary = sam.world.traffic.add(true, "car", ["wood"])
	car.merge({"wants": [], "doing": Traffic.IN_SPACE, "lot": space, "bay": space, "x": 31.0, "y": 18.0, "speed": 0.0, "facing": PI / 2.0, "passes": true}, true)
	sam.world.change({"do": "in_space", "space": space, "car": {"id": car.id, "kind": car.kind}})
	run(0.5)
	var jo := pc("Jo")
	var heard := []
	jo.traffic_moved.connect(func(traffic): heard.append(traffic))
	let_in(jo, "Jo")
	run(0.5)
	t.eq(jo.state.get("in_spaces", {}).get(space), {"id": car.id, "kind": car.kind}, "in the land Jo was sent")
	t.ok(not heard.is_empty(), "and Jo hears the road")
	var highway := Highway.new()
	# As Main does on joining: emptied, then the parked cars drawn, then the road's news.
	highway.clear()
	highway.show_parked(jo.state.in_spaces, jo.state.builds)
	highway.hear(heard.back())
	highway.step(0.05, 0.0)
	t.ok(highway._vehicles.has(car.id), "Jo draws it")
	if highway._vehicles.has(car.id):
		var one: Dictionary = highway._vehicles[car.id]
		t.eq([one.doing, one.bay], [Traffic.IN_SPACE, space], "parked in its space")
		t.ok(Vector2(one.look.position.x, one.look.position.z).distance_to(Plot.middle_of(jo.state.builds[space])) < 0.01, "in the middle of it")
	highway.free()


# Three cars moving in the car park and two parked when someone joins: they draw all five, the moving ones where the host
# has them a moment before.
func test_a_joiner_sees_every_moving_car(t):
	var sam := hosting()
	var layout := CAR_PARK_CARS.new()
	layout.busy_car_park()
	for id: int in layout.land.state.builds:
		sam.world.change({"do": "build", "id": id, "build": layout.land.state.builds[id].duplicate(true)})
	sam.state.next_id = layout.land.state.next_id
	sam.world.change({"do": "no_parking", "from": 0, "to": Plot.SIZE.x - 1, "is_on": true, "by": "Sam"})
	sam.world.traffic._until_next = [1e9, 1e9]
	for i in 6:
		sam.world.traffic.add(true, "car", ["wood"])
		run(1.0)
	var moving := func() -> Array: return sam.world.traffic.vehicles.filter(func(one: Dictionary) -> bool: return one.doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT])
	# Until three are moving and two are parked.
	for i in 600:
		if moving.call().size() >= 3 and sam.state.in_spaces.size() >= 2:
			break
		run(STEP)
	var jo := pc("Jo")
	var highway := Highway.new()
	jo.traffic_moved.connect(func(traffic): highway.hear(traffic))
	var past := {}
	var time := 0.0
	var moving_at_join: Array = moving.call().map(func(one: Dictionary) -> int: return one.id)
	var parked_at_join: Array = sam.state.in_spaces.values().map(func(one: Dictionary) -> int: return one.id)
	let_in(jo, "Jo")
	highway.clear()
	highway.show_parked(jo.state.in_spaces, jo.state.builds)
	var worst := 0.0
	for i in 12:
		run(STEP)
		time += STEP
		highway.step(STEP, 0.0)
		for car: Dictionary in sam.world.traffic.vehicles:
			past.get_or_add(car.id, []).append({"time": time, "at": Vector2(car.x, car.y)})
	for id: int in moving_at_join:
		var then: Array = past.get(id, [])
		if then.is_empty() or not highway._vehicles.has(id):
			continue
		var back: Dictionary = then[maxi(0, then.size() - 1 - roundi(SmoothWalk.BEHIND_SECONDS / STEP))]
		var look: Node3D = highway._vehicles[id].look
		worst = maxf(worst, Vector2(look.position.x, look.position.z).distance_to(back.at))
	print("  %d moving and %d parked with Jo in: moving ones drawn at most %.2f tiles from the host's" % [moving_at_join.size(), parked_at_join.size(), worst])
	t.ok(moving_at_join.size() >= 3 and parked_at_join.size() >= 2, "three moving and two parked: %d, %d" % [moving_at_join.size(), parked_at_join.size()])
	var everyone := moving_at_join + parked_at_join
	t.ok(everyone.all(func(id: int) -> bool: return highway._vehicles.has(id)), "Jo draws them all: %d of %d" % [everyone.filter(func(id: int) -> bool: return highway._vehicles.has(id)).size(), everyone.size()])
	t.ok(worst <= 0.6, "the moving ones within %.2f tiles of the host's" % worst)
	highway.free()


func test_a_friend_can_do_everything_the_host_can(t):
	var sam := hosting()
	var jo := joining("Jo")
	var spot: Vector2 = jo._places["Jo"].position
	var cell := Vector2i(spot.floor()) + Vector2i(0, 2)
	set_up(sam, cell, "wattle")
	jo.move(spot, 0.0, "axe", "axe")
	for i in Things.WILD.wattle.hits + Things.WILD.wattle_stump.hits:
		run(0.5)
		jo.ask("swing", {"slot": 0, "cells": [cell]})
	run(0.6)
	t.ok(not sam.state.wild.has(cell) and not jo.state.wild.has(cell), "gone for both")
	t.eq([Bag.count(jo.my_bar(), "wood"), Bag.count(sam.state.people.Jo.bar, "wood")], [2, 2], "Jo has the wood")
	jo.ask("swing", {"slot": 0, "cells": [Vector2i(0, 33)]})
	jo.ask("place", {"what": "shelves", "cell": cell, "turn": 0})
	run(0.5)
	t.eq(_seen[jo].answers.back(), Homestead.NOT_ENOUGH, "and is told why not")


func test_leaving_and_coming_back(t):
	var sam := hosting()
	var jo := joining("Jo")
	sam.world.set_person("Jo", {"bar": [{"item": "stone", "count": 7}, null, null, null, null, null, null, null, null]})
	sam.state.hour = 21.0
	sam.ask("lie_down", {"bed": 0})
	run(0.3)
	t.eq(sam.state.day, 1, "Jo's still up")
	jo.leave()
	run(6.0)
	t.eq(sam.people_here(), ["Sam"], "Jo's gone")
	t.ok(sam.state.day >= 2, "so Sam's night goes by")
	var again := joining("Jo")
	t.eq([again.me, Bag.count(again.my_bar(), "stone")], ["Jo", 7], "with what Jo had")
	var other := joining("Another", "Jo")
	t.ok(other.me != "Jo" and other.me != "", "someone else called Jo is %s" % other.me)


func test_a_friend_keeps_some_back_and_it_is_saved(t):
	var sam := hosting()
	var jo := joining("Jo")
	var spot: Vector2 = jo._places["Jo"].position
	jo.move(spot, 0.0, "", "")
	sam.world.change({"do": "build", "id": 50, "build": {"what": "sign", "cell": Vector2i(spot.floor()) + Vector2i(0, -2), "turn": 0, "left": 0}})
	run(0.5)
	jo.ask("keep", {"item": "wood", "many": 12})
	run(0.5)
	t.eq([sam.state.keeps, jo.state.keeps], [{"wood": 12}, {"wood": 12}], "the same for both")
	sam.leave()
	var save: Dictionary = sam.saves()[0]
	t.eq(sam.host({"name": "Sam"}, save, _port), OK, "")
	t.eq(sam.state.keeps, {"wood": 12}, "and still there next time")
	sam.leave()
	save.state.erase("keeps")
	t.eq(sam.host({"name": "Sam"}, save, _port), OK, "an older save opens")
	t.eq(sam.state.keeps, {}, "with nothing kept")


# Food ages by the day of the land that's opened, from the start.
func test_an_opened_save_sets_the_food_clock(t):
	var sam := hosting()
	sam.state.day = 6
	sam.leave()
	var save: Dictionary = sam.saves()[0]
	Ages.today = 0
	t.eq(sam.host({"name": "Sam"}, save, _port), OK, "")
	t.eq(Ages.today, 6, "")
	Ages.today = 0
	Ages.now = 0.0


func test_the_menu_only_stops_time_when_alone(t):
	var sam := hosting()
	begin(sam)
	sam.wants_pause = true
	var hour: float = sam.state.hour
	run(2.0)
	t.eq([sam.is_paused(), sam.state.hour], [true, hour], "nobody's joined, so it stops")
	joining("Jo")
	hour = sam.state.hour
	run(2.0)
	t.ok(not sam.is_paused() and sam.state.hour > hour, "Jo's here, so the day goes on")
	sam.leave()
	t.eq(sam.host({"name": "Sam"}, {}, _port, false), OK, "")
	begin(sam)
	sam.wants_pause = true
	hour = sam.state.hour
	run(2.0)
	t.eq([sam.is_paused(), sam.state.hour], [true, hour], "alone, it stops")
	sam.wants_pause = false
	run(2.0)
	t.ok(sam.state.hour > hour, "and goes on again")


func test_a_save_is_everyones(t):
	var sam := hosting()
	var jo := joining("Jo")
	sam.world.set_person("Jo", {"bar": [{"item": "wood", "count": 9}, null, null, null, null, null, null, null, null]})
	sam.world.change({"do": "money", "money": 123})
	sam.leave()
	run(1.0)
	t.eq([_seen[jo].lost, _seen[jo].was_on_purpose, jo.is_in()], [1, true, false], "Jo hears that Sam's gone")
	var saves: Array = sam.saves()
	t.eq([saves.size(), saves[0].state.money], [1, 123], "")
	t.eq(sam.host({"name": "Sam"}, saves[0], _port), OK, "")
	t.eq(sam.people_here(), ["Sam"], "Jo isn't here until Jo joins")
	let_in(jo, "Jo")
	t.eq([jo.me, Bag.count(jo.my_bar(), "wood"), jo.state.money], ["Jo", 9, 123], "and has it all back")


func test_ten_is_the_most(t):
	hosting()
	for i in 9:
		joining("P%d" % i)
	t.eq(_sessions[0].people_here().size(), 10, "")
	t.eq(_sessions[0].people_here().map(func(name): return _sessions[0].state.people[name].look.color).size(), 10, "")
	var late := joining("Late")
	t.eq(_seen[late].why, [SESSION.FULL], "")


# A land that won't squeeze small enough to send is said to be too big, not left to look like nobody's there.
func test_a_land_too_big_to_send_is_told_so(t):
	var sam := hosting()
	var luck := RandomNumberGenerator.new()
	var noise := PackedByteArray()
	noise.resize(1100000)
	for i in noise.size():
		noise[i] = luck.randi() % 256
	sam.state.noise = noise
	var jo := joining("Jo")
	t.eq(_seen[jo].why, [SESSION.TOO_BIG], "")
	t.eq(sam.people_here().size(), 1, "and they're not let in")


func test_an_older_version_is_told_so(t):
	hosting()
	var jo := pc("Jo")
	jo.version = "0"
	let_in(jo, "Jo")
	t.eq(_seen[jo].why, [SESSION.OLD_VERSION], "")


func test_broken_saves_are_never_offered(t):
	var sam := hosting()
	sam.leave()
	var file := FileAccess.open(sam.folder + "land_5.save", FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	t.eq([sam.saves().size(), sam.skipped], [1, 1], "")


func test_everyone_sees_where_the_others_are(t):
	var sam := hosting()
	var jo := joining("Jo")
	var al := joining("Al")
	al.move(Vector2(12.5, 7.25), 1.5, "stone", "pickaxe")
	jo.move(Vector2(30.0, 3.0), -1.0, "", "")
	var al_at := func(session): return _seen[session].places.get("Al", {}).get("position") == Vector2(12.5, 7.25)
	var jo_at := func(): return _seen[al].places.get("Jo", {}).get("position") == Vector2(30.0, 3.0)
	run_until(func(): return al_at.call(sam) and al_at.call(jo) and jo_at.call())
	for session in [sam, jo]:
		t.eq(_seen[session].places["Al"], {"position": Vector2(12.5, 7.25), "facing": 1.5, "held": "stone", "work": "pickaxe"}, "")
	t.eq(_seen[al].places["Jo"], {"position": Vector2(30.0, 3.0), "facing": -1.0, "held": "", "work": ""}, "")
	t.eq(SESSION.places_from(PackedFloat32Array([7, 1, 1, 0, -1, 0]), ["Sam"]), {}, "nobody I haven't heard of")


func test_alone_needs_no_connection(t):
	t.expect_error("Couldn't create an ENet host")
	var other := hosting("Other")
	var sam := pc("Sam")
	t.ok(sam.host({"name": "Sam"}, {}, _port) != OK, "the port's taken")
	t.eq(sam.host({"name": "Sam"}, {}, _port, false), OK, "but that's nothing to someone alone")
	begin(sam)
	sam.state.hour = 10.0
	run(1.0)
	t.ok(sam.state.hour > 10.0 and sam.is_in() and not sam.is_open(), "the day goes on")
	t.ok(sam.open_up() != OK, "")
	other.leave()
	run(0.2)
	t.eq([sam.open_up(), sam.is_open()], [OK, true], "until there's room")
	var jo := joining("Jo")
	t.eq(jo.me, "Jo", "and then friends can join")


func test_a_broken_save_goes_back_to_this_morning(t):
	var sam := hosting()
	for i in 5:
		begin(sam)
		sam.world.change({"do": "money", "money": 100 * (i + 1)})
		sam.state.hour = Day.PASS_OUT
		run(0.1)
	var path: String = sam._save_path
	sam.leave()
	t.eq(DirAccess.get_files_at(sam.folder + SESSION.EARLIER).size(), SESSION.MORNINGS_KEPT, "the last few")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var saves: Array = sam.saves()
	t.eq([saves.size(), sam.skipped, saves[0].state.day, saves[0].state.money, saves[0].path], [1, 0, 6, 500, path], "")


func test_a_save_with_things_from_a_later_version_is_left_alone(t):
	var sam := hosting()
	sam.world.set_person("Sam", {"bar": [{"item": "pie", "count": 1}, null, null, null, null, null, null, null, null]})
	sam.leave()
	t.eq([sam.saves().size(), sam.skipped], [0, 1], "")


# What a game from before buildings would offer to carry on.
func _old_saves(sam: Node, main: String) -> Array:
	var out := []
	for path in [main] + Array(DirAccess.get_files_at(sam.folder + SESSION.EARLIER)).map(func(file): return sam.folder + SESSION.EARLIER + file):
		var found := Saves.read(path)
		if found.get("format", 0) == 1:
			out.append(path)
	return out


func test_saves_from_before_buildings(t):
	var sam := hosting()
	for i in 3:
		begin(sam)
		sam.state.hour = Day.PASS_OUT
		run(0.1)
	var path: String = sam._save_path
	sam.leave()
	# As an older game would have left them.
	for one in [path] + Array(DirAccess.get_files_at(sam.folder + SESSION.EARLIER)).map(func(file): return sam.folder + SESSION.EARLIER + file):
		var old := Saves.read(one)
		old.format = 1
		for field in ["floors", "walls", "plans", "keeps"]:
			old.state.erase(field)
		Saves.write(one, old)
	t.eq(_old_saves(sam, path).size(), 4, "that one could open them all")
	var saves: Array = sam.saves()
	t.eq([saves.size(), saves[0].state.day], [1, 4], "and so can this")
	sam.host({"name": "Sam"}, saves[0], _port)
	t.eq([sam.state.floors, sam.state.plans], [{}, {}], "")
	sam.leave()
	t.eq(_old_saves(sam, path), [], "but not any more")
	t.eq(Saves.read(path).format, SESSION.SAVE_FORMAT, "")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	saves = sam.saves()
	t.eq([saves.size(), saves[0].state.day], [1, 4], "this one still finds the mornings")


# 0.4.1 saved land when it was smaller. It grows, and everything on it moves along with the middle of the road.
func test_saves_from_before_the_land_grew(t):
	var sam := hosting()
	var path: String = sam._save_path
	sam.leave()
	var old := Saves.read(path)
	old.format = 2
	old.state.erase("plot_size")
	var by := Vector2i((Plot.SIZE.x - Plot.FIRST_SIZE.x) / 2, 0)
	var wild := {}
	for cell in old.state.wild:
		if Rect2i(by, Plot.FIRST_SIZE).has_point(cell):
			wild[cell - by] = old.state.wild[cell]
	old.state.wild = wild
	var tank: int = old.state.builds.keys().filter(func(id): return old.state.builds[id].what == "tank" and old.state.builds[id].get("is_gift", false))[0]
	old.state.builds[tank].cell -= by
	old.places.Sam.position -= Vector2(by)
	Saves.write(path, old)
	var was_at: Vector2i = old.state.builds[tank].cell
	var stood: Vector2 = old.places.Sam.position
	sam.host({"name": "Sam"}, sam.saves()[0], _port)
	t.eq([sam.state.builds[tank].cell, sam._places.Sam.position], [was_at + by, stood + Vector2(by)], "moved along the road")
	t.eq([sam.state.plot_size, sam.state.builds[tank].cell], [Plot.SIZE, Water.STARTER_CELL], "where it would be on new land")
	t.ok(sam.state.wild.keys().any(func(cell): return cell.x < by.x) and sam.state.wild.keys().any(func(cell): return cell.y >= Plot.FIRST_SIZE.y), "with new bush round it")
	sam.leave()
	t.eq(Saves.read(path).format, SESSION.SAVE_FORMAT, "")


# A save from before the stick stockpile: its wood rack, mostly wood, becomes a log stockpile keeping the wood, and the sticks go
# on piles beside it. A friend who joins gets the same land.
func test_saves_with_wood_racks(t):
	var sam := hosting()
	var path: String = sam._save_path
	sam.leave()
	var old := Saves.read(path)
	old.state.erase("racks_to_piles")
	var cell := Vector2i(Plot.START.floor()) + Vector2i(4, 3)
	for one in Plot.cells(Rect2i(cell, Vector2i(2, 1)).grow(2)):
		old.state.wild.erase(one)
	var slots := Bag.empty(4)
	Bag.put(slots, "wood", 30)
	Bag.put(slots, "sticks", 12)
	var rack: int = old.state.next_id
	old.state.builds[rack] = {"what": "wood_rack", "cell": cell, "turn": 0, "left": 0, "by": "Sam", "slots": slots}
	old.state.next_id += 1
	Saves.write(path, old)
	sam.host({"name": "Sam"}, sam.saves()[0], _port)
	var pile: Dictionary = sam.state.builds[rack]
	t.eq([pile.what, Bag.count(pile.slots, "wood"), Bag.count(pile.slots, "sticks")], ["wood_stockpile", 30, 0], "")
	var sticks := 0
	for build in sam.state.builds.values():
		if build.what == "pile":
			sticks += Bag.count(build.slots, "sticks")
	t.eq(sticks, 12, "the sticks are on piles")
	var jo := joining("Jo")
	run(1.0)
	t.ok(jo.state.builds == sam.state.builds, "Jo has the same land")
	sam.leave()
	t.eq(Saves.read(path).state.racks_to_piles, true, "saved as done")


func test_broken_buildings_are_never_offered(t):
	var sam := hosting()
	sam.world.change({"do": "piece", "at": Vector2i(41, 11), "piece": {"what": "igloo", "drew": "Sam", "built": "Sam"}})
	sam.leave()
	t.eq([sam.saves().size(), sam.skipped], [0, 1], "")


# Someone draws a lot while a friend is on the way in, and another friend drops out.
func test_joining_while_someone_draws(t):
	var sam := hosting()
	var al := joining("Al")
	sam.world.set_person("Sam", {"bar": [{"item": "planks", "count": 20}, null, null, null, null, null, null, null, null]})
	sam.world.take_changes()
	var jo := pc("Jo")
	jo.join("127.0.0.1", {"name": "Jo"}, _port, Door.CODE, sam._door.key)
	# In half tiles, so Sam's in the middle of it all.
	var along := Vector2i((int(Plot.START.x) - 22) * 2, 0)
	# The old shack that new land starts with has a floor already, in the middle of it all too.
	var laid: int = sam.state.floors.size()
	for i in 30:
		sam.ask("plan", {"what": "timber_floor", "from": Vector2i(1 + i * 2, 1) + along, "to": Vector2i(1 + i * 2, 67) + along, "is_area": true})
		if i == 12:
			al.leave()
		run(0.05)
	var cell := Vector2i(int(Plot.START.x), 5)
	var at := Edges.of_cell(cell)
	sam.world.change({"do": "wild", "cell": cell, "what": ""})
	sam.ask("build_piece", {"at": at})
	sam.ask("unplan", {"from": Vector2i(1, 1) + along, "to": Vector2i(9, 9) + along})
	run(1.0)
	t.ok(jo.is_in(), "Jo got in")
	t.eq([sam.state.floors.size(), sam.state.plans.size()], [laid + 1, 30 * 34 - laid - 1 - 25], "")
	for field in ["floors", "walls", "plans", "wild", "people"]:
		t.ok(jo.state[field] == sam.state[field], "%s is the same" % field)


func _try_password(friend: Node, password: String) -> Array:
	_seen[friend].why.clear()
	friend.join("127.0.0.1", {"name": "Jo"}, _port, Door.PASSWORD, password)
	run(0.6)
	return _seen[friend].why.duplicate()


func test_the_password_is_for_typing_the_address(t):
	var sam := hosting()
	var jo := pc("Jo")
	t.eq(_try_password(jo, "wrong-one"), [SESSION.WRONG], "")
	t.eq(_try_password(jo, ""), [SESSION.WRONG], "")
	t.eq(_try_password(jo, sam._door.key), [SESSION.WRONG], "the key isn't the password")
	t.eq([sam.people_here(), sam.state.people.keys()], [["Sam"], ["Sam"]], "nobody came in")
	t.eq(_try_password(jo, " %s " % sam.password().to_upper().replace("-", " ")), [], "")
	t.eq([jo.me, sam.people_here()], ["Jo", ["Sam", "Jo"]], "")


func test_a_new_password_stops_old_codes(t):
	var sam := hosting()
	var jo := joining("Jo")
	var old: String = sam._door.key
	t.eq([sam.change_password("a-b c"), sam._door.key], [false, old], "too short")
	t.ok(sam.change_password("pies at dusk"), "")
	run(0.3)
	t.eq(sam.people_here(), ["Sam", "Jo"], "whoever's here stays")
	jo.leave()
	run(0.3)
	jo.join("127.0.0.1", {"name": "Jo"}, _port, Door.CODE, old)
	run(0.6)
	t.eq(_seen[jo].why, [SESSION.WRONG], "even for someone who's been before")
	t.eq(_try_password(jo, "Pies at Dusk"), [], "")
	t.eq(jo.me, "Jo", "")
	sam.leave()
	var again := pc("Sam")
	again.host({"name": "Sam"}, {}, _port)
	t.eq(again.password(), "pies at dusk", "it's kept for next time")


func test_guessing_has_to_wait(t):
	var sam := hosting()
	var jo := pc("Jo")
	for i in SESSION.MOST_WRONG:
		t.eq(_try_password(jo, "guess-%d" % i), [SESSION.WRONG], "")
	t.eq(_try_password(jo, sam.password()), [SESSION.TOO_MANY], "even the right one")
	let_in(jo, "Jo")
	t.eq(jo.me, "Jo", "but a code still works")
	jo.leave()
	run(0.3)
	sam.step(SESSION.WRONG_SECONDS)
	t.eq(_try_password(jo, sam.password()), [], "after a minute")
	t.eq(jo.me, "Jo", "")


# Someone with a changed copy of the game.
func test_nobody_gets_past_the_door(t):
	var sam := hosting()
	var link := Link.new()
	var heard := []
	link.arrived.connect(func(_peer, kind, body): heard.append([kind, body]))
	link.join("127.0.0.1", _port)
	var listen := func():
		for i in 12:
			link.step(STEP)
			sam.step(STEP)
			OS.delay_msec(2)
	listen.call()
	link.send([Link.HOST], "knock", {"kind": Door.CODE, "proof": ""})
	link.send([Link.HOST], "request", {"action": "lie_down", "args": {"bed": 0}})
	listen.call()
	link.send([Link.HOST], "hello", {"version": sam.version, "token": "ab".repeat(16)})
	listen.call()
	for i in 2:
		link.send([Link.HOST], "knock", {"kind": "anything", "proof": ""})
	listen.call()
	t.eq(heard.map(func(message): return message[0]).filter(func(kind): return kind != "here"), ["door", "refused"], "")
	t.eq(sam.state.people.keys(), ["Sam"], "")
	link.close()


func test_one_person_cannot_fill_the_door(t):
	hosting()
	var links := []
	for i in 14:
		var link := Link.new()
		link.join("127.0.0.1", _port)
		links.append(link)
	for i in 10:
		for link in links:
			link.step(STEP)
		run(STEP)
	t.eq(_sessions[0]._strangers.size(), SESSION.MOST_AT_DOOR, "the rest were turned away")
	for link in links:
		link.close()
	run(0.3)
	t.eq(joining("Jo").me, "Jo", "")


func test_join_codes(t):
	for address in ["203.0.113.5", "0.0.0.0", "255.255.255.255", "192.168.1.20"]:
		for port in [1, 24680, 65535]:
			for key in ["0000000000", "ffffffffff", "0a1b2c3d4e"]:
				var code := JoinCode.make(address, port, key)
				t.eq(JoinCode.read(code), {"address": address, "port": port, "key": key}, code)
				t.eq(code.length(), 24, "")
	var code := JoinCode.make("203.0.113.5", 24680, "0a1b2c3d4e")
	for typed in [code, code.to_lower(), code.replace("-", ""), code.replace("-", " "), "  %s\n" % code, code.replace("0", "O").replace("1", "l"), "Come and join, it's %s tonight." % code, "Come over here with %s when done" % code.replace("-", " "), "%s or %s" % [code, code.replace("-", "")]]:
		t.eq(JoinCode.tidy(typed), code, typed)
	for typed in ["", "Sam", code.left(-1), code + "0", code + " " + JoinCode.make("203.0.113.6", 24680, "0a1b2c3d4e"), "ZZZZ-ZZZZ-ZZZZ-ZZZZ-ZZZZ", "UUUU-UUUU-UUUU-UUUU-UUUU"]:
		t.eq(JoinCode.tidy(typed), "", typed)
	t.eq(JoinCode.tidy("203.0.113.5"), "203.0.113.5:24680", "an address still works")
	var missed := 0
	for i in code.length():
		for letter in JoinCode.LETTERS:
			if code[i] != "-" and code[i] != letter and JoinCode.read(code.left(i) + letter + code.substr(i + 1)) != {}:
				missed += 1
	t.ok(missed < 10, "%d of 620 slips weren't noticed" % missed)


func test_every_save_keeps_its_own_me(t):
	var sam := hosting()
	sam.leave()
	var sammy := Saves.new_token()
	sam.host({"name": "Sammy", "gender": "female", "hat": "straw"}, {}, _port, true, sammy)
	sam.name_place("  Sammy's\tStop ")
	sam.leave()
	var all: Array = sam.saves()
	var names := func(token): return all.map(func(save): return Opening._name_in(save, token))
	t.eq(names.call(Saves.token(sam.folder)), ["", "Sam"], "this PC's first character")
	t.eq(names.call(sammy), ["Sammy", ""], "the other character")
	t.eq(all[0].state.people.Sammy.look.hat, "straw", "")
	t.eq(all.map(func(save): return sam.name_of(save)), ["Sammy'sStop", ""], "")
	t.eq(names.call(Saves.token(pc("Jo").folder)), ["", ""], "someone else's PC isn't anyone there")


func test_whoever_comes_back_brings_their_body(t):
	var sam := hosting()
	var jo := joining("Jo")
	var before: Dictionary = sam.state.people.Jo.look.duplicate()
	jo.leave()
	run(0.5)
	var other := func(field): return Looks.CHOICES[field].filter(func(choice): return choice != before[field])[0]
	rejoin(jo, {"name": "Jo", "skin": other.call("skin"), "hair": other.call("hair"), "glasses": other.call("glasses"), "hat": other.call("hat"), "top": other.call("top")})
	var look: Dictionary = sam.state.people.Jo.look
	t.eq([look.skin, look.hair, look.glasses], [other.call("skin"), other.call("hair"), other.call("glasses")], "the body they brought")
	t.eq([look.hat, look.top, look.color], [before.hat, before.top, before.color], "the clothes they left in")
	t.eq([sam.state.people.keys(), sam.state.people.Jo.here], [["Sam", "Jo"], true], "")


# As a look was saved before there were the newer choices.
func _from_before(look: Dictionary) -> void:
	for field in ["build", "height", "eyes", "nose", "mouth", "glasses"]:
		look.erase(field)


func test_first_rejoin_takes_new_choices(t):
	var sam := hosting()
	var jo := joining("Jo")
	_from_before(sam.state.people.Jo.look)
	var hat: String = sam.state.people.Jo.look.hat
	jo.leave()
	run(0.5)
	jo.join("127.0.0.1", {"name": "Jo", "glasses": "sunnies", "build": "larger", "hat": "cap" if hat != "cap" else "straw"}, _port, Door.CODE, sam._door.key)
	run(1.0)
	var look: Dictionary = sam.state.people.Jo.look
	t.eq([look.glasses, look.build, look.hat], ["sunnies", "larger", hat], "")


func test_later_rejoins_bring_their_glasses(t):
	var sam := hosting()
	var jo := joining("Jo")
	_from_before(sam.state.people.Jo.look)
	jo.leave()
	run(0.5)
	rejoin(jo, {"name": "Jo", "glasses": "sunnies"})
	t.eq(sam.state.people.Jo.look.glasses, "sunnies", "")
	jo.leave()
	run(0.5)
	rejoin(jo, {"name": "Jo", "glasses": "plain"})
	t.eq(sam.state.people.Jo.look.glasses, "plain", "every time")


func test_someone_new_wears_their_first_outfit(t):
	var sam := hosting()
	var outfit := {"name": "Jo", "gender": "female", "skin": "deep", "hair": "bun", "hat": "straw", "top": "polo", "color": "green", "pants": "cargo", "pants_color": "olive", "glasses": "plain"}
	var jo := pc("Jo")
	rejoin(jo, outfit)
	t.eq(jo.me, "Jo", "")
	t.eq(sam.state.people.Jo.look, Looks.clean(outfit), "all of it")


func test_another_character_is_someone_else(t):
	var sam := hosting()
	var jo := joining("Jo", "Jo", Saves.new_token())
	sam.world.set_person("Jo", {"bar": [{"item": "stone", "count": 7}, null, null, null, null, null, null, null, null]})
	run(0.3)
	var bar: Array = sam.state.people.Jo.bar.duplicate(true)
	jo.leave()
	run(0.5)
	let_in(jo, "Jo", Saves.new_token())
	t.eq(jo.me, "Jo 2", "someone new")
	t.eq([sam.state.people.Jo.here, sam.state.people.Jo.bar], [false, bar], "Jo's still there, away, with what Jo had")
	t.eq(sam.state.people.keys(), ["Sam", "Jo", "Jo 2"], "")


# Everyone's state the same as the host's, as far as what goes on by itself every moment allows.
func same_as_host(t, host: Node, others: Array, note: String) -> void:
	for session in [host] + others:
		t.ok(absf(session.state.cook_clock - host.state.cook_clock) <= Homestead.CLOCK_SECONDS + 0.01, "%s: the cook clock is within a change of the host's" % note)
	for session in [host] + others:
		session.state.hour = 0.0
		session.state.cook_clock = 0.0
		for work in session.state.work.values():
			work.left = 0.0
	for session in others:
		t.eq(session.state.people.keys(), host.state.people.keys(), "%s: %s's people" % [note, session.me])
		t.ok(session.state == host.state, "%s: %s's the same as the host" % [note, session.me])


func test_a_new_name_renames_everywhere(t):
	var sam := hosting()
	var jo := joining("Jo")
	var al := joining("Al")
	t.eq(sam.world.request("Jo", "no_parking", {"from": 3, "to": 4, "is_on": true}), "", "Jo marks no parking")
	run(0.3)
	var heard := {sam: [], al: [], jo: []}
	for session in heard:
		session.changed.connect(func(change): heard[session].append(change))
	jo.leave()
	run(0.5)
	let_in(jo, "Joanne")
	run(0.5)
	t.eq([jo.me, jo.is_new_here], ["Joanne", false], "back, under the new name")
	t.eq(sam.state.people.keys(), ["Sam", "Joanne", "Al"], "in the same place among everyone")
	t.eq(sam.state.people.Joanne.look.name, "Joanne", "")
	t.eq([sam.tokens().has("Jo"), sam.tokens().has("Joanne"), sam._places.has("Jo"), sam._places.has("Joanne")], [false, true, false, true], "")
	var marked: Array = sam.state.no_parking.values()
	t.ok(not marked.is_empty() and marked.all(func(by): return by == "Joanne"), "what Jo did is Joanne's: %s" % [marked])
	var renamed := {"do": "renamed", "from": "Jo", "to": "Joanne"}
	t.eq([heard[sam].count(renamed), heard[al].count(renamed)], [1, 1], "everyone else hears it")
	t.eq(heard[jo].count(renamed), 0, "Joanne's PC has it already")
	same_as_host(t, sam, [jo, al], "")
	sam.save()
	t.eq(sam.saves()[0].tokens.keys(), ["Sam", "Joanne", "Al"], "and saved")


func test_sam_2_stays_while_sam_is_taken(t):
	var al := hosting("Al")
	var jo := joining("Jo", "Sam")
	var bo := joining("Bo", "Sam")
	t.eq([jo.me, bo.me], ["Sam", "Sam 2"], "")
	bo.leave()
	run(0.5)
	let_in(bo, "Sam")
	t.eq(bo.me, "Sam 2", "while somebody else is Sam")
	jo.leave()
	run(0.5)
	let_in(jo, "Joanne")
	bo.leave()
	run(0.5)
	let_in(bo, "Sam")
	t.eq([jo.me, bo.me], ["Joanne", "Sam"], "Sam once it's free")
	t.eq(al.state.people.keys(), ["Al", "Joanne", "Sam"], "")
	run(0.5)
	same_as_host(t, al, [jo, bo], "")


# Sam back as Samuel, and Mia, whose character is called Sam, let in one after the other before the host's next step. Mia
# takes the name Sam's just left.
func test_two_arrivals_in_one_step(t):
	var al := hosting("Al")
	var sam := joining("Sam")
	sam.leave()
	run(0.5)
	var mia := pc("Mia")
	sam.join("127.0.0.1", {"name": "Samuel"}, _port, Door.CODE, al._door.key)
	mia.join("127.0.0.1", {"name": "Sam"}, _port, Door.CODE, al._door.key)
	var at_door := func(name: String) -> Variant:
		for peer in al._strangers:
			if al._strangers[peer].get("hello", {}).get("look", {}).get("name") == name and al._strangers[peer].has("salt"):
				return peer
		return null
	# Each stops once it's at the door, so neither knocks before the other's there.
	for i in 400:
		al.step(STEP)
		if at_door.call("Samuel") == null:
			sam.step(STEP)
		if at_door.call("Sam") == null:
			mia.step(STEP)
		if at_door.call("Samuel") != null and at_door.call("Sam") != null:
			break
		OS.delay_msec(2)
	for name in ["Samuel", "Sam"]:
		var peer: int = at_door.call(name)
		al._hear_knock(peer, {"kind": Door.CODE, "proof": Door.proof(Door.CODE, al._door.key, al._strangers[peer].salt)})
	al.step(STEP)
	run(1.5)
	t.eq([sam.me, mia.me], ["Samuel", "Sam"], "")
	t.eq(al.state.people.keys(), ["Al", "Samuel", "Sam"], "")
	same_as_host(t, al, [sam, mia], "")


func test_reconnect_and_rename_leaves_no_ghost(t):
	var sam := hosting()
	var jo := joining("Jo")
	var al := joining("Al")
	# The same PC again, renamed, before the old connection's noticed as gone.
	var again := joining("Jo", "Joanne")
	run(1.0)
	t.eq([again.me, sam.state.people.keys()], ["Joanne", ["Sam", "Joanne", "Al"]], "")
	t.ok(not again.state.people.has("Jo"), "no Jo left behind on Joanne's PC")
	t.eq([_seen[jo].lost, jo.is_in()], [1, false], "the old connection's gone")
	same_as_host(t, sam, [again, al], "")


func test_a_late_joiner_gets_the_renamed_state(t):
	var sam := hosting()
	var jo := joining("Jo")
	jo.leave()
	run(0.5)
	let_in(jo, "Joanne")
	var bo := joining("Bo")
	run(1.0)
	t.eq(bo.state.people.keys(), ["Sam", "Joanne", "Bo"], "")
	same_as_host(t, sam, [jo, bo], "")


func test_back_on_a_new_connection_is_sent_away_first(t):
	var sam := hosting()
	var jo := joining("Jo")
	var heard := []
	sam.changed.connect(func(change): heard.append(change))
	sam.world.change({"do": "carrying", "name": "Jo", "id": 99})
	sam.world.change({"do": "heading", "name": "Jo", "to": {"id": 99}})
	run(0.3)
	heard.clear()
	# The same PC again, before the old connection's noticed as gone.
	var again := joining("Jo")
	t.eq([again.me, sam.state.people.keys(), sam.people_here()], ["Jo", ["Sam", "Jo"], ["Sam", "Jo"]], "never two of Jo")
	var went := heard.find({"do": "went", "name": "Jo"})
	var came := heard.find({"do": "came", "name": "Jo"})
	t.ok(went >= 0 and came > went, "away, then back: %s" % [heard.map(func(change): return change.do)])
	var before_back := heard.slice(0, maxi(came, 0))
	t.ok(before_back.has({"do": "carrying", "name": "Jo", "id": 0}), "put down what Jo carried")
	t.ok(before_back.has({"do": "heading", "name": "Jo", "to": {}}), "and stopped heading anywhere")
	t.eq([sam.state.get("carrying", {}).has("Jo"), sam.state.get("heading", {}).has("Jo")], [false, false], "")
	run(1.0)
	t.eq([_seen[jo].lost, jo.is_in(), again.is_in()], [1, false, true], "the old one's gone")


func test_welcome_says_who_is_new(t):
	var sam := hosting()
	var jo := joining("Jo")
	t.eq(jo.is_new_here, true, "the first time")
	jo.leave()
	run(0.5)
	let_in(jo, "Jo")
	t.eq(jo.is_new_here, false, "back again")
	t.eq(sam.is_new_here, true, "the host was new in a new land")
	sam.leave()
	sam.host({"name": "Sam"}, sam.saves()[0], _port)
	t.eq(sam.is_new_here, false, "and not when it's opened again")


func test_new_names_avoid_staff(t):
	var sam := hosting()
	var kim := joining("Kim")
	kim.leave()
	run(0.5)
	for name in ["Kim", "Bo"]:
		sam.world.change({"do": "staff", "name": name, "by": "Sam", "is_new": true, "staff": {"look": 5, "job": "counter", "post": 0, "start": 6, "end": 14, "worked": 0.0}})
	run(0.3)
	t.eq(joining("Bo").me, "Bo 2", "not a staff member's name")
	let_in(kim, "Kim")
	t.eq(kim.me, "Kim", "but whoever was Kim here first stays Kim")
	# Someone asking for work goes as soon as time passes without a real shopper, so straight from the state.
	sam.state.applicant = {"name": "Lee"}
	t.eq([sam._new_name("Lee"), sam._new_name("Kim"), sam._new_name("Mia")], ["Lee 2", "Kim 2", "Mia"], "nor someone asking for work")


func test_friends_are_from_other_pcs(t):
	var a := Saves.new_token()
	var b := Saves.new_token()
	var c := Saves.new_token()
	t.eq(SESSION.friends_in({"Sam": a, "Mia": b, "Jo": c}, [a, b]), ["Jo"], "")
	t.eq(SESSION.friends_in({}, [a]), [], "")


func test_the_host_plays_as_a_character(t):
	var sam := pc("Sam")
	var mine := Saves.new_token()
	t.eq(sam.host({"name": "Mia"}, {}, _port, false, mine), OK, "")
	t.eq([sam.me, sam._tokens[sam.me], sam.tokens()], ["Mia", mine, {"Mia": mine}], "")
	t.ok(mine != Saves.token(sam.folder), "not this PC's first")
	sam.leave()
	var save: Dictionary = sam.saves()[0]
	t.eq(sam.host({"name": "Mia Rose"}, save, _port, false, mine), OK, "")
	t.eq([sam.me, sam.state.people.keys(), sam.is_new_here], ["Mia Rose", ["Mia Rose"], false], "the same one again, renamed")
	sam.leave()
	sam.host({"name": "Mia Rose"}, sam.saves()[0], _port, false)
	t.eq([sam.me, sam.is_new_here], ["Mia Rose 2", true], "another character is someone else")


# A welcomed PC never gets changes older than its welcome: it already has them. Everyone else does, and the host hears
# them too.
func test_changes_waiting_at_the_welcome_go_to_everyone_else(t):
	var sam := hosting()
	var al := joining("Al")
	var heard := {sam: [], al: []}
	sam.changed.connect(func(change): heard[sam].append(change))
	al.changed.connect(func(change): heard[al].append(change))
	var jo := pc("Jo")
	var jos := []
	jo.changed.connect(func(change): jos.append(change))
	let_in(jo, "Jo")
	t.eq(jo.me, "Jo", "")
	for who in [sam, al]:
		t.eq(heard[who].count({"do": "came", "name": "Jo"}), 1, "%s hears Jo come" % who.me)
	t.ok(not jos.has({"do": "came", "name": "Jo"}), "but Jo's own PC already has it")
	run(1.5)
	for session in [sam, jo, al]:
		t.ok(absf(session.state.cook_clock - sam.state.cook_clock) <= Homestead.CLOCK_SECONDS + 0.01, "the cook clock is within a change of the host's")
	for session in [sam, jo, al]:
		session.state.hour = 0.0
		session.state.cook_clock = 0.0
	t.ok(jo.state == sam.state, "the same for Jo")
	t.ok(al.state == sam.state, "and for Al")


func test_hosting_an_old_world_takes_new_choices(t):
	var sam := hosting()
	sam.leave()
	var save: Dictionary = sam.saves()[0]
	_from_before(save.state.people.Sam.look)
	t.ok(not save.state.people.Sam.look.has("glasses"), "as it was saved")
	t.eq(sam.host({"name": "Sam", "glasses": "sunnies", "hat": "cap"}, save, _port), OK, "")
	t.eq([sam.state.people.Sam.look.glasses, sam.state.people.Sam.look.hat], ["sunnies", "none"], "")


func test_nobody_loses_their_color_to_someone_new(t):
	var sam := hosting()
	var jo := joining("Jo")
	var color: String = sam.state.people.Jo.look.color
	jo.leave()
	run(0.5)
	var bo := pc("Bo")
	bo.join("127.0.0.1", {"name": "Bo", "color": color}, _port, Door.CODE, sam._door.key)
	run(1.0)
	t.ok(sam.state.people.Bo.look.color != color, "it's still Jo's")
	# An older save can have the two of them in the same one.
	sam.state.people.Bo.look.color = color
	let_in(jo, "Jo")
	t.ok(sam.state.people.Jo.look.color != color, "not while Bo's in it")
	jo.leave()
	bo.leave()
	run(0.5)
	let_in(jo, "Jo")
	t.eq(sam.state.people.Jo.look.color, color, "and back again after")


func test_no_copy_no_writing_over(t):
	var sam := hosting()
	sam.save()
	sam._keep_morning()
	sam.leave()
	var path: String = sam.saves()[0].path
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	var found: Dictionary = sam.saves()[0]
	# Nothing can be put in a folder that's really a file.
	DirAccess.rename_absolute(sam.folder + "earlier", sam.folder + "elsewhere")
	FileAccess.open(sam.folder + "earlier", FileAccess.WRITE).close()
	t.eq([sam.rename_save(found, "Dusty's"), sam.host({"name": "Sam"}, found, _port) == OK], [false, false], "")
	t.eq(FileAccess.get_file_as_string(path), "not a save", "")
	DirAccess.remove_absolute(sam.folder + "earlier")


func test_going_on_from_an_earlier_morning(t):
	var sam := hosting()
	sam.save()
	sam._keep_morning()
	sam.save()
	sam.leave()
	t.eq(sam.saves().map(func(save): return save.is_earlier), [false], "")
	var path: String = sam.saves()[0].path
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	var found: Dictionary = sam.saves()[0]
	t.ok(found.is_earlier, "the list says so")
	t.ok(sam.rename_save(found, "Dusty's"), "")
	var kept := Array(DirAccess.get_files_at(sam.folder + "earlier/")).filter(func(one): return "_unopened_" in one)
	t.eq(kept.map(func(one): return FileAccess.get_file_as_string(sam.folder + "earlier/" + one)), ["not a save"], "what couldn't be opened is still there")
	t.ok(sam.delete_save(sam.saves()[0]), "")
	t.eq(DirAccess.get_files_at(sam.folder + "earlier/").size(), 0, "and goes with the save")


func test_renaming_a_save(t):
	var sam := hosting()
	sam.leave()
	var before: Dictionary = sam.saves()[0]
	t.eq([sam.rename_save(before, " \u200b "), sam.rename_save(before, "The Big Pineapple Stop By The Road")], [false, true], "")
	var after: Dictionary = sam.saves()[0]
	t.eq([sam.name_of(after), after.saved_at, after.path, after.state.people], ["The Big Pineapple Stop B", before.saved_at, before.path, before.state.people], "")
	sam.host({"name": "Sam"}, after, _port)
	t.eq([sam.state.place_name, sam.rename_save(after, "No"), sam.delete_save(after)], ["The Big Pineapple Stop B", false, false], "not while it's being played")


func test_deleting_a_save_takes_all_of_it(t):
	var sam := hosting()
	sam.save()
	sam._keep_morning()
	sam.leave()
	sam.host({"name": "Sam"}, {}, _port)
	sam.save()
	sam._keep_morning()
	sam.leave()
	var all: Array = sam.saves()
	t.eq([all.size(), sam.delete_save(all[1])], [2, true], "")
	t.eq(sam.saves().map(func(save): return save.path), [all[0].path], "only that one")
	t.eq(Array(DirAccess.get_files_at(sam.folder + "earlier/")).filter(func(file): return file.begins_with(all[1].path.get_file().trim_suffix(".save"))), [], "its mornings too, or it'd come back")
	t.eq(DirAccess.get_files_at(sam.folder + "earlier/").size(), 1, "")


func test_friends_hear_what_its_called(t):
	var sam := hosting()
	var jo := joining("Jo")
	t.eq([jo.name_place("Mine"), jo.state.place_name], [false, ""], "only whoever's hosting names it")
	sam.name_place("Dusty's")
	run(0.5)
	t.eq(jo.state.place_name, "Dusty's", "")


# A host always has somewhere to save. Without one, nothing is written, not even beside the game.
func test_no_save_without_a_place_for_it(t):
	var sam := pc("Sam")
	var land := Homestead.start(7)
	land.arrive("Sam", Looks.clean({"name": "Sam"}))
	sam.world = land
	sam.state = land.state
	sam.me = "Sam"
	sam.save()
	sam.leave()
	for path in [Saves.NEW, "res://" + Saves.NEW, sam.folder + Saves.NEW]:
		t.ok(not FileAccess.file_exists(path), "nothing at %s" % path)


func test_everyone_shares_a_party_for_discord(t):
	var sam := hosting()
	var jo := joining("Jo")
	t.ok(sam.party().length() == 16, "made up when it's open")
	t.eq(jo.party(), sam.party(), "and handed to whoever joins")
	t.ok(sam.party().is_valid_hex_number(), "made up, with nothing about the address in it")
	jo.leave()
	t.eq(jo.party(), "")
	var alone := pc("Alone")
	t.eq(alone.host({"name": "Alone"}, {}, _port + 50, false), OK)
	t.eq(alone.party(), "", "nobody can join a game that isn't open")
	t.eq(alone.open_up(), OK)
	t.eq(alone.party().length(), 16)


func test_joiners_learn_the_steam_host(t):
	var app := SteamApp.new()
	app.start(preload("res://tests/fake_steam.gd").new())
	var sam := pc("Sam")
	sam.steam = app
	sam.host({"name": "Sam"}, {}, _port)
	begin(sam)
	t.eq(sam.steam_host(), "76561198000000001", "the host's own, once it's open")
	var jo := joining("Jo")
	t.eq(jo.steam_host(), "76561198000000001", "and handed to whoever joins")
	jo.leave()
	t.eq(jo.steam_host(), "")
	sam.leave()
	sam.steam = null
	app.free()
	var alone := hosting("Alone")
	t.eq(alone.steam_host(), "", "a host without Steam")
	t.eq(joining("Kim").steam_host(), "")


func test_a_steam_friend_comes_in(t):
	var sam := steam_hosting()
	var jo := steam_pc("Jo", 766)
	steam_join(jo, sam, "Jo")
	t.eq([jo.me, _seen[jo].why], ["Jo", []])
	t.eq(sam.people_here(), ["Sam", "Jo"])


func test_not_a_friend_is_turned_away(t):
	var sam := steam_hosting()
	var kim := steam_pc("Kim", 767)
	steam_join(kim, sam, "Kim")
	t.eq([kim.me, _seen[kim].why], ["", [SESSION.NOT_FRIEND]])
	t.eq(sam.people_here(), ["Sam"])


func test_friends_of_friends_lets_them_in(t):
	var sam := steam_hosting()
	sam.friends_of_friends = true
	var kim := steam_pc("Kim", 767)
	steam_join(kim, sam, "Kim")
	t.eq([kim.me, _seen[kim].why], ["Kim", []])


func test_a_returning_player_gets_back_in(t):
	var sam := steam_hosting()
	var kim := steam_pc("Kim", 767)
	let_in(kim, "Kim")
	t.eq(kim.me, "Kim", "by code the first time")
	kim.leave()
	run(0.3)
	steam_join(kim, sam, "Kim")
	t.eq([kim.me, _seen[kim].why], ["Kim", []], "then by Steam, without being the host's Steam friend")


func test_an_old_invite_has_run_out(t):
	var sam := steam_hosting()
	var old: String = sam.party()
	sam.leave()
	sam.host({"name": "Sam"}, {}, _port)
	begin(sam)
	t.ok(sam.party() != old)
	var jo := steam_pc("Jo", 766)
	jo.join_steam(765, {"name": "Jo"}, old)
	for i in 100:
		run(STEP)
		if not _seen[jo].why.is_empty():
			break
	t.eq(_seen[jo].why, [SESSION.STALE])


func test_a_steam_knock_over_enet_is_wrong(t):
	var sam := steam_hosting()
	var jo := pc("Jo")
	jo.join("127.0.0.1", {"name": "Jo"}, _port, Door.STEAM, sam.party())
	run(1.0)
	t.eq([jo.me, _seen[jo].why], ["", [SESSION.WRONG]])


func test_eleventh_steam_joiner(t):
	var sam := steam_hosting()
	for i in 9:
		joining("P%d" % i)
	t.eq(sam.people_here().size(), 10)
	var jo := steam_pc("Jo", 766)
	steam_join(jo, sam, "Jo")
	t.eq(_seen[jo].why, [SESSION.FULL])


func test_steam_only_when_the_port_is_busy(t):
	t.expect_error("Couldn't create an ENet host")
	var blocker := Link.new()
	t.eq(blocker.host(_port), OK)
	var sam := steam_pc("Sam", 765)
	sam.steam._api.relations = {766: SteamApp.FRIEND}
	t.eq(sam.host({"name": "Sam"}, {}, _port), OK)
	begin(sam)
	t.eq([sam.is_open(), sam.has_codes()], [true, false])
	var jo := steam_pc("Jo", 766)
	steam_join(jo, sam, "Jo")
	t.eq(jo.me, "Jo")
	blocker.close()


func test_steam_refusals_say_what_to_do(t):
	t.eq(ConnectWords.advice(SESSION.NOT_FRIEND, "", true), "Only the host's Steam friends can join this game. Ask the host to add you as a Steam friend, or to let friends of friends join.")
	t.eq(ConnectWords.advice(SESSION.STALE, "", true), "That invite has run out, because the host's game has closed or opened again since. Ask for a new one.")
	t.eq(ConnectWords.advice(SESSION.CANT_REACH, "", true), "Can't reach the host through Steam. Check that the host is still playing, then press Try again.")
	t.ok(ConnectWords.advice(SESSION.CANT_REACH, "203.0.113.5:24680").begins_with("Can't reach 203.0.113.5:24680."), "an address is as it was")


func test_no_steam_no_change(t):
	t.expect_error("Couldn't create an ENet host")
	var blocker := Link.new()
	t.eq(blocker.host(_port), OK)
	var sam := pc("Sam")
	t.ok(sam.host({"name": "Sam"}, {}, _port) != OK, "a busy port still stops hosting")
	t.eq(sam.has_codes(), false)
	blocker.close()
	var again := hosting("Kim")
	t.eq([again.is_open(), again.has_codes()], [true, true])


# An answer comes back with the tag it was asked with, even when the host dropped some requests for coming too fast, so
# answers never get out of step with what asked.
func test_answers_carry_their_tag(t):
	var sam := hosting()
	var jo := joining("Jo")
	var got := []
	jo.answered.connect(func(_action, _why): got.append(jo.answer_tag))
	var sams := []
	sam.answered.connect(func(_action, _why): sams.append(sam.answer_tag))
	run(1.1)
	jo.ask("nothing", {}, "a")
	for i in 40:
		jo.ask("nothing", {}, "x%d" % i)
	run(1.1)
	jo.ask("nothing", {}, "z")
	run(0.5)
	t.eq(got.front(), "a", "the first")
	t.eq(got.back(), "z", "the last, after some were dropped")
	t.ok(got.size() < 42, "some were dropped: %d answers" % got.size())
	jo.ask("nothing")
	run(0.5)
	t.eq(got.back(), "", "no tag, an empty one")
	sam.ask("nothing", {}, "h")
	t.eq(sams, ["h"], "on the host too")


# A new game waits at dawn. A friend who joins meanwhile sees it waiting, and either can start it, for both.
func test_a_new_game_waits_until_someone_starts_the_day(t):
	var sam := pc("Sam")
	sam.host({"name": "Sam"}, {}, _port)
	var hour: float = sam.state.hour
	run(1.0)
	t.eq([sam.state.awaits_start, sam.state.hour], [true, hour], "it waits at dawn")
	var jo := joining("Jo")
	t.ok(jo.state.get("awaits_start", false), "Jo joins a waiting morning")
	jo.ask("start_day")
	run(0.5)
	t.ok(sam.state.awaits_start, "not before Sam's named the place")
	sam.world.change({"do": "called", "name": "Test Stop"})
	jo.ask("start_day")
	sam.ask("start_day")
	run(1.0)
	t.eq([sam.state.awaits_start, jo.state.awaits_start], [false, false], "started for both")
	t.ok(sam.state.hour > hour, "and the clock runs")


# People go out as shoppers, then the rescue crew, then staff. When there are too many to send, the shoppers are the ones left out.
func test_the_trim_keeps_staff_and_the_crew(t):
	var fields := Traffic.SHOPPER_FIELDS
	var people := PackedFloat32Array()
	for i in 1500:
		people.append_array(PackedFloat32Array([100 + i, 1.0, 2.0, 0.0, 0.0, -1.0]))
	var tail := PackedFloat32Array()
	for id in [Rescue.CREW_FROM + 2, Rescue.CREW_FROM + 3, 44, 45, 46]:
		tail.append_array(PackedFloat32Array([id, 3.0, 4.0, 0.0, 0.0, -1.0]))
	people.append_array(tail)
	var traffic := {"vehicles": PackedFloat32Array(), "people": people, "grills": PackedFloat32Array()}
	t.ok(Messages.pack("traffic", traffic).size() > Messages.KINDS.traffic.most_bytes, "too many to send")
	var fitted: Dictionary = SESSION.fitted_traffic(traffic, tail.size())
	t.ok(Messages.pack("traffic", fitted).size() <= Messages.KINDS.traffic.most_bytes, "now it fits")
	t.eq(fitted.people.slice(fitted.people.size() - tail.size()), tail, "staff and crew all still there, at the end")
	t.ok(fitted.people.size() > tail.size(), "and some shoppers")
	t.eq(fitted.people.size() % fields, 0, "whole people")
	t.eq(fitted.people.slice(0, 6 * fields), people.slice(0, 6 * fields), "the first shoppers kept")


# Review focus 4: the list is part of the world sent on joining, and changes reach everyone. The orders have no real
# customers, and the host's Service drops those on its next pass, so it is told to rest for this test (builder review I10).
func test_a_joiner_sees_the_orders(t):
	var sam := hosting()
	sam.world.service.rests = true
	var order := MealOrders.entry("garden_salad", 1, "counter", Vector2(10.5, 10.5), 1, 1).merged({"where": "Inside",
		"seated": true, "state": "ready", "plate": 2}, true)
	sam.world.change({"do": "meal_order", "id": 7, "order": order})
	run(1.0)
	var jo := joining("Jo")
	run(1.5)
	t.eq(jo.state.meal_orders, {7: order}, "in the welcome")
	sam.world.change({"do": "meal_order", "id": 8, "order": order.merged({"n": 2}, true)})
	sam.world.change({"do": "meal_order", "id": 7, "order": {}})
	run(1.0)
	t.eq(jo.state.meal_orders, {8: order.merged({"n": 2}, true)}, "and in the changes after")
	sam.world.change({"do": "meal_orders"})
	run(1.0)
	t.eq(jo.state.meal_orders, {}, "")
