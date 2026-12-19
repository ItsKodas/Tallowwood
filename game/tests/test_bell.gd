extends "res://tests/kitchen_land.gd"

# The service bell: a small build that makes wherever it sits somewhere to serve from. On the ground, on a table, or on a
# window ledge facing out, with the queue straight out from its front.

# A room from (23, 8) to (25, 9), floored, with a serving window in its north wall at (24, 8).
const HATCH := Vector2i(49, 16)
const SHUT := Vector2i(47, 16)


func room() -> void:
	for x in range(23, 26):
		for y in [8, 9]:
			piece(Edges.of_cell(Vector2i(x, y)), "timber_floor")
	piece(HATCH, "serving_window")


func piece(at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# A bell from slot 0, with one put there first if it's empty. Gives its id, or the reason it couldn't.
func set_bell(args: Dictionary) -> Variant:
	if land.state.people[SAM].bar[0] == null:
		give(SAM, {"bell": 1})
	var why := land.request(SAM, "set_down", {"slot": 0, "cell": Vector2i(args.at.floor()) if args.has("at") else Vector2i.ZERO, "turn": 0}.merged(args, true))
	if why != "":
		return why
	land.set_build(land.state.next_id - 1, {"till": only(["garden_salad"])})
	return land.state.next_id - 1


# A kitchen with nothing to serve from: no counter, and the board somewhere new.
func bare_kitchen() -> void:
	kitchen()
	land.change({"do": "build", "id": counter, "build": null})
	land.change({"do": "build", "id": board, "build": null})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})


func test_what_it_is(t):
	var bell: Dictionary = Things.BUILDS.bell
	t.eq([bell.in, bell.cost, bell.item], ["Kitchen", {"planks": 2}, "bell"], "")
	t.ok(Things.can_go_anywhere("bell") and "bell" in Tops.RIDERS, "goes anywhere, and rides like a radio")
	t.ok(Things.ITEMS.has("bell") and "bell" in Things.STORABLE, "")
	t.ok(not Pages.BUSINESSES.values().any(func(shop): return shop.get("sells", {}).has("bell")), "never ordered")


func test_built_from_the_menu_and_set_down_from_hand(t):
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var table := put("picnic_table", Vector2i(22, 6))
	give(SAM, {"planks": 2})
	t.eq(land.request(SAM, "place", {"what": "bell", "cell": Vector2i(23, 7), "turn": 0, "on": table, "at": Vector2(23.0, 7.0), "angle": 0}), "", "")
	var built: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([built.on, built.left, bar_count(SAM, "planks")], [table, Things.BUILDS.bell.hits, 0], "for two planks")
	var id: Variant = set_bell({"at": Vector2(24.5, 4.5), "angle": 90})
	t.ok(id is int, "set down on the ground: %s" % [id])
	t.eq([land.state.builds[id].left, bar_count(SAM, "bell")], [0, 0], "finished, from my hand")


func test_taking_its_table_or_window_down_gives_it_back(t):
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var table := put("picnic_table", Vector2i(22, 6))
	var on_table: Variant = set_bell({"on": table, "at": Vector2(23.0, 7.0), "angle": 0})
	t.ok(on_table is int, "%s" % [on_table])
	land.take_changes()
	t.eq(land.request(SAM, "take_down", {"id": table}), "", "")
	t.eq([bar_count(SAM, "bell"), land.state.builds.has(on_table)], [1, false], "the bell comes back")
	var news := land.take_changes().filter(func(one): return one.do == "removed")
	t.eq(news[0].gives.keys(), ["bell", "wood"], "the bell first")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	room()
	land.stand(SAM, Vector2(24.5, 8.5))
	var on_ledge: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 0})
	t.ok(on_ledge is int, "%s" % [on_ledge])
	land.take_changes()
	t.eq(land.request(SAM, "take_piece", {"at": HATCH}), "", "")
	t.eq([bar_count(SAM, "bell"), bar_count(SAM, "planks"), land.state.builds.has(on_ledge)], [1, 3, false], "the bell, then the window's planks")
	t.eq(land.take_changes().filter(func(one): return one.do == "piece_removed")[0].gives.keys(), ["bell", "planks"], "")
	# Swapped for a window with a lower ledge, it's handed over too.
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	piece(HATCH, "serving_window")
	var again: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 0})
	land.change({"do": "plans", "what": "timber_window", "by": SAM, "list": [HATCH]})
	give(SAM, {"planks": 2})
	land._time += 1.0
	t.eq(land.request(SAM, "build_piece", {"at": HATCH}), "", "")
	t.eq([bar_count(SAM, "bell"), land.state.builds.has(again)], [1, false], "")


# The three places a bell goes, each with an open board near its front: {bell, front, behind}, where front is the first
# queue spot and behind where whoever serves stands.
func on_the_ground() -> Dictionary:
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var id: Variant = set_bell({"at": Vector2(24.5, 6.5), "angle": 0})
	put("menu_board", Vector2i(26, 5), {"menu": ["garden_salad"], "is_open": true})
	return {"bell": id, "front": Vector2(24.5, 5.5), "behind": Vector2(24.5, 7.5)}


func on_a_table() -> Dictionary:
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var table := put("picnic_table", Vector2i(22, 6))
	var id: Variant = set_bell({"on": table, "at": Vector2(23.0, 7.0), "angle": 0})
	put("menu_board", Vector2i(25, 4), {"menu": ["garden_salad"], "is_open": true})
	# Clear of the table both ways, on tiles anyone can walk to.
	return {"bell": id, "front": Vector2(23.5, 5.5), "behind": Vector2(23.5, 8.5), "table": table}


func on_a_ledge() -> Dictionary:
	bare_kitchen()
	room()
	land.stand(SAM, Vector2(24.5, 8.5))
	# Turned to face in, it still faces out of the building.
	var id: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 180})
	put("menu_board", Vector2i(26, 6), {"menu": ["garden_salad"], "is_open": true})
	return {"bell": id, "front": Vector2(24.5, 7.5), "behind": Vector2(24.5, 8.5)}


# Set down lined up with the tiles, as it goes by default: cell and turn, no at or angle.
func on_the_grid() -> Dictionary:
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var id: Variant = set_bell({"cell": Vector2i(24, 6)})
	put("menu_board", Vector2i(26, 5), {"menu": ["garden_salad"], "is_open": true})
	return {"bell": id, "front": Vector2(24.5, 5.5), "behind": Vector2(24.5, 7.5)}


func on_a_crate() -> Dictionary:
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var crate := put("crate", Vector2i(24, 6))
	var id: Variant = set_bell({"on": crate, "at": Vector2(24.5, 6.5), "angle": 0})
	put("menu_board", Vector2i(26, 5), {"menu": ["garden_salad"], "is_open": true})
	return {"bell": id, "front": Vector2(24.5, 5.5), "behind": Vector2(24.5, 7.5), "table": crate}


func on_a_prep_table() -> Dictionary:
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var prep := put("prep_table", Vector2i(23, 6))
	var id: Variant = set_bell({"on": prep, "at": Vector2(24.0, 6.5), "angle": 0})
	put("menu_board", Vector2i(26, 4), {"menu": ["garden_salad"], "is_open": true})
	return {"bell": id, "front": Vector2(24.5, 5.5), "behind": Vector2(24.5, 7.5), "table": prep}


# At 45 degrees the line goes off on the diagonal, and two in line can share a tile.
func tilted() -> Dictionary:
	bare_kitchen()
	land.stand(SAM, Vector2(22.5, 4.5))
	var id: Variant = set_bell({"at": Vector2(24.5, 6.5), "angle": 45})
	put("menu_board", Vector2i(27, 6), {"menu": ["garden_salad"], "is_open": true})
	return {"bell": id, "front": Vector2(25.5, 5.5), "behind": Vector2(23.5, 7.5), "angle": 45}


# In the east wall of the room, a wall along y, facing out east.
const EAST := Vector2i(52, 17)


func on_a_side_window(what: String) -> Dictionary:
	bare_kitchen()
	room()
	piece(EAST, what)
	land.stand(SAM, Vector2(25.5, 8.5))
	var id: Variant = set_bell({"ledge": EAST, "at": Edges.middle(EAST), "angle": 0})
	put("menu_board", Vector2i(28, 10), {"menu": ["garden_salad"], "is_open": true})
	return {"bell": id, "front": Vector2(26.5, 8.5), "behind": Vector2(25.5, 8.5), "angle": 90}


func on_a_timber_window() -> Dictionary:
	return on_a_side_window("timber_window")


func on_a_stone_window() -> Dictionary:
	return on_a_side_window("stone_window")


func places() -> Array[Callable]:
	return [on_the_ground, on_a_table, on_a_ledge, on_the_grid, on_a_crate, on_a_prep_table, tilted, on_a_timber_window, on_a_stone_window]


func test_where_the_queue_goes(t):
	for place in places():
		var at: Dictionary = place.call()
		t.ok(at.bell is int, "%s: %s" % [place.get_method(), at.bell])
		var bell: Dictionary = land.state.builds[at.bell]
		var angle: int = at.get("angle", 0)
		t.eq([bell.get("angle", bell.turn * 90), bell.turn], [angle, roundi(angle / 90.0) % 4], "%s: facing out" % place.get_method())
		t.ok(Dishes.is_serving_spot(land.state, bell), "")
		t.eq(Dishes.serving_spots(land.state), [at.bell], "the only place to serve from")
		var spots := Dishes.queue_spots(land.state, bell)
		t.eq([spots.size(), spots[0], Dishes.behind(land.state, bell)], [Dishes.QUEUE, at.front, at.behind], place.get_method())
		t.ok(spots.all(func(one): return not land.in_the_way().is_taken(Vector2i(one.floor()))), "%s: nobody queues in anything" % place.get_method())
		t.ok(not land.in_the_way().is_taken(Vector2i(at.behind.floor())), "nor serves from in anything")
		t.eq(Dishes.why_counter_closed(land.state, at.bell), "", "%s: open" % place.get_method())


func test_a_player_serves_at_each(t):
	for place in places():
		var at: Dictionary = place.call()
		land.state.people[SAM].plates = ["garden_salad"]
		land._spots[SAM] = Vector2(30.0, 3.0)
		land.traffic.add_hungry(["garden_salad", "fruit_cup"])
		drive(60.0)
		var ticket: Variant = land.state.builds[at.bell].get("ticket")
		t.ok(ticket != null and ticket.dish == "garden_salad", "%s: a ticket at the bell: %s" % [place.get_method(), ticket])
		t.ok(land._changes.any(func(one): return one.do == "bell" and one.id == at.bell and one.at == Plot.middle_of(land.state.builds[at.bell])), "it rings, at the bell")
		t.eq(land.request(SAM, "serve", {"id": at.bell}), Dishes.NOT_BEHIND_BELL, "")
		land._spots[SAM] = at.behind + Vector2(0.2, -0.2)
		var money: int = land.state.money
		t.eq(land.request(SAM, "serve", {"id": at.bell}), "", place.get_method())
		t.eq(land.state.money, money + 8, "paid")


func drive_all(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)


func test_staff_serve_at_each(t):
	for place in places():
		var at: Dictionary = place.call()
		land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
		land.change({"do": "staff", "name": "Kim", "by": SAM, "is_new": true, "staff": {"look": 5, "job": "counter", "post": 0, "start": 6, "end": 14, "worked": 0.0}})
		t.eq(land.request(SAM, "staff_set", {"name": "Kim", "fields": {"post": at.bell}}), "", "%s: a bell is somewhere to work" % place.get_method())
		land.staff.walkers.append({"name": "Kim", "id": 5, "at": Vector2(21.5, 11.5), "facing": 0.0, "way": [], "doing": "to_post", "carries": "", "wait": 0.0, "seen": 0})
		land._spots[SAM] = Vector2(30.0, 3.0)
		drive_all(20.0)
		t.ok(Dishes.is_behind(land.state, land.state.builds[at.bell], land.staff.spot_of("Kim")), "%s: behind it: %s" % [place.get_method(), land.staff.spot_of("Kim")])
		var money: int = land.state.money
		land.traffic.add_hungry(["garden_salad", "fruit_cup"])
		drive_all(90.0)
		t.eq(land.state.money, money + 8, "%s: served" % place.get_method())
		t.eq(land.state.builds[at.bell].get("served_by"), "Kim", "")


func test_closed_when_switched_off_or_with_its_front_blocked(t):
	var at := on_the_ground()
	land.request(SAM, "till_open", {"id": at.bell, "is_open": false})
	t.eq(Dishes.why_counter_closed(land.state, at.bell), Dishes.SWITCHED_OFF, "")
	t.eq(land.traffic._open_counters(), {}, "")
	at = on_the_ground()
	put("crate", Vector2i(24, 5))
	t.eq(Dishes.why_counter_closed(land.state, at.bell), Dishes.BELL_FRONT_SHUT, "something built where the first would stand")
	at = on_a_table()
	t.eq(Dishes.why_counter_closed(land.state, at.bell), "", "")
	piece(Edges.between(Vector2i(23, 5), Vector2i(23, 6)), "timber_wall")
	t.eq(Dishes.why_counter_closed(land.state, at.bell), Dishes.BELL_FRONT_SHUT, "a wall across its front")
	piece(Edges.between(Vector2i(23, 5), Vector2i(23, 6)), "serving_window")
	t.eq(Dishes.why_counter_closed(land.state, at.bell), "", "a serving window isn't")
	at = on_a_ledge()
	t.eq(Dishes.why_counter_closed(land.state, at.bell), "", "the window is the opening")
	put("crate", Vector2i(24, 7))
	t.eq(Dishes.why_counter_closed(land.state, at.bell), Dishes.BELL_FRONT_SHUT, "")
	# Facing off the side of the land, nobody can queue.
	bare_kitchen()
	land.stand(SAM, Vector2(1.5, 10.5))
	var at_edge: Variant = set_bell({"at": Vector2(0.5, 10.5), "angle": 270})
	put("menu_board", Vector2i(2, 12), {"menu": ["garden_salad"], "is_open": true})
	t.eq(Dishes.queue_spots(land.state, land.state.builds[at_edge])[0], Vector2(-0.5, 10.5), "")
	t.eq(Dishes.why_counter_closed(land.state, at_edge), Dishes.BELL_FRONT_SHUT, "")


func test_facing_out_of_the_window(t):
	var at := on_a_ledge()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	t.eq(land.request(SAM, "take_down", {"id": at.bell}), "", "")
	# Floored on the other side instead, it faces south.
	for x in range(23, 26):
		for y in [8, 9]:
			land.change({"do": "piece", "at": Edges.of_cell(Vector2i(x, y)), "piece": null})
		piece(Edges.of_cell(Vector2i(x, 7)), "timber_floor")
	var south: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 0})
	t.eq([land.state.builds[south].angle, land.state.builds[south].turn], [180, 2], "")
	t.eq(Dishes.queue_spots(land.state, land.state.builds[south])[0], Vector2(24.5, 8.5), "")
	# Floored both sides, a roof says which is in.
	land.request(SAM, "take_down", {"id": south})
	piece(Edges.of_cell(Vector2i(24, 8)), "timber_floor")
	land.state.roofs[Vector2i(24, 8)] = {"what": "timber_roof", "of": Vector2i(24, 8), "turn": 0, "by": SAM}
	var roofed: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 180})
	t.eq(land.state.builds[roofed].angle, 0, "out of the roofed side")
	# With nothing to tell them apart, it goes the way it's turned.
	land.request(SAM, "take_down", {"id": roofed})
	land.state.roofs.clear()
	var turned: Variant = set_bell({"ledge": HATCH, "at": Edges.middle(HATCH), "angle": 180})
	t.eq(land.state.builds[turned].angle, 180, "")
	# Moved along to another window, it faces out of that one.
	var faced := Dishes.faced(land.state, Tops.riding("bell", {"ledge": HATCH}, 170))
	t.eq(faced.angle, 180, "")


func test_a_bell_on_a_counter_adds_nothing(t):
	kitchen()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.stand(SAM, Vector2(23.5, 9.5))
	var bell: Variant = set_bell({"on": counter, "at": Vector2(23.5, 8.5), "angle": 0})
	t.ok(bell is int, "%s" % [bell])
	t.ok(not Dishes.is_serving_spot(land.state, land.state.builds[bell]), "")
	t.eq(Dishes.serving_spots(land.state), [counter], "one queue")
	t.eq(land.traffic._open_counters().keys(), [counter], "")
	t.eq([Dishes.spot_for(land.state, bell), Dishes.spot_for(land.state, counter), Dishes.spot_for(land.state, board)], [counter, counter, 0], "the bell stands for its counter")
	t.eq(Dishes.counter_for(land.state, land.state.builds[board]), counter, "")


func test_taking_the_window_down_sends_the_queue_away(t):
	var at := on_a_ledge()
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive(60.0)
	t.ok(land.state.builds[at.bell].get("ticket") != null, "someone's waiting")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.stand(SAM, at.behind)
	t.eq(land.request(SAM, "take_piece", {"at": HATCH}), "", "")
	t.eq(bar_count(SAM, "bell"), 1, "the bell's handed back")
	var gave_up: int = land.today.get("gave_up", 0)
	drive(1.0)
	t.eq(land.today.get("gave_up", 0), gave_up + 1, "")
	t.ok(not land.traffic.shoppers.any(func(one): return one.doing in ["to_queue", "queued"]), "nobody's queueing")


func test_moved_onto_a_counter_its_queue_goes(t):
	var at := on_a_ledge()
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive(60.0)
	t.ok(land.state.builds[at.bell].get("ticket") != null, "someone's waiting")
	var counter_now := put("counter", Vector2i(28, 12))
	land.change({"do": "build", "id": at.bell, "build": Tops.riding("bell", {"on": counter_now, "at": Vector2(28.5, 12.5)}, 0).merged({"left": 0, "by": SAM})})
	var gave_up: int = land.today.get("gave_up", 0)
	drive(1.0)
	t.eq(land.today.get("gave_up", 0), gave_up + 1, "")
	t.ok(not land.traffic.shoppers.any(func(one): return one.doing in ["to_queue", "queued"]), "nobody's queueing at it")


# Someone at the front with a ticket at the bell, and the rest of us out of the way.
func queued(at: Dictionary) -> void:
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive(60.0)


func is_anyone_queueing() -> bool:
	return land.traffic.shoppers.any(func(one): return one.doing in ["to_queue", "queued"])


func test_picked_up_with_someone_waiting(t):
	var at := on_the_ground()
	queued(at)
	t.ok(land.state.builds[at.bell].get("ticket") != null, "a ticket open")
	land.stand(SAM, Vector2(25.5, 6.5))
	t.eq(land.request(SAM, "take_down", {"id": at.bell}), "", "")
	t.eq(bar_count(SAM, "bell"), 1, "in my hand")
	var gave_up: int = land.today.get("gave_up", 0)
	drive(1.0)
	t.eq([land.today.get("gave_up", 0), is_anyone_queueing()], [gave_up + 1, false], "they give up")


func test_moved_with_someone_waiting(t):
	var at := on_the_ground()
	queued(at)
	var ticket: Variant = land.state.builds[at.bell].get("ticket")
	t.ok(ticket != null, "")
	land.stand(SAM, Vector2(25.5, 4.5))
	t.eq(land.request(SAM, "move", {"id": at.bell, "cell": Vector2i(27, 6), "turn": 0, "at": Vector2(27.5, 6.5), "angle": 0}), "", "")
	t.eq(land.state.builds[at.bell].get("ticket"), ticket, "the ticket goes with it")
	drive(10.0)
	var front: Array = land.traffic.shoppers.filter(func(one): return one.get("counter", 0) == at.bell)
	t.ok(front.size() == 1 and front[0].at.distance_to(Vector2(27.5, 5.5)) < 0.2, "the line forms again in front: %s" % [front.map(func(one): return one.at)])
	land.state.people[SAM].plates = ["garden_salad"]
	land._spots[SAM] = Vector2(27.5, 7.5)
	t.eq(land.request(SAM, "serve", {"id": at.bell}), "", "served from behind where it is now")


func test_its_table_taken_down_with_someone_waiting(t):
	var at := on_a_table()
	queued(at)
	t.ok(land.state.builds[at.bell].get("ticket") != null, "")
	land.stand(SAM, Vector2(23.0, 5.0))
	t.eq(land.request(SAM, "take_down", {"id": at.table}), "", "")
	t.eq(bar_count(SAM, "bell"), 1, "the bell comes back")
	var gave_up: int = land.today.get("gave_up", 0)
	drive(1.0)
	t.eq([land.today.get("gave_up", 0), is_anyone_queueing()], [gave_up + 1, false], "")


func test_its_table_moved_with_someone_waiting(t):
	var at := on_a_table()
	queued(at)
	land.stand(SAM, Vector2(25.0, 6.0))
	t.eq(land.request(SAM, "move", {"id": at.table, "cell": Vector2i(26, 8), "turn": 0}), "", "")
	t.eq(land.state.builds[at.bell].at, Vector2(27.0, 9.0), "the bell goes with its table")
	t.ok(land.state.builds[at.bell].get("ticket") != null, "and so does the ticket")
	drive(10.0)
	var front: Array = land.traffic.shoppers.filter(func(one): return one.get("counter", 0) == at.bell)
	t.ok(front.size() == 1 and front[0].at.distance_to(Vector2(27.5, 7.5)) < 0.2, "the line forms again: %s" % [front.map(func(one): return one.at)])
	land.state.people[SAM].plates = ["garden_salad"]
	land._spots[SAM] = Vector2(27.5, 10.5)
	t.eq(land.request(SAM, "serve", {"id": at.bell}), "", "")


func hire_kim(post: int) -> void:
	land.change({"do": "staff", "name": "Kim", "by": SAM, "is_new": true, "staff": {"look": 5, "job": "counter", "post": 0, "start": 6, "end": 14, "worked": 0.0}})
	land.request(SAM, "staff_set", {"name": "Kim", "fields": {"post": post}})
	land.staff.walkers.append({"name": "Kim", "id": 5, "at": Vector2(21.5, 11.5), "facing": 0.0, "way": [], "doing": "to_post", "carries": "", "wait": 0.0, "seen": 0})


func test_staff_follow_a_bell_that_moves(t):
	var at := on_the_ground()
	hire_kim(at.bell)
	land._spots[SAM] = Vector2(30.0, 3.0)
	drive_all(1.5)
	t.eq(land.staff.walker_of("Kim").doing, "to_post", "on the way")
	land.stand(SAM, Vector2(25.5, 4.5))
	t.eq(land.request(SAM, "move", {"id": at.bell, "cell": Vector2i(27, 6), "turn": 0, "at": Vector2(27.5, 6.5), "angle": 0}), "", "")
	land._spots[SAM] = Vector2(30.0, 3.0)
	drive_all(25.0)
	t.ok(Dishes.is_behind(land.state, land.state.builds[at.bell], land.staff.spot_of("Kim")), "behind it where it is now: %s" % [land.staff.spot_of("Kim")])


func test_staff_at_a_bell_put_on_a_counter_work_the_counter(t):
	kitchen()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.stand(SAM, Vector2(22.5, 4.5))
	var bell: Variant = set_bell({"at": Vector2(28.5, 6.5), "angle": 0})
	hire_kim(bell)
	t.eq(land.state.staff.Kim.post, bell, "")
	land.change({"do": "build", "id": bell, "build": Tops.riding("bell", {"on": counter, "at": Vector2(23.5, 8.5)}, 0).merged({"left": 0, "by": SAM})})
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	land._spots[SAM] = Vector2(30.0, 3.0)
	drive_all(20.0)
	t.ok(Dishes.is_behind(land.state, land.state.builds[counter], land.staff.spot_of("Kim")), "behind the counter: %s" % [land.staff.spot_of("Kim")])
	var money: int = land.state.money
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive_all(90.0)
	t.eq([land.state.money, land.state.builds[counter].get("served_by")], [money + 8, "Kim"], "and serve there")


func test_a_bell_can_take_a_counters_board(t):
	kitchen()
	t.eq(MenuPanel.where_words(land.state, land.state.builds[board]), "", "only the counter's near it")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.stand(SAM, Vector2(25.5, 5.5))
	# Facing the board from the other side, its front only a tile away.
	var bell: Variant = set_bell({"at": Vector2(26.5, 8.5), "angle": 270})
	t.eq(Dishes.counter_for(land.state, land.state.builds[board]), bell, "the nearer front wins")
	t.eq(Dishes.spots_near(land.state, land.state.builds[board]), [bell, counter], "")
	t.eq(Dishes.why_counter_closed(land.state, counter), "", "the counter stays open: a board no longer decides")
	t.eq(MenuPanel.where_words(land.state, land.state.builds[board]), "Sells at the nearest bell only, not the counter.", "the board says so")
	land.change({"do": "build", "id": bell, "build": null})
	land.change({"do": "build", "id": board, "build": null})
	var far_board := put("menu_board", Vector2i(35, 7), {"menu": ["fruit_cup"], "is_open": true})
	t.eq(MenuPanel.where_words(land.state, land.state.builds[far_board]), MenuPanel.NO_COUNTER, "")


func test_old_saves_with_bells(t):
	var at := on_a_ledge()
	queued(at)
	land.set_build(at.bell, {"served_by": SAM})
	t.ok(land.state.builds[at.bell].get("ticket") != null and land.state.builds[at.bell].get("waiting", 0) > 0, "")
	land.stand(SAM, Vector2(22.5, 4.5))
	var table := put("picnic_table", Vector2i(28, 2))
	var on_table: Variant = set_bell({"on": table, "at": Vector2(29.0, 3.0), "angle": 0})
	t.ok(on_table is int, "")
	var saved := land.saved()
	saved.state.builds[200] = {"what": "bell", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "at": Vector2(30.5, 12.5), "angle": 0, "on": 999}
	saved.state.builds[201] = {"what": "bell", "cell": Vector2i(32, 12), "turn": 0, "left": 0, "at": Vector2(32.5, 12.5), "angle": 0, "ledge": HATCH}
	var back := Homestead.new(saved.state, saved.today)
	var now: Dictionary = back.state.builds
	t.eq([now[at.bell].ledge, now[at.bell].angle, now[on_table].on], [HATCH, 0, table], "they keep their window and table")
	t.ok(["ticket", "waiting", "served_by"].all(func(field): return not now[at.bell].has(field)), "nobody's waiting after a load")
	t.ok(not Tops.rides(now[200]) and not now[201].has("ledge"), "one on nothing, and a second on a taken ledge, are on the ground")
	t.eq(Dishes.serving_spots(back.state), [at.bell, on_table, 200, 201], "")


func test_two_bells_share_a_board(t):
	var at := on_the_ground()
	land.stand(SAM, Vector2(26.5, 7.5))
	# Its front two tiles further from the board than the first's.
	var second: Variant = set_bell({"at": Vector2(28.5, 7.5), "angle": 0})
	t.ok(second is int, "%s" % [second])
	var board_id: int = land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "menu_board")[0]
	t.eq(Dishes.spots_near(land.state, land.state.builds[board_id]), [at.bell, second], "")
	t.eq(MenuPanel.where_words(land.state, land.state.builds[board_id]), "Sells at the nearest bell only, not another bell.", "")


func test_nowhere_to_stand_behind_it(t):
	var at := on_a_prep_table()
	t.eq(Dishes.why_counter_closed(land.state, at.bell), "", "")
	# A fridge right behind the prep table, where whoever serves would stand.
	put("fridge", Vector2i(24, 7))
	t.eq(Dishes.why_counter_closed(land.state, at.bell), Dishes.BELL_BACK_SHUT, "")
	var board_id: int = land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "menu_board").back()
	t.eq(Dishes.why_closed(land.state, land.state.builds[board_id]), Dishes.BELL_BACK_SHUT, "the board says so too")
	t.eq(land.traffic._open_counters(), {}, "nobody stops for it")
