extends "res://tests/helper.gd"

# Radios on tabletops and window ledges, on the host: putting them there, the table still working, carrying them when the
# table moves, handing them over when the table or window goes, and old saves.

const TABLE := Vector2i(22, 6)
# The serving window, a timber window and a timber glass window, side by side along one wall.
const W := Vector2i(47, 18)
const W2 := Vector2i(49, 18)
const W3 := Vector2i(51, 18)

# The picnic table, finished, with its middle at (23, 7).
var T := 0


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 4.5))
	T = put_build("picnic_table", TABLE)


func put_build(what: String, cell: Vector2i, left := 0) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": left}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build})
	return id


# Sets down a radio from slot 0, with one put there first if it's empty.
func sd(args: Dictionary) -> String:
	if land.state.people[SAM].bar[0] == null:
		give(SAM, {"wireless": 1})
	return land.request(SAM, "set_down", {"slot": 0, "cell": Vector2i(23, 7), "turn": 0}.merged(args, true))


# A radio set down on T, or 0.
func on_t(at: Vector2, angle := 0) -> int:
	return land.state.next_id - 1 if sd({"on": T, "at": at, "angle": angle}) == "" else 0


func on_ledge(edge: Vector2i) -> int:
	return land.state.next_id - 1 if sd({"cell": Edges.sides(edge)[1], "ledge": edge, "at": Edges.middle(edge), "angle": 0}) == "" else 0


func tune(id: int, who := SAM) -> String:
	return land.request(who, "tune", {"id": id, "is_on": true, "station": "jazz", "volume": 3})


# The hotbar and the backpack both full.
func full_hands() -> void:
	land.set_person(SAM, {"bar": range(Things.BAR).map(func(_i): return {"item": "flowers", "count": Things.STACK})})
	fill_pack(SAM)


# Floors from (23, 8) to (25, 9), with the serving window, a timber window and a timber glass window between the rows.
func windows() -> void:
	for x in range(23, 26):
		for y in [8, 9]:
			piece(Edges.of_cell(Vector2i(x, y)), "timber_floor")
	piece(W, "serving_window")
	piece(W2, "timber_window")
	piece(W3, "timber_glass_window")


func piece(at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


func test_the_rules(t):
	t.eq(Tops.ledge_angles(Vector2i(47, 18)), [0, 180] as Array[int], "a wall along x")
	t.eq(Tops.ledge_angles(Vector2i(48, 17)), [90, 270] as Array[int], "a wall along y")
	var on_ledge_now := Tops.riding("wireless", {"ledge": Vector2i(47, 18)}, 350)
	t.eq([on_ledge_now.at, on_ledge_now.angle, on_ledge_now.ledge, on_ledge_now.cell], [Vector2(23.5, 9.0), 0, Vector2i(47, 18), Vector2i(23, 9)], "350 is nearest 0")
	var on_top := Tops.riding("wireless", {"on": 4, "at": Vector2(3.2, 4.7)}, 100)
	t.eq([on_top.on, on_top.at, on_top.angle, on_top.turn, on_top.has("ledge")], [4, Vector2(3.2, 4.7), 100, 1, false], "")
	t.ok(Tops.rides({"what": "wireless", "on": 3}) and Tops.rides({"what": "wireless", "ledge": Vector2i(1, 2)}) and not Tops.rides({"what": "wireless", "at": Vector2.ONE}), "")
	var crate := {"what": "crate", "cell": Vector2i(26, 5), "turn": 0}
	var top := Tops.top_box(crate)
	t.eq([top.middle, top.half, top.angle], [Vector2(26.5, 5.5), Vector2(0.46, 0.46), 0.0], "")
	var state := {"builds": {1: {"what": "counter", "cell": Vector2i(2, 2), "turn": 0, "left": 0}}, "walls": {Vector2i(47, 18): {"what": "serving_window"}}}
	t.near(Tops.high_of(state, {"on": 1}), 1.06, "")
	t.near(Tops.high_of(state, {"ledge": Vector2i(47, 18)}), 1.05, "")
	t.near(Tops.high_of(state, {"on": 2}), 0.0, "its table has gone")
	t.near(Tops.high_of(state, {"ledge": Vector2i(49, 18)}), 0.0, "")
	t.near(Tops.high_of(state, {}), 0.0, "on the ground")


func test_set_down_on_a_table(t):
	begin()
	t.eq(sd({"on": T, "at": Vector2(23.5, 7.0), "angle": 30}), "", "")
	var r: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([r.on, r.at, r.angle, r.left], [T, Vector2(23.5, 7.0), 30, 0], "remembers its table and where it sits")
	t.eq(sd({"on": T, "at": Vector2(22.5, 7.0), "angle": 0}), "", "a second fits beside it")
	t.eq(sd({"on": T, "at": Vector2(23.0, 7.0), "angle": 0}), Homestead.NOT_CLEAR, "overlapping")
	t.eq(sd({"on": T, "at": Vector2(23.8, 7.0), "angle": 0}), Tops.OVER_EDGE, "")
	var bench := put_build("bench", Vector2i(26, 8))
	t.eq(sd({"on": bench, "at": Vector2(26.5, 8.5), "angle": 0}), Homestead.NONSENSE, "a bench is no top")
	var half_built := put_build("picnic_table", Vector2i(26, 10), 1)
	t.eq(sd({"on": half_built, "at": Vector2(27.0, 11.0), "angle": 0}), Homestead.FINISH_IT, "")
	t.eq(sd({"on": 999, "at": Vector2(23.5, 7.0), "angle": 0}), Homestead.GONE, "")
	t.eq(land.request(SAM, "want", {"what": "picnic_table", "cell": Vector2i(19, 9), "turn": 0}), "", "")
	var planned: int = land.state.next_id - 1
	t.eq(sd({"on": planned, "at": Vector2(20.0, 10.0), "angle": 0}), Homestead.GONE, "a plan of a table is no table")
	t.eq(sd({"on": T}), Homestead.NONSENSE, "no at")
	t.eq(sd({"on": "7", "at": Vector2(22.5, 7.0), "angle": 0}), Homestead.NONSENSE, "")
	t.eq(sd({"on": T, "ledge": W, "at": Vector2(22.5, 7.0), "angle": 0}), Homestead.NONSENSE, "both")
	t.eq(bar_count(SAM, "wireless"), 1, "still in hand")
	t.eq(land.request(SAM, "want", {"what": "wireless", "cell": Vector2i(22, 7), "turn": 0, "on": T, "at": Vector2(22.5, 7.0), "angle": 0}), Homestead.NONSENSE, "never a plan on a top")
	t.eq(land.state.wanted.keys(), [planned], "")
	t.eq(land.request(SAM, "place", {"what": "counter", "cell": Vector2i(22, 7), "turn": 0, "on": T, "at": Vector2(22.5, 7.0), "angle": 0}), Homestead.NONSENSE, "only a radio rides")
	# From the build menu: it goes up like any build.
	var second := put_build("picnic_table", Vector2i(18, 6))
	give(SAM, {"planks": 4, "glass": 1})
	t.eq(land.request(SAM, "place", {"what": "wireless", "cell": Vector2i(19, 7), "turn": 0, "on": second, "at": Vector2(19.0, 7.0), "angle": 0}), "", "")
	var built: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([built.on, built.left, bar_count(SAM, "planks"), bar_count(SAM, "glass")], [second, Things.BUILDS.wireless.hits, 0, 0], "")
	land.stand(SAM, Vector2(19.0, 5.5))
	land._time += 1.0
	t.eq(land.request(SAM, "hammer", {"id": land.state.next_id - 1}), "", "hammered on the table")
	t.eq(land.state.builds[land.state.next_id - 1].left, Things.BUILDS.wireless.hits - 1, "")


func test_the_table_still_works(t):
	begin()
	var radio := on_t(Vector2(23.5, 7.0))
	t.ok(radio != 0, "")
	land.stand(SAM, Vector2(23.0, 5.5))
	t.eq(land.request(SAM, "sit", {"id": T, "place": 0}), "", "people still sit at it")
	t.ok(not land.in_the_way().boxes.has(radio), "a rider is never in anyone's way")
	t.ok(land.in_the_way().boxes.has(T), "the table still is")
	land.request(SAM, "get_up", {})
	var crate := put_build("crate", Vector2i(26, 5))
	land.stand(SAM, Vector2(25.5, 5.5))
	t.eq(sd({"cell": Vector2i(26, 5), "on": crate, "at": Vector2(26.5, 5.5), "angle": 0}), "", "")
	var crate_radio: int = land.state.next_id - 1
	give(SAM, {"wood": 5})
	t.eq(land.request(SAM, "store", {"id": crate, "slot": 0, "many": 5}), "", "the crate still stores")
	t.eq(land.request(SAM, "take_down", {"id": crate}), Homestead.NOT_EMPTY, "")
	t.eq(land.state.builds[crate_radio].on, crate, "the radio stays")
	t.eq(tune(crate_radio), "", "tuned on the crate")


func test_moving_the_table_carries_its_radios(t):
	begin()
	var r1 := on_t(Vector2(23.5, 7.0), 30)
	var r2 := on_t(Vector2(22.5, 7.0), 350)
	t.eq(land.request(SAM, "move", {"id": T, "cell": Vector2i(22, 10), "turn": 1}), "", "")
	t.ok(land.state.builds[r1].at.is_equal_approx(Vector2(23.0, 11.5)), "the offset turned with it: %s" % land.state.builds[r1].at)
	t.eq([land.state.builds[r1].angle, land.state.builds[r2].angle], [120, 80], "turned with it, wrapping past 360")
	t.eq([land.state.builds[r1].turn, land.state.builds[r1].on], [1, T], "")
	t.eq(land.request(SAM, "move", {"id": T, "cell": Vector2i(22, 10), "turn": 0, "at": Vector2(23.0, 11.0), "angle": 45}), "", "")
	t.eq([land.state.builds[r1].angle, land.state.builds[r2].angle], [75, 35], "")
	for id in [r1, r2]:
		t.ok(Tops.top_box(land.state.builds[T]).far_from(land.state.builds[id].at) < 0.001, "still on the top")
	t.eq(land.request(SAM, "move", {"id": r1, "cell": Vector2i(27, 8), "turn": 0}), "", "picked up off the table, it goes anywhere")
	t.ok(not land.state.builds[r1].has("on") and not land.state.builds[r1].has("at"), "")
	t.eq(land.request(SAM, "move", {"id": r1, "cell": Vector2i(22, 10), "turn": 0, "on": T, "at": Vector2(23.35, 11.35), "angle": 45}), "", "and back onto it")
	t.eq(land.request(SAM, "move", {"id": r1, "cell": Vector2i(22, 10), "turn": 0, "on": T, "at": Vector2(23.4, 11.4), "angle": 45}), "", "shifted along its own table")
	t.eq(land.request(SAM, "take_down", {"id": r2}), "", "taking down the radio itself works as now")
	t.eq([bar_count(SAM, "wireless"), land.state.builds.has(T)], [1, true], "")


func test_taking_the_table_down_gives_its_radios(t):
	begin()
	var r1 := on_t(Vector2(22.4, 7.0))
	var r2 := on_t(Vector2(23.0, 7.0))
	give(SAM, {"planks": 4, "glass": 1})
	t.eq(land.request(SAM, "place", {"what": "wireless", "cell": Vector2i(23, 7), "turn": 0, "on": T, "at": Vector2(23.6, 7.0), "angle": 0}), "", "")
	var r3: int = land.state.next_id - 1
	t.eq(land.state.builds[r3].left, 2, "half built")
	land.take_changes()
	t.eq(land.request(SAM, "take_down", {"id": T}), "", "")
	t.eq([bar_count(SAM, "wireless"), bar_count(SAM, "wood"), bar_count(SAM, "planks"), bar_count(SAM, "glass")], [3, 6, 0, 0], "a radio each, half built or not")
	t.ok([T, r1, r2, r3].all(func(id): return not land.state.builds.has(id)), "")
	var news := land.take_changes().filter(func(one): return one.do == "removed")
	t.eq(news.size(), 1, "one removed, for the table")
	t.eq([news[0].what, news[0].gives.keys(), news[0].gives.wireless], ["picnic_table", ["wireless", "wood"], 3], "the radios first")
	# Again, with a full hotbar and no storage.
	begin()
	r1 = on_t(Vector2(22.4, 7.0))
	r2 = on_t(Vector2(23.0, 7.0))
	full_hands()
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	t.eq(land.request(SAM, "take_down", {"id": T}), Homestead.NO_ROOM_YET, "no crate to put things in yet")
	t.ok([T, r1, r2].all(func(id): return land.state.builds.has(id)), "nothing changed")
	t.eq(land.state.people[SAM].bar, bar, "")


func test_ledges(t):
	begin()
	windows()
	t.eq(land.request(SAM, "want", {"what": "counter", "cell": Vector2i(24, 9), "turn": 0}), "", "a counter planned beside the timber window")
	t.eq(sd({"cell": Vector2i(24, 9), "ledge": W2, "at": Vector2(24.2, 9.1), "angle": 170}), "", "")
	var r_id: int = land.state.next_id - 1
	var r: Dictionary = land.state.builds[r_id]
	t.eq([r.ledge, r.at, r.angle, r.cell, r.left], [W2, Vector2(24.5, 9.0), 180, Vector2i(24, 9), 0], "centred on the piece, facing in or out")
	t.eq(land.state.wanted.size(), 1, "the plan stays")
	t.eq(sd({"cell": Vector2i(24, 9), "ledge": W2, "at": Vector2(24.5, 9.0), "angle": 0}), Homestead.NOT_CLEAR, "one to a piece")
	t.eq(land.request(SAM, "move", {"id": r_id, "cell": Vector2i(23, 9), "turn": 0, "ledge": W, "at": Vector2(23.5, 9.0), "angle": 0}), "", "along to the next piece")
	t.eq([land.state.builds[r_id].ledge, land.state.builds[r_id].at], [W, Vector2(23.5, 9.0)], "")
	t.eq(land.request(SAM, "move", {"id": r_id, "cell": Vector2i(24, 9), "turn": 0, "ledge": W2, "at": Vector2(24.5, 9.0), "angle": 0}), "", "and back, past the plan")
	t.eq(land.state.wanted.size(), 1, "")
	t.eq(sd({"cell": Vector2i(23, 9), "ledge": W, "at": Vector2(23.5, 9.0), "angle": 0}), "", "the next piece takes one")
	var r2: int = land.state.next_id - 1
	t.eq(sd({"cell": Vector2i(25, 9), "ledge": W3, "at": Vector2(25.5, 9.0), "angle": 0}), Tops.NO_LEDGE, "glass has no gap")
	piece(Vector2i(52, 17), "timber_wall")
	t.eq(sd({"cell": Vector2i(25, 8), "ledge": Vector2i(52, 17), "at": Vector2(26.0, 8.5), "angle": 0}), Tops.NO_LEDGE, "")
	t.eq(sd({"cell": Vector2i(25, 10), "ledge": Vector2i(51, 20), "at": Vector2(25.5, 10.0), "angle": 0}), Tops.NO_LEDGE, "nothing there")
	t.eq(sd({"cell": Vector2i(25, 10), "ledge": Vector2i(51, 19), "at": Vector2(25.5, 10.0), "angle": 0}), Homestead.NONSENSE, "a tile isn't an edge")
	t.eq(Tops.riding("wireless", {"ledge": Vector2i(48, 17)}, 100).angle, 90, "a wall along y")
	land.stand(SAM, Vector2(23.5, 9.6))
	land.stand(JO, Vector2(23.5, 8.4))
	t.eq([tune(r2, SAM), tune(r2, JO)], ["", ""], "tuned from either side")
	t.ok(not land.in_the_way().boxes.has(r2), "")
	for name in [SAM, JO]:
		land.stand(name, Vector2(22.5, 4.5))
	give(SAM, {"planks": 4})
	t.eq(land.request(SAM, "place", {"what": "counter", "cell": Vector2i(23, 9), "turn": 0}), "", "the overhang is in nobody's way")
	var counter: int = land.state.next_id - 1
	t.ok(Dishes.has_open_front(land.state, land.state.builds[counter]), "food still goes out through it")
	# Soil never goes from under a radio on a ledge.
	land.change({"do": "soil", "cell": Vector2i(23, 9), "soil": {"what": "dug"}})
	land.change({"do": "build", "id": r2, "build": land.state.builds[r2].duplicate()})
	t.ok(land.state.soil.has(Vector2i(23, 9)), "")


func test_swapping_or_taking_the_window(t):
	begin()
	windows()
	var r := on_ledge(W)
	var r2 := on_ledge(W2)
	t.ok(r != 0 and r2 != 0, "")
	land.stand(SAM, Vector2(24.5, 10.5))
	land.change({"do": "plans", "what": "timber_wall", "by": SAM, "list": [W]})
	give(SAM, {"planks": 2})
	land._time += 1.0
	t.eq(land.request(SAM, "build_piece", {"at": W}), "", "")
	t.eq([bar_count(SAM, "wireless"), land.state.builds.has(r), land.state.walls[W].what], [1, false, "timber_wall"], "the radio comes to whoever swapped it")
	land.change({"do": "plans", "what": "stone_window", "by": SAM, "list": [W2]})
	give(SAM, {"bricks": 2})
	land._time += 1.0
	t.eq(land.request(SAM, "build_piece", {"at": W2}), "", "")
	t.eq([land.state.builds[r2].ledge, bar_count(SAM, "wireless"), land.state.walls[W2].what], [W2, 1, "stone_window"], "the same ledge height keeps it")
	land.change({"do": "plans", "what": "timber_glass_window", "by": SAM, "list": [W2]})
	give(SAM, {"planks": 2, "glass": 1})
	land._time += 1.0
	t.eq(land.request(SAM, "build_piece", {"at": W2}), "", "")
	t.eq([bar_count(SAM, "wireless"), land.state.builds.has(r2)], [2, false], "glass has no ledge, so it's handed over")
	# A serving window swapped for a timber window hands it over too: the ledge isn't as high.
	piece(W3, "serving_window")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.stand(SAM, Vector2(22.5, 4.5))
	var r3 := on_ledge(W3)
	land.stand(SAM, Vector2(24.5, 10.5))
	land.change({"do": "plans", "what": "timber_window", "by": SAM, "list": [W3]})
	give(SAM, {"planks": 2})
	land._time += 1.0
	t.eq(land.request(SAM, "build_piece", {"at": W3}), "", "")
	t.eq([bar_count(SAM, "wireless"), land.state.builds.has(r3)], [1, false], "")
	# Taking the window down.
	land.stand(SAM, Vector2(22.5, 4.5))
	var r4 := on_ledge(W3)
	land.stand(SAM, Vector2(24.5, 10.5))
	full_hands()
	t.eq(land.request(SAM, "take_piece", {"at": W3}), Homestead.NO_ROOM_YET, "no crate to put things in yet")
	t.ok(land.state.walls.has(W3) and land.state.builds.has(r4), "nothing changed")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.take_changes()
	t.eq(land.request(SAM, "take_piece", {"at": W3}), "", "")
	t.eq([bar_count(SAM, "wireless"), bar_count(SAM, "planks"), land.state.builds.has(r4)], [1, 2, false], "the radio, then the window's planks")
	var news := land.take_changes().filter(func(one): return one.do == "piece_removed")
	t.eq(news[0].gives.keys(), ["wireless", "planks"], "")


func test_old_saves(t):
	begin()
	windows()
	var on_table := on_t(Vector2(23.5, 7.0))
	var on_window := on_ledge(W)
	var on_w2 := on_ledge(W2)
	var ground: int = land.state.next_id
	land.change({"do": "build", "id": ground, "build": {"what": "wireless", "cell": Vector2i(28, 12), "turn": 0, "left": 0}.merged(RadioDial.fields({}))})
	var bench := put_build("bench", Vector2i(28, 14))
	var saved := land.saved()
	var builds: Dictionary = saved.state.builds
	var odd := func(id: int, fields: Dictionary) -> void:
		builds[id] = {"what": "wireless", "cell": Vector2i(30, 3), "turn": 0, "left": 0, "at": Vector2(30.5, 3.5), "angle": 0}.merged(fields)
	odd.call(100, {"on": 999})
	odd.call(101, {"on": "7"})
	odd.call(102, {"on": bench})
	odd.call(103, {"ledge": "W"})
	odd.call(104, {"ledge": Vector2i(53, 18)})
	odd.call(105, {"on": on_table})
	# No at, so it can't be anywhere but the ground.
	builds[106] = {"what": "wireless", "cell": Vector2i(30, 5), "turn": 0, "left": 0, "on": T}
	# A table and a ledge both: it keeps its table.
	saved.state.walls[W3] = {"what": "timber_window", "drew": SAM, "built": SAM}
	odd.call(107, {"on": T, "ledge": W3})
	# A ledge holds one, the first.
	odd.call(108, {"ledge": W})
	odd.call(109, {"ledge": W3})
	builds[bench].on = T
	builds[bench].ledge = W
	# Since saved, the timber window was walled in.
	saved.state.walls[W2] = {"what": "timber_wall", "drew": SAM, "built": SAM}
	saved.state.wanted[200] = {"what": "wireless", "cell": Vector2i(22, 7), "turn": 0, "by": SAM, "on": T, "at": Vector2(22.5, 7.0), "angle": 0}
	saved.state.wanted[201] = {"what": "wireless", "cell": Vector2i(30, 8), "turn": 0, "by": SAM}
	var back := Homestead.new(saved.state, saved.today)
	var now: Dictionary = back.state.builds
	t.ok(not Tops.rides(now[ground]) and now[ground].cell == Vector2i(28, 12), "a radio on the ground stays there")
	for id in [100, 101, 102, 103, 104, 105, 106, on_w2, bench]:
		t.ok(not Tops.rides(now[id]), "%d is on the ground now" % id)
	t.eq([now[on_table].on, now[on_window].ledge], [T, W], "the rest keep theirs")
	t.eq([now[107].get("on"), now[107].has("ledge")], [T, false], "a table and a ledge: the table")
	t.eq([now[108].has("ledge"), now[109].get("ledge")], [false, W3], "W was taken; W3 is free, since 107 let it go")
	t.eq(back.state.wanted.keys(), [201], "a planned radio on a top is dropped")


# A room with one window and nobody's hands free: the window comes out so they can get out, and its radio is left on the floor
# inside rather than lost.
func test_shut_in_with_full_hands(t):
	begin()
	var inside := Vector2i(30, 20)
	piece(Edges.of_cell(inside), "timber_floor")
	var window := Edges.between(inside + Vector2i.UP, inside)
	for edge in Edges.around(inside):
		piece(edge, "timber_window" if edge == window else "timber_wall")
	land.stand(SAM, Vector2(30.5, 20.5))
	var radio := on_ledge(window)
	t.ok(radio != 0, "")
	t.eq(land.request(SAM, "tune", {"id": radio, "is_on": true, "station": "country", "volume": 8}), "", "")
	full_hands()
	land.take_changes()
	t.eq(land.request(SAM, "take_piece", {"at": window}), "", "")
	t.ok(not land.state.walls.has(window), "out they get")
	var now: Dictionary = land.state.builds.get(radio, {})
	t.eq([now.get("at"), now.has("ledge"), now.get("station"), now.get("volume"), now.get("cell")], [Vector2(30.5, 20.4), false, "country", 8, inside], "on the floor just inside, still tuned")
	t.eq(bar_count(SAM, "wireless"), 0, "")
	var news := land.take_changes().filter(func(one): return one.do == "placed")
	t.eq(news.map(func(one): return one.id), [radio], "")


func test_digging_beside_a_ledge(t):
	begin()
	var inside := Vector2i(30, 20)
	piece(Edges.of_cell(inside), "timber_floor")
	var window := Edges.between(inside, inside + Vector2i.DOWN)
	piece(window, "timber_window")
	land.stand(SAM, Vector2(30.5, 22.0))
	var radio := on_ledge(window)
	t.ok(radio != 0, "")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	give(SAM, {Things.HOE: 1})
	land._time += 1.0
	t.eq(land.request(SAM, "tend", {"cell": inside + Vector2i.DOWN, "slot": 0}), "", "it only hangs over the ground")
	t.ok(land.state.soil.has(inside + Vector2i.DOWN) and land.state.builds.has(radio), "")


func test_the_kitchen_still_works(t):
	var kitchen = load("res://tests/kitchen_land.gd").new()
	kitchen.kitchen()
	var on := func(table: int, at: Vector2) -> void:
		kitchen.land.change({"do": "build", "id": kitchen.land.state.next_id, "build": Tops.riding("wireless", {"on": table, "at": at}, 0).merged({"left": 0}).merged(RadioDial.fields({}))})
	on.call(kitchen.table, Vector2(21.5, 9.5))
	on.call(kitchen.counter, Vector2(23.5, 8.5))
	t.eq(kitchen.land.request(SAM, "prep", {"id": kitchen.table, "dish": "garden_salad"}), "", "the cook still preps")
	kitchen.land.state.people[SAM].plates = Plates.of(["garden_salad"])
	kitchen.land.traffic.add_hungry(["garden_salad"])
	kitchen.drive(60.0)
	kitchen.land._spots[SAM] = Dishes.behind(kitchen.land.state, kitchen.land.state.builds[kitchen.counter])
	t.eq(kitchen.land.request(SAM, "serve", {"id": kitchen.counter}), "", "staff still serve")
