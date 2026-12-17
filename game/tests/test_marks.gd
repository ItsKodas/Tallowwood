extends "res://tests/building_land.gd"

# Take-down marks: an orange cross anyone can put on a plan or on anything built, to say it should come down. Everyone sees
# them, they're saved, and they go when what they're on goes, is built or moves.


func put(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0}})
	land.take_changes()
	return id


func mark(name: String, ids := [], ats := []) -> String:
	return land.request(name, "mark", {"ids": ids, "ats": ats})


func unmark(name: String, ids := [], ats := []) -> String:
	return land.request(name, "unmark", {"ids": ids, "ats": ats})


func test_mark_and_unmark(t):
	begin()
	draw("timber_floor", here)
	var crate := put("crate", CELL + Vector2i(0, 3))
	t.eq(mark(JO, [crate], [here]), "", "")
	t.eq(land.state.marks, {crate: {"by": JO}, here: {"by": JO}}, "both marked, by Jo")
	var news := land.take_changes()
	t.eq(news.size(), 1, "one change for the lot")
	var copy := {"marks": {}}
	Homestead.apply(copy, news[0])
	t.eq(copy.marks, land.state.marks, "and every PC applies it")
	land.stand(SAM, Vector2(60.5, 40.5))
	t.eq(unmark(SAM, [crate]), Homestead.TOO_FAR, "")
	t.ok(land.state.marks.has(crate), "a friend's mark only clears from close by")
	land.stand(SAM, Vector2(CELL) + Vector2(0.5, 4.5))
	t.eq(unmark(SAM, [], [here]), "", "")
	t.ok(not land.state.marks.has(here), "and does from there")
	mark(JO, [], [here])
	land.stand(JO, Vector2(70.5, 50.5))
	t.eq(unmark(JO, [crate], [here]), "", "")
	t.eq(land.state.marks, {}, "my own from anywhere")
	t.eq(mark(JO, [9999], [Vector2i(1, 1)]), Homestead.GONE, "nothing there")
	t.eq(land.request(JO, "mark", {"ids": "x", "ats": []}), Homestead.NONSENSE, "")
	t.eq(land.request(JO, "mark", {"ids": [1.5], "ats": []}), Homestead.NONSENSE, "")


func test_storing_keeps_the_mark(t):
	begin()
	var crate := put("crate", CELL + Vector2i(0, 3))
	mark(SAM, [crate])
	land.change({"do": "build", "id": crate, "build": land.state.builds[crate].merged({"slots": [{"item": "logs", "count": 3}]}, true)})
	t.ok(land.state.marks.has(crate), "")


func test_taking_down_clears_the_mark(t):
	begin()
	var crate := put("crate", CELL + Vector2i(0, 3))
	raise("timber_floor", here)
	mark(SAM, [crate], [here])
	land.change({"do": "build", "id": crate, "build": null})
	land.change({"do": "piece", "at": here, "piece": null})
	t.eq(land.state.marks, {}, "")


func test_moving_clears_the_mark(t):
	begin()
	var crate := put("crate", CELL + Vector2i(0, 3))
	mark(SAM, [crate])
	land.change({"do": "build", "id": crate, "build": land.state.builds[crate].merged({"cell": CELL + Vector2i(2, 3)}, true)})
	t.eq(land.state.marks, {}, "")


func test_building_a_marked_plan_clears_the_mark(t):
	begin()
	draw("timber_floor", here)
	mark(JO, [], [here])
	raise("timber_floor", here)
	t.eq(land.state.marks, {}, "")
	land.stand(SAM, Vector2(CELL) + Vector2(0.5, 4.5))
	t.eq(land.request(SAM, "want", {"what": "crate", "cell": CELL + Vector2i(0, 3), "turn": 0}), "", "")
	var want: int = land.state.wanted.keys()[0]
	mark(JO, [want])
	land.change({"do": "wanted", "id": want, "want": null})
	t.eq(land.state.marks, {}, "nor on a planned thing that's gone")


func test_a_cleared_plan_loses_its_mark(t):
	begin()
	draw("timber_floor", here)
	mark(JO, [], [here])
	land.request(SAM, "unplan", {"from": here, "to": here})
	t.eq(land.state.marks, {}, "")


func test_marks_are_saved_and_go_to_someone_joining(t):
	begin()
	draw("timber_floor", here)
	var crate := put("crate", CELL + Vector2i(0, 3))
	mark(JO, [crate], [here])
	var saved := land.saved()
	var back := Homestead.new(saved.state, saved.today)
	t.eq(back.state.marks, {crate: {"by": JO}, here: {"by": JO}}, "kept, in the state a friend joining is sent")


func test_old_save_without_marks_loads(t):
	begin()
	var saved := land.saved()
	saved.state.erase("marks")
	var back := Homestead.new(saved.state, saved.today)
	t.eq(back.state.marks, {}, "")


func test_a_bad_mark_doesnt_stop_a_save(t):
	begin()
	var crate := put("crate", CELL + Vector2i(0, 3))
	mark(SAM, [crate])
	var saved := land.saved()
	saved.state.marks[4242] = {"by": SAM}
	saved.state.marks[Vector2i(3, 3)] = {"by": SAM}
	saved.state.marks["x"] = 7
	var back := Homestead.new(saved.state, saved.today)
	t.eq(back.state.marks, {crate: {"by": SAM}}, "only the good one")


func test_most_marks(t):
	begin()
	var many := []
	for x in 20:
		for y in 16:
			var at := Edges.of_cell(Vector2i(4 + x, 20 + y))
			land.change({"do": "plans", "what": "timber_floor", "by": JO, "list": [at]})
			many.append(at)
	t.eq(mark(SAM, [], many), Homestead.NONSENSE, "more than fits in one request")
	var answers := Selection.chunks({"ids": [], "ats": many}).map(func(one): return land.request(SAM, "mark", one))
	t.eq(answers.back(), Carpentry.TOO_MANY_MARKS, "past what one person can mark")
	t.eq(land.state.marks.size(), Carpentry.MOST_MARKED, "but as many as can be are")


# A box can hold hundreds, so marks go in chunks that each fit in one request.
func test_a_chunk_of_marks_fits_in_a_request(t):
	var ats := []
	for i in Carpentry.MOST_IN_A_MARK:
		ats.append(Vector2i(399 - i % 7, 399 - i))
	t.ok(Messages.fits("request", {"action": "mark", "args": {"ids": [], "ats": ats}}), "")
	var ids := []
	for i in Carpentry.MOST_IN_A_MARK:
		ids.append(100000 + i)
	t.ok(Messages.fits("request", {"action": "mark", "args": {"ids": ids, "ats": []}}), "")
	t.eq(Selection.chunks({"ids": ids, "ats": ats}).size(), 2, "two chunks")
	t.eq(Selection.chunks({"ids": [1], "ats": []}), [{"ids": [1], "ats": []}], "")


func test_a_far_friends_mark_says_too_far(t):
	begin()
	var crate := put("crate", CELL + Vector2i(0, 3))
	mark(JO, [crate])
	land.stand(SAM, Vector2(60.5, 40.5))
	t.eq(unmark(SAM, [crate]), Homestead.TOO_FAR, "")


func test_the_same_thing_twice_counts_once(t):
	begin()
	var crate := put("crate", CELL + Vector2i(0, 3))
	t.eq(mark(SAM, [crate, crate]), "", "")
	t.eq(land.take_changes()[0].keys, [crate], "")


func test_marks_are_trimmed_to_the_room_left(t):
	var marks := {"ids": [1, 2, 3], "ats": [Vector2i(1, 1), Vector2i(3, 3)]}
	t.eq(Selection.trimmed(marks, 2), {"ids": [1, 2], "ats": []}, "")
	t.eq(Selection.trimmed(marks, 0), {"ids": [], "ats": []}, "")
	t.eq(Selection.trimmed(marks, 9), marks, "")
