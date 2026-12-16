extends "res://tests/helper.gd"

# Drawing buildings, putting them up together, and taking them down. Sam stands at 22.5, 4.5 and Jo at 21, 4.5.

const CELL := Vector2i(23, 5)

var here := Edges.of_cell(CELL)
# The side of that tile furthest from Sam.
var wall := Edges.between(CELL, CELL + Vector2i.RIGHT)


func begin(names := [SAM, JO]) -> void:
	start(names)
	clear_land()
	for name in names:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
	land.take_changes()


func draw(what: String, from: Vector2i, to := from, is_area := false, name := SAM) -> String:
	return land.request(name, "plan", {"what": what, "from": from, "to": to, "is_area": is_area})


func hit(at: Vector2i, name := SAM) -> String:
	land._time += 1.0
	return land.request(name, "build_piece", {"at": at})


func take(at: Vector2i, name := SAM) -> String:
	return land.request(name, "take_piece", {"at": at})


func raise(what: String, at: Vector2i) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# Hands full: the hotbar and the backpack.
func fill_bar(name: String) -> void:
	land.set_person(name, {"bar": range(Things.BAR).map(func(_i): return {"item": "flowers", "count": Things.STACK})})
	fill_pack(name)


func test_planning_is_free(t):
	begin()
	t.eq(draw("timber_floor", here), "", "with nothing at all")
	t.eq(land.state.plans, {here: {"what": "timber_floor", "by": SAM}}, "")
	t.eq(draw("timber_floor", here), Carpentry.ALREADY, "")
	grow(CELL, "gum")
	t.eq(draw("stone_floor", here), "", "over a tree, and over another plan")
	t.eq(hit(here, JO), Homestead.CLEAR_IT, "the tree has to go first")
	grow(CELL, "")
	t.eq(hit(here, JO), "Needs 1 more brick.", "")
	give(JO, {"bricks": 1})
	t.eq(hit(here, JO), "", "anyone can build it")
	t.eq([land.state.floors, land.state.plans], [{CELL: {"what": "stone_floor", "drew": SAM, "built": JO}}, {}], "")


func test_two_people_hit_one_plan(t):
	begin()
	draw("timber_floor", here)
	give(SAM, {"planks": 1})
	give(JO, {"planks": 1})
	land._time += 1.0
	t.eq([land.request(SAM, "build_piece", {"at": here}), land.request(JO, "build_piece", {"at": here})], ["", ""], "")
	t.eq([bar_count(SAM, "planks"), bar_count(JO, "planks"), land.state.floors.size()], [0, 1, 1], "paid for once")


func test_floor_first(t):
	begin()
	give(SAM, {"planks": 20})
	draw("timber_wall", wall)
	t.eq(hit(wall), Carpentry.FLOOR_FIRST, "")
	draw("timber_floor", here)
	t.eq(hit(wall), "", "")
	t.eq([land.state.floors.size(), land.state.walls.size()], [1, 0], "so that's what went up")
	t.eq([hit(wall), land.state.walls.size(), bar_count(SAM, "planks")], ["", 1, 17], "and then the wall")


func test_a_door_over_a_wall_gives_the_wall_back(t):
	begin()
	raise("timber_floor", here)
	raise("stone_wall", wall)
	give(SAM, {"planks": 3})
	t.eq(draw("door", wall), "", "")
	t.eq(land.state.walls[wall].what, "stone_wall", "still there for now")
	t.eq(hit(wall), "", "")
	t.eq([land.state.walls[wall].what, bar_count(SAM, "planks"), bar_count(SAM, "bricks")], ["door", 0, 2], "")


func test_a_floor_takes_up_the_path(t):
	begin()
	give(SAM, {"gravel": 1, "planks": 1})
	land.request(SAM, "place", {"what": "gravel_path", "cell": CELL, "turn": 0})
	draw("timber_floor", here)
	t.eq(hit(here), "", "")
	t.eq([land.state.builds.size(), bar_count(SAM, "gravel")], [0, 1], "and gives it back")
	give(SAM, {"wood": 9, "stone": 9})
	t.eq(land.request(SAM, "place", {"what": "gravel_path", "cell": CELL, "turn": 0}), Carpentry.ON_A_FLOOR, "")
	t.eq(land.request(SAM, "place", {"what": "campfire", "cell": CELL, "turn": 0}), Carpentry.NO_FIRES, "")
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": CELL, "turn": 0}), "", "crates are fine")


func test_nothing_goes_across_a_wall(t):
	begin()
	raise("timber_floor", here)
	raise("timber_wall", wall)
	give(SAM, {"wood": 20, "sticks": 20, "planks": 20})
	t.eq(land.request(SAM, "place", {"what": "wood_rack", "cell": CELL, "turn": 0}), Homestead.NOT_CLEAR, "two tiles long")
	land.change({"do": "piece", "at": wall, "piece": null})
	var rack := build(SAM, "wood_rack", CELL)
	t.ok(rack > 0, "")
	draw("door", wall)
	t.eq(hit(wall), Homestead.NOT_CLEAR, "nor a door through the middle of it")


func test_nobody_gets_walled_into_a_wall(t):
	begin()
	raise("timber_floor", here)
	give(SAM, {"planks": 9})
	draw("timber_wall", wall)
	for off in [Vector2.ZERO, Vector2(0.3, 0.0), Vector2(-0.3, 0.4)]:
		land.stand(JO, Edges.middle(wall) + off)
		t.eq(hit(wall), Homestead.SOMEONE_THERE, str(off))
	land.stand(JO, Edges.middle(wall) + Vector2(Walking.ELBOW + Edges.THIN, 0.0))
	t.eq(hit(wall), "", "right up against it is fine")
	t.ok(Walking.is_free(land.spot_of(JO), land.in_the_way()), "and nobody's stuck")


func test_floors_that_hold_something_up(t):
	begin()
	raise("timber_floor", here)
	raise("timber_wall", wall)
	t.eq(take(here), Carpentry.WALLS_FIRST, "")
	raise("timber_floor", here + Vector2i(2, 0))
	t.eq(take(here), "", "the next tile still holds the wall")
	raise("timber_floor", here)
	land.change({"do": "piece", "at": wall, "piece": null})
	var crate := build(SAM, "crate", CELL)
	t.eq(take(here), Carpentry.MOVE_IT_FIRST, "")
	land.request(SAM, "take_down", {"id": crate})
	t.eq([take(here), take(here)], ["", Homestead.GONE], "")


func test_what_comes_back_goes_into_storage(t):
	begin()
	var crate := build(SAM, "crate", Vector2i(21, 6))
	raise("timber_floor", here)
	raise("timber_wall", wall)
	fill_bar(SAM)
	t.eq(take(wall), "", "")
	t.eq(Bag.count(land.state.builds[crate].slots, "planks"), 2, "")
	land.set_build(crate, {"slots": range(4).map(func(_i): return {"item": "grass", "count": Things.STACK})})
	t.eq([take(here), land.state.floors.size()], [Homestead.NO_ROOM, 1], "full up, so it stays")


func test_shut_in_with_full_hands(t):
	begin()
	var cell := Vector2i((Plot.START_SPOTS[0] + PLAYS_AT).floor())
	raise("timber_floor", Edges.of_cell(cell))
	for at in Edges.around(cell):
		raise("timber_wall", at)
	fill_bar(SAM)
	t.eq(take(Edges.of_cell(cell)), Carpentry.WALLS_FIRST, "")
	land.take_changes()
	t.eq(take(Edges.around(cell)[0]), "", "out through the first wall, even if it's wasted")
	t.eq(land.take_changes().filter(func(one): return one.do == "piece_removed")[0].gives, {}, "and it doesn't say otherwise")
	t.eq(take(Edges.around(cell)[1]), Homestead.NO_ROOM_YET, "but only the first")


func test_shut_in_uses_storage_far_away(t):
	begin()
	var cell := Vector2i((Plot.START_SPOTS[0] + PLAYS_AT).floor())
	land.change({"do": "build", "id": 50, "build": {"what": "crate", "cell": Vector2i(40, 30), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	for at in Edges.around(cell):
		raise("timber_wall", at)
	fill_bar(SAM)
	t.eq([take(Edges.around(cell)[0]), Bag.count(land.state.builds[50].slots, "planks")], ["", 2], "")


func test_no_reaching_through_walls(t):
	begin()
	var crate := build(SAM, "crate", Vector2i(23, 4))
	give(SAM, {"wood": 5})
	var between := Edges.between(Vector2i(22, 4), Vector2i(23, 4))
	raise("timber_wall", between)
	t.eq(land.request(SAM, "store_all", {"id": crate}), Homestead.BEHIND_WALL, "")
	raise("door", between)
	t.eq(land.request(SAM, "store_all", {"id": crate}), "", "through a door is fine")
	raise("timber_wall", between)
	t.ok(Homestead.can_afford(land.state, SAM, land.spot_of(SAM), "lantern") == false and Homestead.has_of(land.state, SAM, land.spot_of(SAM), "wood") == 5, "building from it still works")
	land.state.hour = 21.0
	land.change({"do": "build", "id": 60, "build": {"what": "bed", "cell": Vector2i(23, 4), "turn": 0, "left": 0}})
	t.eq(land.request(SAM, "lie_down", {"bed": 60}), Homestead.BEHIND_WALL, "nor into bed")
	grow(Vector2i(23, 4), "gum")
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	t.eq(swing(SAM, 0, [Vector2i(23, 4)]), Homestead.BEHIND_WALL, "nor at a tree")


func test_the_most_one_person_can_plan(t):
	begin()
	var far := Edges.of_cell(Plot.FIRST_SIZE - Vector2i.ONE)
	t.eq(draw("timber_floor", Vector2i.ONE, far, true), "", "the whole land as it was before it grew")
	t.eq(land.state.plans.size(), Plot.FIRST_SIZE.x * Plot.FIRST_SIZE.y, "")
	for x in range(0, Plot.SIZE.x, 2):
		draw("timber_wall", Vector2i(x * 2, 1), Vector2i(x * 2, 999))
	t.eq(land.state.plans.size(), Carpentry.MOST_PLANNED, "and no more")
	t.eq(draw("timber_wall", Vector2i(1, 2)), Carpentry.TOO_MANY, "")
	t.eq(draw("timber_wall", Vector2i(1, 2), Vector2i(1, 2), false, JO), "", "each person has their own")
	t.ok(var_to_bytes(land.state).size() < Messages.MOST_UNSQUEEZED_BYTES, "everything still fits in what someone who joins is sent")
	land.request(JO, "unplan", {"from": Vector2i(-2147483648, -2147483648), "to": Vector2i(2147483647, 2147483647)})
	t.eq(land.state.plans, {}, "anyone can clear them")


func test_clearing_an_area_only_takes_plans(t):
	begin()
	raise("timber_floor", here)
	draw("timber_floor", here + Vector2i(2, 0), here + Vector2i(6, 4), true)
	draw("timber_wall", wall)
	land.request(JO, "unplan", {"from": here - Vector2i.ONE, "to": here + Vector2i(3, 1)})
	t.eq([land.state.floors.size(), land.state.plans.has(wall), land.state.plans.size()], [1, false, 8], "the nearest of nine, and the wall")


func test_plan_nonsense_changes_nothing(t):
	begin()
	raise("timber_floor", here)
	land.take_changes()
	for ask in [
		["plan", {"what": "castle", "from": here, "to": here, "is_area": true}], ["plan", {"what": "timber_wall", "from": here, "to": here, "is_area": false}],
		["plan", {"what": "timber_floor", "from": Vector2i(-9, 1), "to": here, "is_area": true}], ["plan", {"what": "door", "from": here, "to": here, "is_area": 1}],
		["plan", {}], ["unplan", {"from": 3, "to": here}], ["build_piece", {"at": Vector2i(8, 8)}], ["build_piece", {}], ["take_piece", {"at": Vector2i(8, 8)}], ["take_piece", {"at": "x"}],
	]:
		t.ok(land.request(SAM, ask[0], ask[1]) != "", str(ask))
	land.request(SAM, "unplan", {"from": here, "to": here})
	t.eq(land.take_changes().size(), 0, "")
	land.stand(SAM, Vector2(40.0, 30.0))
	t.eq(take(here), Homestead.TOO_FAR, "")


# What everything's worth in whole planks and bricks, wherever it is now.
func worth() -> Array:
	var out := [all_of("planks"), all_of("bricks"), all_of("gravel")]
	for piece in land.state.floors.values() + land.state.walls.values():
		out[0] += Things.PIECES[piece.what].cost.get("planks", 0)
		out[1] += Things.PIECES[piece.what].cost.get("bricks", 0)
	out[2] += land.state.builds.values().filter(func(one): return one.what == "gravel_path").size()
	return out


func test_goods_are_never_lost_or_made(t):
	begin()
	var crate := build(SAM, "crate", Vector2i(21, 6))
	give(SAM, {"planks": 30, "bricks": 20, "gravel": 10})
	give(JO, {"planks": 25, "bricks": 25})
	var before := worth()
	var copy := land.state.duplicate(true)
	land.take_changes()
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var went_up := 0
	for i in 4000:
		var name: String = [SAM, JO][luck.randi() % 2]
		var at := here + Vector2i(luck.randi_range(-4, 4), luck.randi_range(-4, 4))
		var what: String = Things.PIECES.keys()[luck.randi() % Things.PIECES.size()]
		land._time += 0.3
		match luck.randi() % 11:
			0, 1, 2:
				draw(what, at, at + Vector2i(luck.randi_range(-4, 4), luck.randi_range(-4, 4)), luck.randf() < 0.3, name)
			3, 4, 5:
				if land.state.plans.is_empty():
					continue
				var pieces: int = land.state.floors.size() + land.state.walls.size()
				land.request(name, "build_piece", {"at": land.state.plans.keys()[luck.randi() % land.state.plans.size()]})
				went_up += maxi(land.state.floors.size() + land.state.walls.size() - pieces, 0)
			6:
				land.request(name, "take_piece", {"at": at})
			7:
				land.request(name, ["store", "fetch"][luck.randi() % 2], {"id": crate, "slot": luck.randi_range(0, 8), "many": luck.randi_range(1, 20)})
			9:
				land.request(name, "want", {"what": ["gravel_path", "crate"][luck.randi() % 2], "cell": Edges.cell_of(at), "turn": 0})
			10:
				if not land.state.wanted.is_empty():
					land.request(name, "start", {"id": land.state.wanted.keys()[0]})
			8:
				land.request(name, "place", {"what": "gravel_path", "cell": Edges.cell_of(at), "turn": 0})
		if worth() != before:
			t.eq(worth(), before, "after %d" % i)
			break
	t.ok(went_up > 100, "%d pieces went up" % went_up)
	for one in land.take_changes():
		Homestead.apply(copy, one)
	t.ok(copy == land.state, "and everyone sees the same")


func test_planning_a_crate(t):
	begin()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	grow(CELL, "gum")
	t.eq(land.request(SAM, "want", {"what": "crate", "cell": CELL, "turn": 0}), "", "on a tree, with nothing")
	t.eq(land.request(JO, "want", {"what": "bed", "cell": CELL, "turn": 1}), Homestead.NOT_CLEAR, "one plan at a time")
	var id: int = land.state.wanted.keys()[0]
	t.eq(land.request(SAM, "start", {"id": id}), "Needs %d more wood." % Things.BUILDS.crate.cost.wood, "")
	give(SAM, {"wood": 20})
	land._time += 1.0
	t.eq(land.request(SAM, "start", {"id": id}), Homestead.CLEAR_IT, "")
	t.eq(bar_count(SAM, "wood"), 20, "nothing spent")
	grow(CELL, "")
	land._time += 1.0
	t.eq(land.request(SAM, "start", {"id": id}), "", "")
	t.eq([land.state.wanted, land.state.builds.size(), bar_count(SAM, "wood")], [{}, 1, 20 - Things.BUILDS.crate.cost.wood], "")
	land.request(JO, "want", {"what": "bed", "cell": CELL + Vector2i(0, 3), "turn": 0})
	land.request(JO, "unplan", {"from": Edges.of_cell(CELL), "to": Edges.of_cell(CELL + Vector2i(3, 6))})
	t.eq(land.state.wanted, {}, "cleared along with the rest")


func test_two_people_start_one_crate(t):
	begin()
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		give(name, {"wood": 20})
	land.request(SAM, "want", {"what": "crate", "cell": CELL, "turn": 0})
	var id: int = land.state.wanted.keys()[0]
	land._time += 1.0
	t.eq([land.request(SAM, "start", {"id": id}), land.request(JO, "start", {"id": id})], ["", ""], "")
	t.eq([bar_count(SAM, "wood") + bar_count(JO, "wood"), land.state.builds.size()], [40 - Things.BUILDS.crate.cost.wood, 1], "paid for once")


func test_still_needed(t):
	begin()
	var far := here + Vector2i(10, 8)
	draw("timber_floor", here, far, true)
	draw("timber_wall", here, far, true)
	draw("door", here + Vector2i(2, -1))
	draw("stone_floor", here + Vector2i(20, 0))
	var needs := Carpentry.still_needed(land.state)
	t.eq(needs.map(func(one): return [one.pieces, one.size, one.needs]), [[52, Vector2i(6, 5), {"planks": 75}], [1, Vector2i.ONE, {"bricks": 1}]], "")
	t.eq(needs.map(func(one): return one.drew), [[SAM], [SAM]], "")
	raise("timber_floor", here)
	t.eq(Carpentry.still_needed(land.state)[0].needs, {"planks": 74}, "")


func test_the_guide_gets_to_a_door(t):
	begin()
	land.change({"do": "money", "money": 5})
	var says := func(): return " ".join(Guide.next(land.state).filter(func(part): return part.has("words")).map(func(part): return part.words))
	draw("timber_floor", here)
	give(SAM, {"wood": 3})
	t.ok("Build a workbench" in says.call(), says.call())
	var bench := build(SAM, "workbench", CELL + Vector2i(4, 4))
	t.ok(bench != 0, "")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	t.ok("make planks" in says.call(), says.call())
	give(SAM, {"planks": 9})
	t.ok("Hold the mouse on a plan" in says.call(), says.call())
	raise("timber_floor", here)
	raise("timber_wall", wall)
	t.ok(says.call().begins_with("Draw a door"), says.call())
	raise("door", wall)
	t.eq(Guide.next(land.state), [], "")


func test_names(t):
	t.eq([["A"], ["A", "B"], ["A", "B", "C"], ["A", "B", "C", "D", "E"]].map(Things.names), ["A", "A and B", "A, B and C", "A, B, C and 2 more"], "")


func test_the_morning_says_who_built(t):
	begin()
	give(SAM, {"planks": 2})
	draw("timber_floor", here, here, false, JO)
	draw("timber_floor", here + Vector2i(2, 0))
	t.eq([hit(here), hit(here + Vector2i(2, 0))], ["", ""], "")
	t.eq([land.today.drew, land.today.built], [{JO: 1, SAM: 1}, {SAM: 2}], "")
	t.eq(Carpentry.makers(land.state, here), {"drew": [JO, SAM], "built": [SAM]}, "")
	t.ok("Built 2 parts of buildings: Sam." in MorningCard.notes({"stopped": 0, "no_space": 0, "no_way": 0, "gathered": {}, "passed_out": []}.merged(land.today, true)), "")


func test_a_save_with_a_building(t):
	begin()
	raise("timber_floor", here)
	raise("door", wall)
	draw("stone_floor", here + Vector2i(2, 0))
	var kept: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	t.ok(Carpentry.is_sound(kept.state) and Homestead.new(kept.state, kept.today).state == land.state, "")
	t.ok(Carpentry.is_sound({}), "nor is one from before there were any a problem")
	for broken in [{"floors": []}, {"floors": {CELL: {"what": "timber_wall", "drew": "", "built": ""}}}, {"floors": {CELL: 3}}, {"walls": {here: land.state.walls[wall]}},
		{"walls": {"x": land.state.walls[wall]}}, {"walls": {wall: {"what": "window", "drew": "", "built": ""}}}, {"plans": 3}]:
		t.ok(not Carpentry.is_sound(broken), str(broken))
	kept.state.plans.merge({wall: {"what": "door"}, Vector2i(-40, 3): {"what": "door", "by": SAM}, "x": 4})
	kept.state.wanted = {1: {"what": "igloo", "cell": CELL, "turn": 0, "by": SAM}, 2: {"what": "crate", "cell": Vector2i(-4, 0), "turn": 0, "by": SAM}}
	t.ok(Carpentry.is_sound(kept.state), "odd plans don't stop it opening")
	t.eq(Homestead.new(kept.state, kept.today).state, land.state, "they're just dropped")


func test_dragging_past_the_ends_of_the_land(t):
	begin()
	var last := Edges.of_cell(Plot.SIZE - Vector2i.ONE)
	for to in [Vector2i(-9, 9), Vector2i(9, -9), last + Vector2i(2, 0), last + Vector2i(1, 1), last + Vector2i(40, 60)]:
		for what in Things.PIECES:
			for is_area in [false, true]:
				for from in [Edges.of_cell(Vector2i(3, 4)), last, last + Vector2i(1, 0), Edges.of_cell(Vector2i.ZERO)]:
					t.ok(Pieces.laid(what, from, to, is_area).all(func(at): return Pieces.goes_at(what, at)), "%s from %s to %s" % [what, from, to])
	draw("timber_wall", Edges.of_cell(Vector2i(Plot.SIZE.x - 5, 7)), Vector2i(Plot.SIZE.x * 2 + 2, 19), true)
	t.eq(land.state.plans.size(), 16, "five by three, with its far side along the edge")


func test_painting_goes_together(t):
	begin()
	var places := range(60).map(func(i): return Edges.of_cell(Vector2i(i % 12, i / 12)))
	t.ok(Messages.fits("request", {"action": "plan_these", "args": {"what": "timber_floor", "places": places}}), "in one message")
	t.eq([land.request(SAM, "plan_these", {"what": "timber_floor", "places": places}), land.state.plans.size()], ["", 60], "")
	for bad in [places + [here], [wall], [3], []]:
		t.eq(land.request(SAM, "plan_these", {"what": "timber_floor", "places": bad}), Homestead.NONSENSE, "")


func test_no_starting_through_a_wall(t):
	begin()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	give(SAM, {"wood": 20})
	land.request(SAM, "want", {"what": "crate", "cell": Vector2i(23, 4), "turn": 0})
	raise("timber_wall", Edges.between(Vector2i(22, 4), Vector2i(23, 4)))
	t.eq([land.request(SAM, "start", {"id": land.state.wanted.keys()[0]}), bar_count(SAM, "wood")], [Homestead.BEHIND_WALL, 20], "and nothing's spent")


func test_glass_over_a_gap(t):
	begin()
	land.change({"do": "piece", "at": here, "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	land.change({"do": "piece", "at": wall, "piece": {"what": "timber_window", "drew": SAM, "built": SAM}})
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, "planks", 2)
	land.set_person(SAM, {"bar": bar})
	t.eq(draw("timber_glass_window", wall), "", "right over the gap")
	hit(wall)
	t.eq(land.state.walls[wall].what, "timber_window", "not without glass")
	bar = land.state.people[SAM].bar.duplicate(true)
	Bag.put(bar, "glass", 1)
	land.set_person(SAM, {"bar": bar})
	t.eq(hit(wall), "", "")
	t.eq(land.state.walls[wall].what, "timber_glass_window", "")
	t.eq(Bag.count(land.state.people[SAM].bar, "glass"), 0, "that took the glass")
	t.ok(Plot.blocked(land.state).edges.has(wall), "and nobody climbs through")


# A plan costs nothing and is only a mark, so it can be made from across the map. Building it still needs me there.
func test_plans_from_anywhere(t):
	begin()
	land.stand(SAM, Vector2(2, 2))
	var far := {"what": "bench", "cell": Vector2i(40, 30), "turn": 0}
	t.eq(land.request(SAM, "want", far), "", "from the other corner")
	t.eq(land.state.wanted.values().map(func(one): return [one.what, one.cell, one.by]), [["bench", Vector2i(40, 30), SAM]], "it's planned")
	give(SAM, Things.BUILDS.bench.cost)
	t.eq(land.request(SAM, "place", {"what": "bench", "cell": Vector2i(40, 27), "turn": 0}), Homestead.TOO_FAR, "but not built from there")


func test_holding_f_carries_on_close_by_but_not_through_walls(t):
	begin()
	land.stand(SAM, Vector2(22.5, 4.5))
	var crate := 70
	var far := 71
	for each in [[crate, Vector2i(27, 4)], [far, Vector2i(34, 4)]]:
		land.change({"do": "build", "id": each[0], "build": {"what": "crate", "cell": each[1], "turn": 0, "left": 0, "slots": [{"item": "wood", "count": 1}, null, null, null]}})
	give(SAM, {"wood": 5})
	t.eq(land.request(SAM, "store_matching", {"id": crate}), Homestead.TOO_FAR, "out of reach to start with")
	t.eq(land.request(SAM, "store_matching_near", {"id": far}), Homestead.TOO_FAR, "too far to carry on to")
	var between := Edges.between(Vector2i(24, 4), Vector2i(25, 4))
	raise("timber_wall", between)
	t.eq(land.request(SAM, "store_matching_near", {"id": crate}), Homestead.TOO_FAR, "not through a wall")
	raise("door", between)
	t.eq(land.request(SAM, "store_matching_near", {"id": crate}), "", "through a door")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 6, "")
	t.eq(land.request(SAM, "store_matching_near", {"id": crate}), Homestead.NOTHING_MATCHES, "and only what matches")
