extends "res://tests/helper.gd"

# Sitting down, things on paths, and things that aren't lined up with the tiles.

const HERE := Vector2i(23, 5)


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 4.5))


func put(build: Dictionary) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": build.merged({"left": 0})})
	return id


func on_tile(what: String, cell := HERE, turn := 0) -> int:
	return put({"what": what, "cell": cell, "turn": turn})


func test_sitting(t):
	begin()
	var id := on_tile("bench")
	t.eq(land.request(SAM, "sit", {"id": id, "place": 1}), "", "")
	t.eq(land.state.people[SAM].seat, {"id": id, "place": 1, "is_turned": false}, "")
	t.eq(land.request(JO, "sit", {"id": id, "place": 1}), "", "")
	t.eq(land.state.people[JO].seat.place, 0, "beside Sam instead of on them")
	t.eq(land.request(SAM, "take_down", {"id": id}), Homestead.SITTING, "")
	t.eq(land.request(SAM, "move", {"id": id, "cell": HERE + Vector2i(0, 2), "turn": 0}), Homestead.SITTING, "")
	t.eq([land.request(SAM, "get_up", {}), land.state.people[SAM].seat], ["", {}], "")
	var stump := on_tile("stump", Vector2i(21, 5))
	t.eq(land.request(SAM, "sit", {"id": stump, "place": 0}), "", "")
	t.eq(land.request(JO, "sit", {"id": stump, "place": 0}), Homestead.NO_SEATS, "")
	land.go_away(SAM)
	t.eq(land.state.people[SAM].seat, {}, "")
	for bad in [{"id": 999, "place": 0}, {"id": on_tile("crate", Vector2i(24, 7)), "place": 0}]:
		t.eq(land.request(JO, "sit", bad), Homestead.GONE, "")
	t.eq([land.request(JO, "sit", {"id": stump, "place": 77}), land.state.people[JO].seat.place], ["", 0], "")


func test_logs_face_the_fire(t):
	begin()
	var log := on_tile("log_bench")
	land.request(SAM, "sit", {"id": log, "place": 0})
	t.eq(land.state.people[SAM].seat.is_turned, false, "they face the side they came from")
	on_tile("campfire", HERE + Vector2i(0, 2))
	land.request(SAM, "sit", {"id": log, "place": 0})
	t.eq(land.state.people[SAM].seat.is_turned, true, "")
	var seat := Plot.seat(land.state.builds[log], 0, true)
	t.ok(Vector2.from_angle(seat.facing).dot(Vector2(0, 1)) > 0.99, "")


# The arrows placing a seat shows are the way people really sit on it, at any angle, with a fire or without.
func test_seat_arrows_are_how_people_sit(t):
	begin()
	for angle in [0.0, 30.0, 135.0, 250.0]:
		for has_fire in [false, true]:
			clear_land()
			for id in land.state.builds.keys():
				land.state.builds.erase(id)
			var log := put(Plot.anywhere("log_bench", Vector2(23.0, 5.5), angle))
			if has_fire:
				on_tile("campfire", Vector2i(Vector2(23.0, 5.5) + Vector2(1.0, 1.5).rotated(deg_to_rad(angle))))
			var arrows := SideMarks.arrows_for(land.state.builds[log], land.state)
			for side in [-1.0, 1.0]:
				land.stand(SAM, Vector2(23.0, 5.5) + Vector2.UP.rotated(deg_to_rad(angle)) * side * 1.2)
				land.request(SAM, "sit", {"id": log, "place": 0})
				var seat := Plot.seat(land.state.builds[log], 0, land.state.people[SAM].seat.is_turned)
				var way := Vector2.from_angle(seat.facing)
				t.ok(arrows.any(func(arrow): return arrow.way.is_equal_approx(way)), "an arrow shows how Sam sits at %d, fire %s, from %d" % [angle, has_fire, side])
				land.request(SAM, "get_up", {})
			t.eq(arrows.size(), 2 if has_fire else 4, "one way with a fire, both without")


func test_anything_goes_on_a_path(t):
	begin()
	give(SAM, {"wood": 30, "gravel": 9, "sticks": 9})
	var path := on_tile("gravel_path")
	on_tile("gravel_path", HERE + Vector2i.RIGHT)
	t.eq(land.request(SAM, "place", {"what": "shelves", "cell": HERE, "turn": 0}), "", "")
	t.ok(land.state.builds.has(path), "the path's still there")
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": HERE, "turn": 0}), Homestead.NOT_CLEAR, "")
	t.eq(land.request(SAM, "place", {"what": "stone_path", "cell": HERE, "turn": 0}), Homestead.NOT_CLEAR, "one path each")
	on_tile("crate", HERE + Vector2i(0, 2))
	t.eq(land.request(SAM, "place", {"what": "gravel_path", "cell": HERE + Vector2i(0, 2), "turn": 0}), "", "and under what's there")


func lay(what: String, at: Vector2, angle := 0, who := SAM) -> String:
	return land.request(who, "place", {"what": what, "cell": Vector2i.ZERO, "turn": 0, "at": at, "angle": angle})


func test_anywhere_at_any_angle(t):
	begin()
	give(SAM, {"wood": 60})
	t.eq(lay("bench", Vector2(25.3, 6.2), 30), "", "")
	var build: Dictionary = land.state.builds.values()[-1]
	t.eq([build.at, build.angle, build.cell, build.turn], [Vector2(25.3, 6.2), 30, Vector2i(25, 6), 0], "")
	t.eq(lay("log_bench", Vector2(25.5, 6.3), 90), Homestead.NOT_CLEAR, "not through each other")
	t.eq(lay("log_bench", Vector2(25.0, 7.1), 30), "", "but as close as they'll go")
	t.eq(lay("stump", Vector2(22.6, 4.6)), Homestead.SOMEONE_THERE, "")
	t.eq(lay("stump", Vector2(23.0, 0.1)), Homestead.NOT_CLEAR, "not hanging over the edge")
	for bad in [lay("crate", Vector2(24, 4)), lay("bench", Vector2(24, 4), 360), lay("bench", Vector2(INF, 4)), lay("bench", Vector2(NAN, 4)), lay("bench", Vector2(1e12, 4))]:
		t.eq(bad, Homestead.NONSENSE, "")
	land.state.walls[Edges.between(Vector2i(23, 7), Vector2i(24, 7))] = {"what": "timber_wall"}
	t.eq(lay("log_bench", Vector2(23.9, 7.5), 0), Homestead.NOT_CLEAR, "")


func test_moving_it_off_the_grid_and_back(t):
	begin()
	var id := on_tile("bench")
	t.eq(land.request(SAM, "move", {"id": id, "cell": HERE, "turn": 0, "at": Vector2(24.2, 6.1), "angle": 45}), "", "")
	t.eq(land.state.builds[id].angle, 45, "")
	t.eq(land.request(SAM, "move", {"id": id, "cell": HERE, "turn": 1}), "", "")
	t.eq([land.state.builds[id].has("at"), land.state.builds[id].turn], [false, 1], "")


func test_walking_round_it(t):
	begin()
	put(Plot.anywhere("bench", Vector2(24.0, 5.0), 30))
	var blocked := Plot.blocked(land.state)
	var slid := 0
	for way in 24:
		var direction := Vector2.from_angle(way * TAU / 24.0)
		for off in [-0.6, 0.0, 0.5]:
			var spot: Vector2 = Vector2(24.0, 5.0) - direction * 2.0 + direction.orthogonal() * off
			var began := spot
			for i in 120:
				spot = Walking.step(spot, direction, 1.0 / 60.0, blocked)
				t.ok(Walking.is_free(spot, blocked), "in the bench at %s" % spot)
			slid += int((spot - began).length() > 2.5)
	t.ok(slid > 36, "most get round it: %d" % slid)
	# Drivers go from tile to tile.
	var path: Array = Plot.way(Vector2i(24, 2), {Vector2i(24, 8): true}, blocked)
	var last := Vector2i(24, 2)
	for cell: Vector2i in path:
		for part in 11:
			t.ok(Walking.is_free(Vector2(last).lerp(Vector2(cell), part / 10.0) + Vector2.ONE * 0.5, blocked) or Plot.box_of(land.state.builds.values()[0]).far_from(Vector2(last).lerp(Vector2(cell), part / 10.0) + Vector2.ONE * 0.5) > 0.15, "through the bench")
		last = cell


func test_planning_one(t):
	begin()
	var args := {"what": "log_bench", "cell": HERE, "turn": 0, "at": Vector2(24.2, 6.1), "angle": 15}
	t.eq(land.request(SAM, "want", args), "", "")
	var id: int = land.state.wanted.keys()[0]
	t.eq(land.state.wanted[id].angle, 15, "")
	t.ok(Carpentry._is_a_want(land.state.wanted[id]), "it's kept in a save")
	t.eq(land.request(JO, "want", args), Homestead.NOT_CLEAR, "")
	give(SAM, {"wood": 5})
	land.stand(SAM, Vector2(23.0, 5.0))
	t.eq(land.request(SAM, "start", {"id": id}), "", "")
	t.eq([land.state.wanted.size(), land.state.builds.values()[-1].at], [0, Vector2(24.2, 6.1)], "")


func test_spinning_catches(t):
	var got := {}
	var last := Hands.spun(0, 0.0)
	for i in range(0, 3600):
		var angle := Hands.spun(0, i / 10.0)
		got[angle] = got.get(angle, 0) + 1
		t.ok(angle >= last and angle - last <= 5, "a step at a time")
		last = angle
	t.eq(range(0, 360, 5).filter(func(angle): return not got.has(angle)), [], "every one can be had")
	t.ok(got[45] > got[40] * 2.5 and got[90] > got[85] * 2.5, "it holds on at 45 and 90")
	for from in [0, 5, 40, 45, 130, 355]:
		t.eq(Hands.spun(from, 0.0), from, "it starts where it was")


func test_doors(t):
	begin()
	give(SAM, {"planks": 9})
	var cell := Vector2i(23, 4)
	var at := Edges.between(cell, cell + Vector2i.RIGHT)
	land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
	t.eq(land.request(SAM, "plan_these", {"what": "door", "places": [at], "way": 3}), "", "")
	t.eq(land.request(SAM, "plan_these", {"what": "door", "places": [at], "way": 3}), Carpentry.ALREADY, "")
	t.eq(land.request(SAM, "plan_these", {"what": "door", "places": [at], "way": 2}), "", "it can be turned round")
	for bad in [4, -1, "in"]:
		t.eq(land.request(SAM, "plan_these", {"what": "door", "places": [at], "way": bad}), Homestead.NONSENSE, "")
	t.eq(land.carpentry.build(SAM, at), "", "")
	t.eq(land.state.walls[at].way, 2, "")
	t.eq(land.request(JO, "door", {"at": at, "is_open": true}), "", "")
	t.eq(land.state.walls[at].is_open, true, "")
	t.ok(Carpentry.is_sound(land.state), "it's fine in a save")
	t.eq(land.request(JO, "door", {"at": at, "is_open": false}), "", "")
	t.eq(land.state.walls[at].is_open, false, "")
	land.stand(JO, Vector2(35, 20))
	t.eq(land.request(JO, "door", {"at": at, "is_open": true}), Homestead.TOO_FAR, "")
	t.eq(land.request(SAM, "door", {"at": at + Vector2i(2, 0), "is_open": true}), Homestead.GONE, "")


func test_double_doors(t):
	begin()
	give(SAM, {"planks": 12})
	var edges: Array = range(4).map(func(i): return Edges.between(Vector2i(22 + i, 4), Vector2i(22 + i, 5)))
	var is_door := func(count): return func(edge): return edge in edges.slice(0, count)
	t.eq(edges.map(func(edge): return Pieces.other_door(edge, is_door.call(4))), [edges[1], edges[0], edges[3], edges[2]], "two and two")
	t.eq(Pieces.other_door(edges[2], is_door.call(3)), null, "the third's on its own")
	for i in 3:
		land.state.floors[Vector2i(22 + i, 5)] = {"what": "timber_floor", "drew": SAM, "built": SAM}
	for i in 2:
		t.eq(land.request(SAM, "plan_these", {"what": "door", "places": [edges[i]], "way": i * 3}), "", "")
		land._time += 1.0
		t.eq(land.carpentry.build(SAM, edges[i]), "", "")
	t.eq([land.state.walls[edges[0]].way & 1, land.state.walls[edges[1]].way & 1], [1, 1], "both go the way of the last one")
	t.eq(land.request(JO, "door", {"at": edges[1], "is_open": true}), "", "")
	t.eq(edges.slice(0, 2).map(func(edge): return land.state.walls[edge].is_open), [true, true], "one click opens both")
	t.eq(edges.slice(0, 2).map(func(edge): return PieceLook.door_joins(edge, func(at): return land.state.walls.get(at, {}).get("what", ""))), [2, 1], "")
	t.ok(Carpentry.is_sound(land.state), "")
	for along in [0, 1]:
		var pair := [Edges.between(Vector2i(10, 10), Vector2i(10, 11)), Edges.between(Vector2i(11, 10), Vector2i(11, 11))] if along == 0 else [Edges.between(Vector2i(10, 10), Vector2i(11, 10)), Edges.between(Vector2i(10, 11), Vector2i(11, 11))]
		var hangs := pair.map(func(edge): return PieceLook.hang(edge, 0, PieceLook.door_joins(edge, func(at): return "door" if at in pair else "")))
		var middle := (Edges.middle(pair[0]) + Edges.middle(pair[1])) / 2.0
		t.ok(hangs.all(func(hang): return Vector2(hang.at.x, hang.at.z).distance_to(middle) > 0.85), "hinges on the outside")
		var ends := hangs.map(func(hang): return hang.at + Vector3.RIGHT.rotated(Vector3.UP, hang.turn + hang.opens))
		t.ok(signf(ends[0].z - middle.y) == signf(ends[1].z - middle.y) if along == 0 else signf(ends[0].x - middle.x) == signf(ends[1].x - middle.x), "both the same way")
