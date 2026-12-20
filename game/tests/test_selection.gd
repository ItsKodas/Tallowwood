extends "res://tests/helper.gd"

# What's held in build mode (a box, or one thing), what Del does with it and what the card says. All on the land's state, no
# screen. Sam is me; Jo and Kim are friends.

const KIM := "Kim"
const AT := Vector2i(40, 20)
const FAR_OFF := Vector2(0.0, 0.0)


func begin() -> void:
	start([SAM, JO])
	land.state.wanted.clear()
	land.take_changes()
	land.stand(SAM, Vector2(41.5, 23.0))


func put(build: Dictionary, by: Variant = SAM) -> int:
	var id: int = land.state.next_id
	var made := build.merged({"left": 0, "turn": 0}, false)
	if by != null:
		made["by"] = by
	land.change({"do": "build", "id": id, "build": made})
	land.take_changes()
	return id


func floor_at(cell: Vector2i, by: Variant = SAM) -> Vector2i:
	var piece := {"what": "timber_floor", "drew": SAM}
	if by != null:
		piece["built"] = by
	land.state.floors[cell] = piece
	return Edges.of_cell(cell)


func plan_at(cell: Vector2i, by := SAM) -> Vector2i:
	var at := Edges.of_cell(cell)
	land.state.plans[at] = {"what": "timber_floor", "by": by}
	return at


func mark(key: Variant, by := KIM) -> void:
	land.state.marks[key] = {"by": by}


func test_a_box_is_held_with_its_box(t):
	begin()
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)})
	var box := Rect2i(AT, Vector2i(2, 2))
	var held := Selection.of_box(land.state, box)
	t.eq(held.box, box, "the box is kept")
	t.eq(held.builds, [crate], "what's in it")
	for key in ["plans", "wants", "pieces", "strings", "roofs", "soil", "moves"]:
		t.eq(held[key], [], key)
	t.eq(Selection.count(held), 1, "")
	t.eq(Selection.in_box(land.state, box).builds, [crate], "in_box is as it was")


func test_one_thing_has_no_box(t):
	begin()
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)})
	var held := Selection.of_one("builds", crate)
	t.eq(held.box, Rect2i(), "no box")
	t.eq(held.builds, [crate], "")
	t.eq(Selection.count(held), 1, "")
	for kind in ["plans", "wants", "builds", "pieces", "strings", "roofs", "soil", "moves"]:
		t.eq(Selection.count(Selection.of_one(kind, AT)), 1, kind)


func test_a_selection_follows_the_land(t):
	begin()
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)})
	var other := put({"what": "crate", "cell": AT + Vector2i(1, 0), "slots": Bag.empty(4)})
	var held := Selection.of_box(land.state, Rect2i(AT, Vector2i(2, 1)))
	land.change({"do": "build", "id": other, "build": null})
	var still := Selection.still_there(land.state, held)
	t.eq(still.builds, [crate], "the other's gone")
	t.eq(still.box, held.box, "the box stays")
	land.change({"do": "build", "id": crate, "build": null})
	t.eq(Selection.still_there(land.state, held), {}, "nothing left clears it")
	var one := Selection.of_one("strings", 99)
	t.eq(Selection.still_there(land.state, one), {}, "a string that isn't there")
	var soil := Selection.of_one("soil", AT)
	t.eq(Selection.still_there(land.state, soil), {}, "no soil")
	land.state.soil[AT] = {"what": ""}
	t.eq(Selection.still_there(land.state, soil), soil, "soil there")


func test_in_build_my_things_and_nobodys_come_down_a_friends_wait_for_a_mark(t):
	begin()
	var mine := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)}, SAM)
	var nobody := put({"what": "crate", "cell": AT + Vector2i(1, 0), "slots": Bag.empty(4)}, null)
	var friend := put({"what": "crate", "cell": AT + Vector2i(2, 0), "slots": Bag.empty(4)}, KIM)
	var box := Rect2i(AT, Vector2i(3, 1))
	var out := Selection.to_clear(land.state, SAM, Selection.of_box(land.state, box), true)
	var taken: Array = out.jobs.map(func(job): return job.place)
	t.eq(out.jobs.size(), 2, "two come down")
	t.ok(Jobs.place_of(land.state.builds[mine]) in taken and Jobs.place_of(land.state.builds[nobody]) in taken, "mine and nobody's")
	t.eq(out.not_yours, 1, "one's a friend's")
	mark(friend)
	out = Selection.to_clear(land.state, SAM, Selection.of_box(land.state, box), true)
	t.eq(out.jobs.size(), 3, "marked, it comes down")
	t.eq(out.not_yours, 0, "")
	t.eq(Selection.takes_down(out), 3, "three take-downs")


func test_a_piece_with_no_builder_is_everyones(t):
	begin()
	var at := floor_at(AT, null)
	var friends := floor_at(AT + Vector2i(1, 0), KIM)
	var out := Selection.to_clear(land.state, SAM, Selection.of_box(land.state, Rect2i(AT, Vector2i(2, 1))), true)
	t.eq(out.jobs.map(func(job): return job.place.at), [at], "only the one with no builder")
	t.eq(out.not_yours, 1, "")
	t.ok(friends != at, "")
	t.eq(Selection.takes_down(out), 1, "")


func test_things_in_a_move_are_left_out(t):
	begin()
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)})
	land.state.moves[land.state.next_id] = {"by": SAM, "ids": [crate], "ats": [], "off": Vector2i(10, 0), "pack": 1, "set_up": 1}
	var out := Selection.to_clear(land.state, SAM, Selection.of_one("builds", crate), true)
	t.eq(out.jobs, [], "no take-down")
	t.eq(out.in_moves, 1, "")
	var card := Selection.card(land.state, SAM, Selection.of_one("builds", crate), true, Vector2(41.0, 23.0))
	t.eq(card.button, "Take down", "")
	t.eq(card.greyed, Shifting.CALL_OFF_FIRST, "greyed, and says why")
	var plan := Selection.card(land.state, SAM, Selection.of_one("builds", crate), false, Vector2(41.0, 23.0))
	t.eq(plan.greyed, "", "marking one is fine")


func test_plans_go_at_once_and_friends_plans_are_clearing_jobs(t):
	begin()
	var mine := plan_at(AT, SAM)
	var jos := plan_at(AT + Vector2i(1, 0), JO)
	var box := Rect2i(AT, Vector2i(2, 1))
	var held := Selection.of_box(land.state, box)
	var out := Selection.to_clear(land.state, SAM, held, true)
	t.ok(out.unplan and out.mine == 1 and out.friends == 1, "")
	t.eq(out.asks, [["unplan", {"from": box.position * 2, "to": box.end * 2, "mine_only": true, "my_wants": true}]], "the box's own")
	t.eq(out.jobs.size(), 1, "one friend")
	t.eq(out.jobs[0].kind, Jobs.UNPLAN, "")
	t.eq(out.jobs[0].place.who, JO, "")
	t.eq(Selection.takes_down(out), 0, "plans aren't take-downs")
	var plan := Selection.to_clear(land.state, SAM, held, false)
	t.eq(plan.marks.ats, [jos], "in Plan the friend's is marked")
	t.eq(plan.jobs, [], "")
	t.ok(mine != jos, "")


func test_one_plan_and_one_planned_thing(t):
	begin()
	var mine := plan_at(AT, SAM)
	var out := Selection.to_clear(land.state, SAM, Selection.of_one("plans", mine), true)
	t.eq(out.asks, [["unplan", {"from": mine, "to": mine, "mine_only": true}]], "")
	var jos := plan_at(AT + Vector2i(3, 0), JO)
	out = Selection.to_clear(land.state, SAM, Selection.of_one("plans", jos), true)
	t.eq(out.asks, [], "a friend's isn't asked for")
	t.eq(out.jobs, [{"kind": Jobs.UNPLAN, "place": {"rect": Rect2i(jos, Vector2i.ONE), "who": JO}}], "walked over")
	var want_id := 77
	land.state.wanted[want_id] = {"what": "crate", "cell": AT + Vector2i(5, 0), "turn": 0, "by": SAM}
	out = Selection.to_clear(land.state, SAM, Selection.of_one("wants", want_id), false)
	t.eq(out.asks, [["unwant", {"id": want_id}]], "")
	land.state.wanted[want_id].by = JO
	out = Selection.to_clear(land.state, SAM, Selection.of_one("wants", want_id), false)
	t.eq(out.marks.ids, [want_id], "in Plan a friend's is marked")


func test_in_plan_everything_else_is_marked_or_the_marks_cleared(t):
	begin()
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)}, JO)
	var held := Selection.of_one("builds", crate)
	var out := Selection.to_clear(land.state, SAM, held, false)
	t.eq(out.marks.ids, [crate], "marked")
	t.ok(not out.all_marked, "")
	mark(crate, SAM)
	out = Selection.to_clear(land.state, SAM, held, false)
	t.eq([out.marks.ids, out.unmarks.ids, out.all_marked], [[], [crate], true], "my mark comes off")
	var card := Selection.card(land.state, SAM, held, false, Vector2(41.0, 23.0))
	t.eq([card.button, card.greyed], ["Clear marks", ""], "")
	mark(crate, KIM)
	out = Selection.to_clear(land.state, SAM, held, false)
	t.eq([out.unmarks.ids, out.marker], [[], KIM], "not mine to clear")
	card = Selection.card(land.state, SAM, held, false, Vector2(41.0, 23.0))
	t.eq([card.button, card.greyed], ["Clear marks", "Marked by Kim: take it down in Build"], "")


func test_strings_roofs_soil_and_moves_are_asked_for_one_off(t):
	begin()
	var held := Selection.of_one("strings", 5)
	land.state.strings[5] = {"what": "string_lights", "from": 1, "to": 2, "by": KIM}
	t.eq(Selection.to_clear(land.state, SAM, held, true).asks, [["unhang", {"id": 5}]], "")
	t.eq(Selection.to_clear(land.state, SAM, held, false).asks, [["unhang", {"id": 5}]], "Plan too")
	var roof := Selection.of_one("roofs", AT)
	land.state.roofs[AT] = {"what": "gable", "of": "planks", "turn": 0, "by": KIM}
	t.eq(Selection.to_clear(land.state, SAM, roof, false).asks, [["unroof", {"at": AT}]], "")
	land.state.soil[AT] = {"what": "tomatoes"}
	var soil := Selection.of_one("soil", AT)
	var out := Selection.to_clear(land.state, SAM, soil, true)
	t.eq(out.jobs, [{"kind": Jobs.CLEAR_SOIL, "place": {"cell": AT, "what": "tomatoes"}}], "a clearing job")
	t.eq(Selection.to_clear(land.state, SAM, soil, false).jobs, [], "nothing in Plan")
	var id := 88
	land.state.moves[id] = {"by": SAM, "ids": [], "ats": [], "off": Vector2i(1, 0), "pack": 1, "set_up": 1}
	t.eq(Selection.to_clear(land.state, SAM, Selection.of_one("moves", id), true).asks, [["call_off_move", {"id": id}]], "")
	t.eq(Selection.takes_down(out), 0, "soil isn't a take-down")


func test_the_card_names_and_buttons(t):
	begin()
	var spot := Vector2(41.0, 23.0)
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)})
	var card := Selection.card(land.state, SAM, Selection.of_one("builds", crate), true, spot)
	t.eq([card.name, card.what, card.button, card.greyed], [Things.BUILDS.crate.name, "crate", "Take down", ""], "one build")
	card = Selection.card(land.state, SAM, Selection.of_one("builds", crate), false, spot)
	t.eq([card.button, card.greyed], ["Mark to come down", ""], "in Plan")
	var plan := plan_at(AT + Vector2i(4, 0))
	card = Selection.card(land.state, SAM, Selection.of_one("plans", plan), true, spot)
	t.eq([card.name, card.what], ["Plan: %s" % Things.PIECES.timber_floor.name, "timber_floor"], "a plan")
	var piece := floor_at(AT + Vector2i(5, 0))
	card = Selection.card(land.state, SAM, Selection.of_one("pieces", piece), true, spot)
	t.eq([card.name, card.what], [Things.PIECES.timber_floor.name, "timber_floor"], "a piece")
	card = Selection.card(land.state, SAM, Selection.of_box(land.state, Rect2i(AT, Vector2i(6, 1))), true, spot)
	t.eq(card.name, "3 things", "a crowd")
	t.eq(card.what, "", "no picture for many")


# A find's card says who found it in town, and a town pallet's who it's from. Anything else has no second line.
func test_found_by_and_from_town_on_the_card(t):
	begin()
	var spot := Vector2(41.0, 23.0)
	var town: Dictionary = land.state.town.duplicate(true)
	town.found["find_bowser"] = {"by": JO, "day": 1}
	land.change({"do": "town", "town": town})
	var bowser := put({"what": "find_bowser", "cell": AT}, "")
	var card := Selection.card(land.state, SAM, Selection.of_one("builds", bowser), false, spot)
	t.eq([card.name, card.line], [Things.BUILDS.find_bowser.name, "Found by Jo"], "")
	var star := put({"what": "neon_star", "cell": AT + Vector2i(3, 0)}, "")
	t.eq(Selection.card(land.state, SAM, Selection.of_one("builds", star), false, spot).line, "", "Lorna's things aren't finds")
	var pallet := put({"what": "pallet", "cell": AT + Vector2i(0, 3), "slots": Bag.empty(Pages.STACKS), "from_town": [SAM, JO]}, null)
	card = Selection.card(land.state, SAM, Selection.of_one("builds", pallet), false, spot)
	t.eq([card.name, card.line], [Things.BUILDS.pallet.name, "From town: Sam and Jo"], "")
	var other := put({"what": "pallet", "cell": AT + Vector2i(4, 3), "slots": Bag.empty(Pages.STACKS)}, null)
	t.eq(Selection.card(land.state, SAM, Selection.of_one("builds", other), false, spot).line, "", "an ordinary pallet")
	var crate := put({"what": "crate", "cell": AT + Vector2i(8, 0), "slots": Bag.empty(4)})
	t.eq(Selection.card(land.state, SAM, Selection.of_one("builds", crate), true, spot).line, "", "")


func test_a_friends_unmarked_things_are_greyed_in_build(t):
	begin()
	var spot := Vector2(41.0, 23.0)
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)}, KIM)
	var held := Selection.of_one("builds", crate)
	var card := Selection.card(land.state, SAM, held, true, spot)
	t.eq([card.button, card.greyed], ["Take down", "Not yours: mark it in Plan first"], "")
	mark(crate)
	card = Selection.card(land.state, SAM, held, true, spot)
	t.eq(card.greyed, "", "marked, it's open")
	card = Selection.card(land.state, SAM, held, false, spot)
	t.eq([card.button, card.greyed], ["Clear marks", "Marked by Kim: take it down in Build"], "in Plan, all a friend's marks")


func test_a_roof_or_string_out_of_reach_is_greyed(t):
	begin()
	land.state.roofs[AT] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
	var held := Selection.of_one("roofs", AT)
	var card := Selection.card(land.state, SAM, held, true, Vector2(41.0, 23.0))
	t.eq([card.name, card.icon, card.button, card.greyed], ["Roof", "roof", "Take down", ""], "in reach")
	card = Selection.card(land.state, SAM, held, false, Vector2(41.0, 23.0))
	t.eq(card.greyed, "", "Plan is fine")
	card = Selection.card(land.state, SAM, held, true, Vector2(41.0, 23.0) + Vector2(Homestead.BUILD_REACH + 3.0, 0.0))
	t.eq(card.greyed, Hands.TOO_FAR_IN_BUILD, "out of reach")
	var post := put({"what": "light_post", "cell": AT + Vector2i(5, 5)})
	var other := put({"what": "light_post", "cell": AT + Vector2i(8, 5)})
	land.state.strings[3] = {"what": "string_lights", "from": post, "to": other, "by": JO}
	card = Selection.card(land.state, SAM, Selection.of_one("strings", 3), true, Vector2(80.0, 5.0))
	t.eq([card.name, card.what, card.greyed], [Things.BUILDS.string_lights.name, "string_lights", Hands.TOO_FAR_IN_BUILD], "a string far away")
	card = Selection.card(land.state, SAM, Selection.of_one("strings", 3), true, Vector2(46.0, 27.0))
	t.eq(card.greyed, "", "a friend's string close by")


func test_soil_and_moves_on_the_card(t):
	begin()
	var spot := Vector2(41.0, 23.0)
	land.state.soil[AT] = {"what": ""}
	var soil := Selection.of_one("soil", AT)
	var card := Selection.card(land.state, SAM, soil, true, spot)
	t.eq([card.name, card.icon, card.button, card.greyed], ["Tilled soil", "soil", "Take down", ""], "")
	card = Selection.card(land.state, SAM, soil, false, spot)
	t.eq(card.greyed, Hands.SWITCH_TO_TAKE, "not in Plan")
	land.state.soil[AT] = {"what": "tomatoes"}
	card = Selection.card(land.state, SAM, soil, true, spot)
	t.eq(card.name, Things.ITEMS.tomatoes.name, "a crop")
	var crate := put({"what": "crate", "cell": AT + Vector2i(2, 0), "slots": Bag.empty(4)}, KIM)
	var id := 90
	land.state.moves[id] = {"by": SAM, "ids": [crate], "ats": [], "off": Vector2i(10, 0), "pack": 1, "set_up": 1}
	card = Selection.card(land.state, SAM, Selection.of_one("moves", id), true, spot)
	t.eq([card.name, card.icon, card.button, card.greyed], ["Sam's move: %s" % Things.BUILDS.crate.name, "move", "Call off the move", ""], "")
	t.eq(card.line, "Packed 0/1, set up 0/1", "how far it's got")
	land.state.moves[id].by = KIM
	card = Selection.card(land.state, SAM, Selection.of_one("moves", id), true, Vector2(41.0, 40.0))
	t.eq(card.greyed, Hands.TOO_FAR_IN_BUILD, "someone else's, far from both ends")
	t.eq(Selection.card(land.state, SAM, Selection.of_one("moves", id), true, spot).greyed, "", "close by")
	crate = put({"what": "crate", "cell": AT + Vector2i(20, 0), "slots": Bag.empty(4)}, SAM)
	land.state.moves[id].ids = [crate]
	t.eq(Selection.card(land.state, SAM, Selection.of_one("moves", id), true, Vector2(41.0, 40.0)).greyed, "", "with something of mine in it, from anywhere")


func test_describe_covers_the_one_offs(t):
	begin()
	land.state.strings[5] = {"what": "string_lights", "from": 1, "to": 2, "by": KIM}
	var out := Selection.to_clear(land.state, SAM, Selection.of_one("strings", 5), true)
	t.ok(Selection.describe(out).contains("1 to come off"), Selection.describe(out))


# Jo marks a crate of Jo's and Sam plans its move: Jo's Clear marks is greyed, as the host would refuse it.
func test_marks_in_a_move_cant_be_cleared(t):
	begin()
	var crate := put({"what": "crate", "cell": AT, "slots": Bag.empty(4)}, JO)
	mark(crate, JO)
	var held := Selection.of_one("builds", crate)
	var card := Selection.card(land.state, JO, held, false, Vector2(41.0, 23.0))
	t.eq([card.button, card.greyed], ["Clear marks", ""], "Jo can clear Jo's mark")
	land.state.moves[90] = {"by": SAM, "ids": [crate], "ats": [], "off": Vector2i(0, 3), "pack": 1, "set_up": 1, "of": "Crate"}
	var out := Selection.to_clear(land.state, JO, held, false)
	t.eq([out.unmarks.ids, out.in_moves], [[], 1], "not while it's in a move")
	card = Selection.card(land.state, JO, held, false, Vector2(41.0, 23.0))
	t.eq([card.button, card.greyed], ["Clear marks", Shifting.CALL_OFF_FIRST], "")


# A planned move's card says whose it is and how far the work's got at each end.
func test_a_moves_card_says_whose_and_how_far(t):
	begin()
	var crate := put({"what": "shelves", "cell": AT, "slots": Bag.empty(8)}, KIM)
	var whole := Shifting.halves(Shifting.work(land.state, {"ids": [crate], "ats": []}))
	land.state.moves[90] = {"by": KIM, "ids": [crate], "ats": [], "off": Vector2i(0, 3), "pack": whole.x - 1, "set_up": whole.y, "of": "Shelves"}
	var card := Selection.card(land.state, SAM, Selection.of_one("moves", 90), true, Vector2(41.0, 23.0))
	t.eq(card.name, "Kim's move: %s" % Things.BUILDS.shelves.name, "")
	t.eq(card.line, "Packed 1/%d, set up 0/%d" % [whole.x, whole.y], "")
	t.eq(Selection.card(land.state, SAM, Selection.of_one("builds", crate), true, Vector2(41.0, 23.0)).line, "", "only a move has a second line")
