extends "res://tests/building_land.gd"

# The list of jobs my character works through in build mode: what's on it, in what order, and when one's done.

const ROW := 20


func floor_job(cell: Vector2i) -> Dictionary:
	return {"kind": Jobs.PIECE, "place": {"at": Edges.of_cell(cell)}}


func plan_floor(cell: Vector2i, name := SAM) -> void:
	draw("timber_floor", Edges.of_cell(cell), Edges.of_cell(cell), false, name)


func put_build(what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(extra, true)})
	return id


func want(cell: Vector2i, name := SAM) -> int:
	land.request(name, "want", {"what": "crate", "cell": cell, "turn": 0})
	for id in land.state.wanted:
		if land.state.wanted[id].cell == cell:
			return id
	return 0


func cells_in_order(jobs: Jobs) -> Array:
	return jobs.list.map(func(job): return Edges.cell_of(job.place.at) if job.place.has("at") else job.place.cell)


func test_no_twice(t):
	begin()
	plan_floor(Vector2i(10, ROW))
	var jobs := Jobs.new()
	t.eq(jobs.add_batch(land.state, [floor_job(Vector2i(10, ROW))], Vector2(9.5, ROW)), 1, "")
	t.eq(jobs.add_batch(land.state, [floor_job(Vector2i(10, ROW))], Vector2(9.5, ROW)), 0, "already on the list")
	t.eq(jobs.list.size(), 1, "")


func test_a_batch_goes_nearest_neighbour(t):
	begin()
	for x in [30, 26, 28, 12]:
		plan_floor(Vector2i(x, ROW))
	var jobs := Jobs.new()
	jobs.add_batch(land.state, [30, 26, 28].map(func(x): return floor_job(Vector2i(x, ROW))), Vector2(24.5, ROW))
	t.eq(cells_in_order(jobs), [Vector2i(26, ROW), Vector2i(28, ROW), Vector2i(30, ROW)], "")
	jobs.add_batch(land.state, [floor_job(Vector2i(12, ROW))], Vector2(40.5, ROW))
	t.eq(cells_in_order(jobs).back(), Vector2i(12, ROW), "a later batch goes on the end")


func test_every_floor_before_any_wall(t):
	begin()
	var corner := Vector2i(10, ROW)
	draw("timber_floor", Edges.of_cell(corner), Edges.of_cell(corner + Vector2i(2, 2)), true)
	draw("timber_wall", Edges.of_cell(corner), Edges.of_cell(corner + Vector2i(2, 2)), true)
	var batch: Array = land.state.plans.keys().map(func(at): return {"kind": Jobs.PIECE, "place": {"at": at}})
	var jobs := Jobs.new()
	jobs.add_batch(land.state, batch, Vector2(8.5, ROW))
	var kinds: Array = jobs.list.map(func(job): return Edges.is_cell(job.place.at))
	t.eq(kinds.find(false), 9, "all nine floors, the middle one too, before the first wall")
	t.eq(kinds.count(false), 12, "")


func test_take_down_in_the_way_first(t):
	begin()
	var cell := Vector2i(10, ROW)
	var crate := put_build("crate", cell)
	plan_floor(Vector2i(14, ROW))
	plan_floor(cell)
	var jobs := Jobs.new()
	jobs.add_batch(land.state, [floor_job(Vector2i(14, ROW)), floor_job(cell)], Vector2(15.5, ROW))
	jobs.add_batch(land.state, [{"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[crate])}], Vector2(15.5, ROW))
	t.eq(jobs.list.map(func(job): return job.kind), [Jobs.PIECE, Jobs.TAKE_DOWN, Jobs.PIECE], "the crate goes before the floor it's in the way of")


func test_done_from_state(t):
	begin()
	var jobs := Jobs.new()
	plan_floor(Vector2i(10, ROW))
	var wanted := want(Vector2i(12, ROW))
	var half := put_build("crate", Vector2i(14, ROW), {"left": 2})
	var whole := put_build("crate", Vector2i(16, ROW))
	raise("timber_floor", Edges.of_cell(Vector2i(18, ROW)))
	land.change({"do": "soil", "cell": Vector2i(20, ROW), "soil": Garden.BARE.duplicate()})
	plan_floor(Vector2i(22, ROW), JO)
	var batch := [
		floor_job(Vector2i(10, ROW)),
		{"kind": Jobs.WANT, "place": Jobs.place_of(land.state.wanted[wanted])},
		{"kind": Jobs.FINISH, "place": Jobs.place_of(land.state.builds[half])},
		{"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[whole])},
		{"kind": Jobs.TAKE_PIECE, "place": {"at": Edges.of_cell(Vector2i(18, ROW)), "what": "timber_floor"}},
		{"kind": Jobs.CLEAR_SOIL, "place": {"cell": Vector2i(20, ROW), "what": Garden.BARE.what}},
		{"kind": Jobs.UNPLAN, "place": {"rect": Rect2i(Edges.of_cell(Vector2i(21, ROW)), Vector2i(4, 2)), "who": JO}},
	]
	t.eq(jobs.add_batch(land.state, batch, Vector2(9.5, ROW)), 7, "")
	jobs.prune(land.state)
	t.eq(jobs.list.size(), 7, "none done yet")
	for job in jobs.list:
		t.ok(not Jobs.is_done(land.state, job), "%s isn't done" % job.kind)
	land.change({"do": "plans", "what": "", "by": SAM, "list": [Edges.of_cell(Vector2i(10, ROW))]})
	land.change({"do": "wanted", "id": wanted, "want": null})
	land.change({"do": "build", "id": half, "build": land.state.builds[half].merged({"left": 0}, true)})
	land.change({"do": "build", "id": whole, "build": null})
	land.change({"do": "piece", "at": Edges.of_cell(Vector2i(18, ROW)), "piece": null})
	land.change({"do": "soil", "cell": Vector2i(20, ROW), "soil": null})
	land.change({"do": "plans", "what": "", "by": JO, "list": [Edges.of_cell(Vector2i(22, ROW))]})
	jobs.prune(land.state)
	t.eq(jobs.list, [], "all done")


func test_a_started_want_becomes_finish(t):
	begin()
	var jobs := Jobs.new()
	plan_floor(Vector2i(10, ROW))
	var id := want(Vector2i(12, ROW))
	var want_place := Jobs.place_of(land.state.wanted[id])
	jobs.add_batch(land.state, [{"kind": Jobs.WANT, "place": want_place}, floor_job(Vector2i(10, ROW))], Vector2(12.5, ROW + 2))
	var at := jobs.list.map(func(job): return job.kind).find(Jobs.WANT)
	var started: Dictionary = land.state.wanted[id].duplicate()
	started.erase("by")
	land.change({"do": "wanted", "id": id, "want": null})
	var built := put_build("crate", Vector2i(12, ROW), {"left": 2})
	jobs.prune(land.state)
	t.eq(jobs.list[at].kind, Jobs.FINISH, "the same place on the list")
	t.eq(Jobs.id_of(land.state, jobs.list[at]), built, "")


func test_a_moved_target_drops_the_job(t):
	begin()
	var jobs := Jobs.new()
	var id := put_build("crate", Vector2i(12, ROW), {"left": 2})
	jobs.add_batch(land.state, [{"kind": Jobs.FINISH, "place": Jobs.place_of(land.state.builds[id])}], Vector2(10.5, ROW))
	land.change({"do": "build", "id": id, "build": land.state.builds[id].merged({"cell": Vector2i(30, ROW)}, true)})
	jobs.prune(land.state)
	t.eq(jobs.list, [], "a friend moved it, so it's not this job any more")
	var other := put_build("crate", Vector2i(12, ROW), {"left": 2, "turn": 0})
	jobs.add_batch(land.state, [{"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[other])}], Vector2(10.5, ROW))
	land.change({"do": "build", "id": other, "build": null})
	put_build("bed", Vector2i(12, ROW))
	jobs.prune(land.state)
	t.eq(jobs.list, [], "something else stands there now, and it's not taken down")


func test_clear_soil_done_when_bare(t):
	begin()
	var cell := Vector2i(10, ROW)
	land.change({"do": "soil", "cell": cell, "soil": Garden.BARE.duplicate().merged({"what": "wheat"}, true)})
	var jobs := Jobs.new()
	jobs.add_batch(land.state, [{"kind": Jobs.CLEAR_SOIL, "place": {"cell": cell, "what": "wheat"}}], Vector2(9.5, ROW))
	t.ok(not Jobs.is_done(land.state, jobs.list[0]), "")
	land.change({"do": "soil", "cell": cell, "soil": Garden.BARE.duplicate()})
	t.ok(Jobs.is_done(land.state, jobs.list[0]), "bare now, which is what clearing a crop does")


func test_waiting_jobs_are_skipped(t):
	begin()
	plan_floor(Vector2i(10, ROW))
	plan_floor(Vector2i(12, ROW))
	var jobs := Jobs.new()
	jobs.add_batch(land.state, [floor_job(Vector2i(10, ROW)), floor_job(Vector2i(12, ROW))], Vector2(9.5, ROW))
	t.eq(jobs.next(land.state, SAM, false), 0, "")
	jobs.list[0].why = Homestead.CLEAR_IT
	t.eq(jobs.next(land.state, SAM, false), 1, "")
	jobs.list[1].why = Homestead.CLEAR_IT
	t.eq(jobs.next(land.state, SAM, false), -1, "")


func test_skips_a_friends_heading(t):
	begin()
	plan_floor(Vector2i(10, ROW))
	plan_floor(Vector2i(12, ROW))
	var id := put_build("crate", Vector2i(14, ROW), {"left": 2})
	var jobs := Jobs.new()
	jobs.add_batch(land.state, [floor_job(Vector2i(10, ROW)), floor_job(Vector2i(12, ROW))], Vector2(9.5, ROW))
	jobs.add_batch(land.state, [{"kind": Jobs.FINISH, "place": Jobs.place_of(land.state.builds[id])}], Vector2(9.5, ROW))
	land.request(JO, "heading", {"at": Edges.of_cell(Vector2i(10, ROW))})
	t.eq(jobs.next(land.state, SAM, false), 1, "Jo's on the first floor")
	land.request(JO, "heading", {"at": Edges.of_cell(Vector2i(12, ROW))})
	land.request(SAM, "heading", {"at": Edges.of_cell(Vector2i(10, ROW))})
	t.eq(jobs.next(land.state, SAM, false), 0, "my own heading doesn't count")
	jobs.list[0].why = Homestead.CLEAR_IT
	jobs.list[1].why = Homestead.CLEAR_IT
	land.request(JO, "heading", {"id": id})
	t.eq(jobs.next(land.state, SAM, false), 2, "two can help on one build")


func test_the_list_never_reshuffles(t):
	begin()
	for x in [10, 14, 18, 22]:
		plan_floor(Vector2i(x, ROW))
	var jobs := Jobs.new()
	jobs.add_batch(land.state, [10, 14, 18, 22].map(func(x): return floor_job(Vector2i(x, ROW))), Vector2(9.5, ROW))
	var before := cells_in_order(jobs)
	jobs.next(land.state, SAM, false)
	land.change({"do": "plans", "what": "", "by": SAM, "list": [Edges.of_cell(Vector2i(14, ROW))]})
	jobs.prune(land.state)
	before.erase(Vector2i(14, ROW))
	t.eq(cells_in_order(jobs), before, "the same order, less the one that's done")


# Where to stand.

func goals_for(job: Dictionary) -> Dictionary:
	return Jobs.goals(land.state, job.merged({"why": "", "in_budget": true}), Plot.blocked(land.state))


func test_floors_stand_close_but_off_the_tile(t):
	begin()
	var cell := Vector2i(10, ROW)
	plan_floor(cell)
	var goals := goals_for(floor_job(cell))
	t.ok(not goals.is_empty(), "")
	t.ok(not goals.has(cell), "not on the tile being floored")
	t.ok(goals.keys().all(func(one): return Pieces.far_from(Vector2(one) + Vector2.ONE * 0.5, Edges.of_cell(cell)) <= Homestead.REACH - Jobs.STAND_IN), "close enough, with some to spare")


func test_walls_stand_off_the_strip(t):
	begin()
	var cell := Vector2i(10, ROW)
	raise("timber_floor", Edges.of_cell(cell))
	var at := Edges.between(cell, cell + Vector2i.RIGHT)
	draw("timber_wall", at)
	var strip := Edges.rect(at).grow(Walking.ELBOW - Walking.CLOSE * 2.0)
	var goals := goals_for({"kind": Jobs.PIECE, "place": {"at": at}})
	t.ok(not goals.is_empty(), "")
	t.ok(goals.keys().all(func(one): return not strip.has_point(Vector2(one) + Vector2.ONE * 0.5)), "never where the wall goes up")


func test_builds_need_a_clear_line(t):
	begin()
	var cell := Vector2i(12, ROW)
	for y in range(ROW - 4, ROW + 5):
		raise("timber_floor", Edges.of_cell(Vector2i(11, y)))
		raise("timber_wall", Edges.between(Vector2i(11, y), Vector2i(12, y)))
	var id := want(cell)
	var goals := goals_for({"kind": Jobs.WANT, "place": Jobs.place_of(land.state.wanted[id])})
	t.ok(not goals.is_empty(), "")
	t.ok(goals.keys().all(func(one): return one.x >= 12), "nothing from behind the wall")
	t.ok(not goals.has(cell), "nor on the crate's own tile")


func test_take_down_reaches_further(t):
	begin()
	var id := put_build("crate", Vector2i(12, ROW))
	var goals := goals_for({"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[id])})
	t.ok(goals.has(Vector2i(18, ROW)), "six tiles away will do")
	t.ok(not goals.has(Vector2i(22, ROW)), "ten won't")


func test_never_walled_in(t):
	begin()
	var corner := Vector2i(10, ROW)
	var walls := Pieces.laid("timber_wall", Edges.of_cell(corner), Edges.of_cell(corner + Vector2i(2, 2)), true)
	for x in 3:
		for y in 3:
			raise("timber_floor", Edges.of_cell(corner + Vector2i(x, y)))
	for i in walls.size() - 1:
		raise("timber_wall", walls[i])
	draw("timber_wall", walls.back())
	var goals := goals_for({"kind": Jobs.PIECE, "place": {"at": walls.back()}})
	t.ok(not goals.is_empty(), "")
	var inside := Rect2i(corner, Vector2i(3, 3))
	t.ok(goals.keys().all(func(one): return not inside.has_point(one)), "only from outside the room it closes")


func test_every_goal_is_walkable(t):
	begin()
	grow(Vector2i(9, ROW), "gum")
	put_build("crate", Vector2i(11, ROW + 1))
	plan_floor(Vector2i(10, ROW))
	var blocked := Plot.blocked(land.state)
	var goals := goals_for(floor_job(Vector2i(10, ROW)))
	t.ok(goals.keys().all(func(one): return Plot.can_walk_on(one) and not blocked.cells.has(one) and not blocked.grown.has(one)), "")
	t.ok(not goals.has(Vector2i(9, ROW)) and not goals.has(Vector2i(11, ROW + 1)), "not in the tree or the crate")


func test_goals_are_quick(t):
	begin()
	var cells := []
	for x in 40:
		cells.append(Vector2i(4 + x, ROW))
		raise("timber_floor", Edges.of_cell(Vector2i(4 + x, ROW)))
	draw("timber_wall", Edges.between(Vector2i(4, ROW), Vector2i(4, ROW + 1)), Edges.between(Vector2i(43, ROW), Vector2i(43, ROW + 1)))
	var blocked := Plot.blocked(land.state)
	var began := Time.get_ticks_msec()
	for at in land.state.plans:
		Jobs.goals(land.state, {"kind": Jobs.PIECE, "place": {"at": at}, "why": "", "in_budget": true}, blocked)
	var took := Time.get_ticks_msec() - began
	t.ok(land.state.plans.size() >= 40, "%d walls" % land.state.plans.size())
	t.ok(took < 200, "%d ms" % took)


# Waiting, reasons, and the budget.

func walls_in_a_row(many: int) -> Jobs:
	var jobs := Jobs.new()
	var batch := []
	for x in many:
		var cell := Vector2i(10 + x, ROW)
		raise("timber_floor", Edges.of_cell(cell))
		var at := Edges.between(cell, cell + Vector2i.DOWN)
		draw("timber_wall", at)
		batch.append({"kind": Jobs.PIECE, "place": {"at": at}})
	jobs.add_batch(land.state, batch, Vector2(9.5, ROW))
	return jobs


func crate_of(item: String, many: int, cell: Vector2i) -> int:
	return put_build("crate", cell, {"slots": [{"item": item, "count": many}, null, null, null]})


func test_short_jobs_never_ask(t):
	begin()
	var jobs := walls_in_a_row(1)
	t.eq(Jobs.local_why(land.state, SAM, jobs.list[0]), "Needs 2 more planks.", "nothing carried, nothing stored")
	give(SAM, {"planks": 2})
	t.eq(Jobs.local_why(land.state, SAM, jobs.list[0]), "", "")


func test_budget_counts_down_the_list(t):
	begin()
	var jobs := walls_in_a_row(5)
	give(SAM, {"planks": 4})
	jobs.set_budget(land.state, SAM)
	t.eq(jobs.list.map(func(job): return job.in_budget), [true, true, false, false, false], "4 planks pays for 2 walls")
	jobs.clear_budget()
	t.ok(jobs.list.all(func(job): return job.in_budget), "back in build mode, all of them")


func test_a_refill_doesnt_raise_the_budget(t):
	begin()
	var jobs := walls_in_a_row(5)
	give(SAM, {"planks": 4})
	jobs.set_budget(land.state, SAM)
	crate_of("planks", 20, Vector2i(10, ROW + 3))
	t.eq(jobs.list.map(func(job): return job.in_budget), [true, true, false, false, false], "a friend filling the crate changes nothing")


func test_storage_too_far_away_says_so(t):
	begin()
	var jobs := walls_in_a_row(1)
	crate_of("planks", 20, Vector2i(70, 60))
	var why := Jobs.local_why(land.state, SAM, jobs.list[0])
	t.eq(Jobs.reason(land.state, SAM, jobs.list[0], why), "Planks in storage too far away: carry some", "")
	t.eq(Jobs.short_words(Jobs.reason(land.state, SAM, jobs.list[0], why)), "planks too far away", "")
	t.eq(Jobs.reason(land.state, SAM, jobs.list[0], Homestead.SOMEONE_THERE), Homestead.SOMEONE_THERE, "anything else as the host said")


func test_far_storage_change_doesnt_wake(t):
	begin()
	var jobs := walls_in_a_row(2)
	var far := crate_of("wood", 20, Vector2i(70, 60))
	var near := crate_of("wood", 20, Vector2i(12, ROW + 3))
	for job in jobs.list:
		job.why = "Needs 2 more planks."
	jobs.wake(land.state, "goods", far, true)
	t.ok(jobs.list.all(func(job): return job.why != ""), "a crate 40 tiles away")
	jobs.wake(land.state, "goods", near, false)
	t.ok(jobs.list.all(func(job): return job.why != ""), "nothing wakes out of build mode")
	jobs.wake(land.state, "goods", near, true)
	t.ok(jobs.list.all(func(job): return job.why == ""), "a crate close by")
	jobs.list[0].why = "Needs 2 more planks."
	jobs.wake(land.state, "goods", null, true)
	t.eq(jobs.list[0].why, "", "my own pockets")


func test_short_words(t):
	var words := {
		"Needs 2 more planks.": "short 2 planks",
		"Needs 1 more brick.": "short 1 brick",
		Homestead.CLEAR_IT: "clear the land",
		Homestead.SOMEONE_THERE: "someone there",
		Homestead.NOT_CLEAR: "something in the way",
		Carpentry.FLOOR_FIRST: "floor first",
		Carpentry.WALLS_FIRST: "walls first",
		Jobs.CANT_GET_THERE: "can't get there",
		Homestead.BEHIND_WALL: "can't reach",
		"Something we've never heard of.": "can't do it",
	}
	for why in words:
		t.eq(Jobs.short_words(why), words[why], why)


# Whatever holds a planned move up has its own few words on the sheet, no wider than the widest there were before, so the
# sheet stays as wide as it was.
func test_a_held_up_move_says_why_in_few_words(t):
	var whys := [Homestead.SITTING, Parking.PARKED_THERE, Homestead.CARRIED, Shifting.NOT_YOURS, Homestead.SOMEONE_THERE,
		Shifting.ROOF, Shifting.STRINGS, Shifting.NO_FLOOR, Shifting.WHATS_ON, Shifting.PATH, Homestead.PLANNED,
		Shifting.MOVE_HERE, Shifting.FINISH_FIRST, Shifting.ALREADY, Shifting.CAR_PARKS, Homestead.NOT_CLEAR]
	var widest := Brush.words_size(Jobs.short_words(Homestead.NOT_CLEAR), -1.0, JobSheet.WORDS).x
	for why: String in whys:
		var words := Jobs.short_words(why)
		t.ok(words != "can't do it", "%s: %s" % [why, words])
		t.ok(Brush.words_size(words, -1.0, JobSheet.WORDS).x <= widest, "%s fits: %s" % [words, Brush.words_size(words, -1.0, JobSheet.WORDS).x])


func test_wake_land_only_for_land(t):
	begin()
	var jobs := walls_in_a_row(4)
	jobs.list[0].why = "Needs 2 more planks."
	jobs.list[1].why = Homestead.SOMEONE_THERE
	jobs.list[2].why = Jobs.CANT_GET_THERE
	jobs.list[3].why = Carpentry.FLOOR_FIRST
	jobs.wake(land.state, "land", null, true)
	t.eq(jobs.list.map(func(job): return job.why), ["Needs 2 more planks.", "", "", ""], "")


func test_timer_retries_someone_there_but_not_cant_get_there(t):
	begin()
	var jobs := walls_in_a_row(3)
	jobs.list[0].why = Homestead.SOMEONE_THERE
	jobs.list[1].why = Jobs.CANT_GET_THERE
	jobs.list[2].why = "Needs 2 more planks."
	jobs.wake(land.state, "timer", null, true)
	t.eq(jobs.list.map(func(job): return job.why), ["", Jobs.CANT_GET_THERE, "Needs 2 more planks."], "")


func test_no_waking_out_of_build_mode(t):
	begin()
	var jobs := walls_in_a_row(2)
	jobs.list[0].why = Homestead.SOMEONE_THERE
	jobs.list[1].why = Jobs.CANT_GET_THERE
	for kind in ["land", "timer"]:
		jobs.wake(land.state, kind, null, false)
	t.eq(jobs.list.map(func(job): return job.why), [Homestead.SOMEONE_THERE, Jobs.CANT_GET_THERE], "")


func test_opening_build_mode_wakes_everything(t):
	begin()
	var jobs := walls_in_a_row(3)
	jobs.list[0].why = Homestead.SOMEONE_THERE
	jobs.list[1].why = Jobs.CANT_GET_THERE
	jobs.list[2].why = "Needs 2 more planks."
	jobs.wake_all()
	t.ok(jobs.list.all(func(job): return job.why == ""), "")


func test_budget_is_quick(t):
	begin()
	for i in 8:
		crate_of("planks", 20, Vector2i(4 + i * 10, ROW + 4))
	var jobs := Jobs.new()
	var batch := []
	for x in 80:
		for y in 25:
			var cell := Vector2i(4 + x, 30 + y)
			draw("timber_floor", Edges.of_cell(cell))
			batch.append(floor_job(cell))
	jobs.add_batch(land.state, batch.slice(0, 2000), Vector2(4.5, 30.5))
	var began := Time.get_ticks_msec()
	jobs.set_budget(land.state, SAM)
	var took := Time.get_ticks_msec() - began
	t.eq(jobs.list.size(), 2000, "")
	t.ok(took < 100, "%d ms" % took)


func test_a_big_drag_is_quick_and_goes_along_the_rows(t):
	begin()
	var batch := []
	for x in 50:
		for y in 40:
			var cell := Vector2i(4 + x, 20 + y)
			draw("timber_floor", Edges.of_cell(cell))
			batch.append(floor_job(cell))
	var jobs := Jobs.new()
	var began := Time.get_ticks_msec()
	jobs.add_batch(land.state, batch, Vector2(3.5, 20.5))
	var took := Time.get_ticks_msec() - began
	t.ok(took < 500, "%d ms for 2000" % took)
	var cells := cells_in_order(jobs)
	t.eq(cells.slice(0, 3), [Vector2i(4, 20), Vector2i(5, 20), Vector2i(6, 20)], "along the nearest row")
	t.eq(cells.slice(49, 51), [Vector2i(53, 20), Vector2i(53, 21)], "and back along the next")


# A friend who comes back under a new name keeps their plans, and clearing them is still on my list, under the new name.
func test_clearing_a_friends_plans_follows_a_rename(t):
	begin()
	plan_floor(Vector2i(10, ROW))
	plan_floor(Vector2i(22, ROW), JO)
	var jobs := Jobs.new()
	var rect := Rect2i(Edges.of_cell(Vector2i(21, ROW)), Vector2i(4, 2))
	jobs.add_batch(land.state, [{"kind": Jobs.UNPLAN, "place": {"rect": rect, "who": JO}}, floor_job(Vector2i(10, ROW))], Vector2(9.5, ROW))
	People.rename(land.state, JO, "Joanne")
	jobs.renamed("Joanne", "Someone")
	jobs.renamed(JO, "Joanne")
	t.eq(jobs.list.filter(func(job): return job.kind == Jobs.UNPLAN).map(func(job): return job.place.who), ["Joanne"], "under her new name")
	jobs.prune(land.state)
	t.eq(jobs.list.size(), 2, "still to do")
	t.eq(jobs.add_batch(land.state, [{"kind": Jobs.UNPLAN, "place": {"rect": rect, "who": "Joanne"}}], Vector2(9.5, ROW)), 0, "and not on the list twice")
	land.change({"do": "plans", "what": "", "by": "Joanne", "list": [Edges.of_cell(Vector2i(22, ROW))]})
	jobs.prune(land.state)
	t.eq(jobs.list.map(func(job): return job.kind), [Jobs.PIECE], "done once they're cleared")


func move_job(id: int) -> Dictionary:
	return {"kind": Jobs.SHIFT, "place": {"move": id}}


func cell_middle(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2.ONE * 0.5


# A planned move on my list: worked from where it is while there's packing up, then from where it's going, never standing
# on either, and done once it's moved or called off.
func test_a_planned_move_job(t):
	begin()
	var crate := put_build("crate", Vector2i(10, ROW))
	var from := Plot.area(land.state.builds[crate])
	var to := Rect2i(from.position + Vector2i(20, 0), from.size)
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "off": Vector2i(20, 0)}), "", "")
	var jobs := Jobs.new()
	t.eq(jobs.add_batch(land.state, [move_job(id)], Vector2(12.5, ROW)), 1, "")
	t.eq(jobs.add_batch(land.state, [move_job(id)], Vector2(12.5, ROW)), 0, "never twice")
	var job: Dictionary = jobs.list[0]
	t.ok(not Jobs.is_done(land.state, job), "")
	t.eq(Jobs.cost_of(land.state, job), {}, "costs nothing")
	var reach := Homestead.BUILD_REACH - Jobs.STAND_IN
	var goals := goals_for(job)
	t.ok(not goals.is_empty(), "")
	t.ok(goals.keys().all(func(cell): return Plot.far_from(cell_middle(cell), from) <= reach), "packing up where it is first")
	t.ok(not goals.has(from.position), "never on it")
	t.near(Jobs.middle(land.state, job).distance_to(Vector2(from.position) + Vector2(from.size) * 0.5), 0.0, "")
	land.state.moves[id].pack = 0
	goals = goals_for(job)
	t.ok(not goals.is_empty(), "")
	t.ok(goals.keys().all(func(cell): return Plot.far_from(cell_middle(cell), to) <= reach), "then setting up where it's going")
	t.ok(not goals.has(to.position), "never where it lands, which would hold it up")
	t.near(Jobs.middle(land.state, job).distance_to(Vector2(to.position) + Vector2(to.size) * 0.5), 0.0, "")
	t.eq(land.request(SAM, "call_off_move", {"id": id}), "", "")
	t.ok(Jobs.is_done(land.state, job), "called off")


# A big move is reached from anywhere round its edge, not only near its middle.
func test_a_big_move_is_reached_round_its_edge(t):
	begin()
	var job := move_job(99)
	land.state.moves = {99: {"by": SAM, "ids": [], "ats": [Edges.of_cell(Vector2i(10, 10)), Edges.of_cell(Vector2i(29, 25))], "off": Vector2i(0, 1), "pack": 3, "set_up": 3, "of": "2 things"}}
	raise("timber_floor", Edges.of_cell(Vector2i(10, 10)))
	raise("timber_floor", Edges.of_cell(Vector2i(29, 25)))
	var goals := goals_for(job)
	t.ok(goals.has(Vector2i(9, 9)) and goals.has(Vector2i(30, 27)), "by either corner")
	t.ok(not goals.has(Vector2i(20, 18)), "never inside it")


# A box moved one tile along: what was next to it has moved in where it was. Jobs on what was there go, so nobody takes down
# the wrong crate or floor, and jobs on anything else stay.
func test_moved_news_drops_jobs_where_it_was(t):
	begin()
	var a := put_build("crate", Vector2i(10, ROW))
	var b := put_build("crate", Vector2i(11, ROW))
	var stays := put_build("crate", Vector2i(16, ROW))
	for x in [10, 11]:
		raise("timber_floor", Edges.of_cell(Vector2i(x, ROW + 2)))
	var jobs := Jobs.new()
	jobs.add_batch(land.state, [
		{"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[b])},
		{"kind": Jobs.TAKE_PIECE, "place": {"at": Edges.of_cell(Vector2i(11, ROW + 2)), "what": "timber_floor"}},
		{"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[stays])},
	], Vector2(12.5, ROW))
	var move := {"ids": [a, b], "ats": [Edges.of_cell(Vector2i(10, ROW + 2)), Edges.of_cell(Vector2i(11, ROW + 2))], "off": Vector2i(1, 0)}
	var news := {}
	for change in Shifting.changes(land.state, SAM, move):
		land.change(change)
		if change.do == "moved":
			news = change
	jobs.prune(land.state)
	t.eq(jobs.list.size(), 3, "the land alone can't tell: a crate and a floor are there again")
	jobs.drop_moved(land.state, news)
	t.eq(jobs.list.map(func(job): return job.place.get("cell")), [Vector2i(16, ROW)], "only the crate that stayed")
	t.eq(jobs.add_batch(land.state, [{"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[b])}], Vector2(12.5, ROW)), 1, "and what went can go on again")
	# One build moved by its ghost leaves nothing where it was.
	jobs.clear()
	jobs.add_batch(land.state, [{"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(land.state.builds[stays])}], Vector2(12.5, ROW))
	var one := {"ids": [stays], "ats": [], "to": {"cell": Vector2i(16, ROW + 4), "turn": 0}}
	for change in Shifting.changes(land.state, SAM, one):
		land.change(change)
		if change.do == "moved":
			jobs.drop_moved(land.state, change)
	jobs.prune(land.state)
	t.eq(jobs.list, [], "")


# Waiting on a planned move tries again now and then, whatever held it up, except not being able to get there, but only
# once my character's not on another job. News of the land wakes it only for what's in the way on the land.
func test_a_held_up_move_tries_again(t):
	begin()
	var jobs := Jobs.new()
	jobs.list.assign([
		move_job(5).merged({"why": Homestead.SITTING, "in_budget": true, "serial": 1}),
		move_job(6).merged({"why": Jobs.CANT_GET_THERE, "in_budget": true, "serial": 2}),
		floor_job(Vector2i(10, ROW)).merged({"why": "", "in_budget": true, "serial": 3}),
	])
	jobs.wake(land.state, "land", null, true)
	t.eq(jobs.list.map(func(job): return job.why), [Homestead.SITTING, "", ""], "the land's no reason for a seat to be free")
	jobs.list[1].why = Jobs.CANT_GET_THERE
	jobs.wake(land.state, "timer", null, true)
	t.eq(jobs.list.map(func(job): return job.why), ["", Jobs.CANT_GET_THERE, ""], "")
	t.eq(jobs.next(land.state, SAM, false, 3), 2, "the floor I'm on comes first")
	t.eq(jobs.next(land.state, SAM, false, -1), 0, "the move, when I'm on nothing")
	jobs.wake_all()
	t.eq(jobs.next(land.state, SAM, false, 3), 0, "back in build mode, everything goes in order")
