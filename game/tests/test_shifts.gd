extends "res://tests/helper.gd"

# Planned moves on the host: planning one, working at it from both ends, finishing it, and what holds it up, holds its
# place or calls it off. A 3x3 shed of Sam's at AT, with shelves holding wood and a roof, goes FAR along.

const AT := Vector2i(30, 20)
const FAR := Vector2i(20, 0)
const KIM := "Kim"
const BOX := Rect2i(AT, Vector2i(3, 3))
# Out of the shed's front, and out of the front of where it's going.
const BY_SHED := Vector2(31.5, 25.0)
const BY_LANDING := Vector2(51.5, 25.0)

var shelves: int


func begin() -> void:
	start([SAM, JO])
	land.traffic._until_next = [1e9, 1e9]
	for cell in land.state.wild.keys():
		if Rect2i(Vector2i(10, 10), Vector2i(60, 30)).has_point(cell):
			land.state.wild.erase(cell)
	land.state.wanted.clear()
	land.stand(SAM, BY_SHED)
	land.stand(JO, BY_LANDING)
	land.take_changes()


func put(build: Dictionary, by := SAM) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": build.merged({"left": 0, "by": by}, false)})
	land.take_changes()
	return id


func room(tiles: Rect2i, by := SAM) -> void:
	for cell in Plot.cells(tiles):
		land.state.floors[cell] = {"what": "timber_floor", "drew": by, "built": by}
		for side in Plot.SIDES:
			var edge := Edges.between(cell, cell + side)
			if not tiles.has_point(cell + side) and not land.state.walls.has(edge):
				land.state.walls[edge] = {"what": "timber_wall", "drew": by, "built": by}


func shed(at := AT) -> void:
	room(Rect2i(at, Vector2i(3, 3)))
	var slots := Bag.empty(8)
	Bag.put(slots, "wood", 5)
	shelves = put({"what": "shelves", "cell": at, "turn": 0, "slots": slots})
	for cell in Plot.cells(Rect2i(at, Vector2i(3, 3))):
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}


func ask(name: String, box := BOX, off := FAR) -> String:
	return land.request(name, "plan_move", Shifts.box_request(land.state, box, off))


func work(name: String, id: int) -> String:
	land._time += 1.0
	return land.request(name, "work_move", {"id": id})


func news_of(changes: Array, what: String) -> Array:
	return changes.filter(func(one): return one.do == what)


func test_a_shed_moved_by_two_one_at_each_end(t):
	begin()
	shed()
	var id: int = land.state.next_id
	t.eq(ask(SAM), "", "planned")
	var move: Dictionary = land.state.moves[id]
	# 21 pieces and the shelves' 5 hits make 26, a third is 9, and one slot has wood: 10 swings, 5 at each end.
	t.eq([move.by, move.ids, move.ats.size(), move.off, move.pack, move.set_up, move.of], [SAM, [shelves], 21, FAR, 5, 5, "22 things"], "")
	t.ok(not move.has("plans") and not move.has("wants"), "only what's kept")
	t.eq(land.state.next_id, id + 1, "numbered from the shared counter")
	var planned := news_of(land.take_changes(), "move_plan")
	t.eq(planned.size(), 1, "everyone hears of it")
	# Packing up where it is.
	for i in 5:
		t.eq(work(SAM, id), "", "")
	t.eq([land.state.moves[id].pack, land.state.moves[id].set_up], [0, 5], "Sam packs it up")
	var taps := news_of(land.take_changes(), "move_tap")
	t.eq(taps.size(), 5, "a tap a swing")
	t.eq([taps[0].by, taps[0].id], [SAM, id], "")
	t.ok(Plot.far_from(taps[0].at, BOX) < 0.01, "heard where it's packed")
	t.eq(work(SAM, id), Homestead.TOO_FAR, "nothing left to pack, and where it's going is too far")
	# Setting up where it's going.
	for i in 3:
		t.eq(work(JO, id), "", "")
	t.eq(land.state.moves[id].set_up, 2, "")
	land.take_changes()
	land._time += 1.0
	t.eq(land.request(JO, "work_move", {"id": id}), "", "")
	t.eq(land.request(JO, "work_move", {"id": id}), "", "too soon to swing again")
	t.eq(land.state.moves[id].set_up, 1, "and it didn't count")
	t.eq(work(JO, id), "", "the last swing")
	t.ok(not land.state.moves.has(id), "the move's done")
	t.ok(land.state.floors.has(AT + FAR) and not land.state.floors.has(AT), "the floors went")
	t.eq(land.state.builds[shelves].cell, AT + FAR, "the shelves went")
	t.eq(Bag.count(land.state.builds[shelves].slots, "wood"), 5, "with the wood")
	t.ok(land.state.roofs.has(AT + FAR) and not land.state.roofs.has(AT), "the roof went")
	var changes := land.take_changes()
	var moved := news_of(changes, "moved")
	t.eq(moved.size(), 1, "one moved note")
	t.eq(moved[0].off, FAR, "")
	t.ok(changes.filter(func(one): return one.do in ["build", "piece", "roof", "unroof"]).all(func(one): return one.get("moved", false)), "every change is flagged as part of the move")
	t.eq(changes.back(), {"do": "move_plan", "id": id, "move": null}, "and then it's gone")


func test_one_build_moved_with_what_rides_on_it(t):
	begin()
	var crate := put({"what": "crate", "cell": Vector2i(40, 26), "turn": 0, "slots": Bag.empty(4)})
	var radio := put(Tops.riding("wireless", {"on": crate, "at": Vector2(40.5, 26.5)}, 0))
	land.stand(SAM, Vector2(42.5, 28.5))
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "to": {"cell": Vector2i(44, 26), "turn": 1}}), "", "")
	var move: Dictionary = land.state.moves[id]
	t.eq([move.ids, move.ats, move.to, move.pack, move.set_up, move.of], [[crate], [], {"cell": Vector2i(44, 26), "turn": 1}, 1, 1, "Crate"], "")
	t.eq(work(SAM, id), "", "in reach of both: packing first")
	t.eq([land.state.moves[id].pack, land.state.moves[id].set_up], [0, 1], "")
	t.eq(work(SAM, id), "", "")
	t.ok(not land.state.moves.has(id), "")
	t.eq([land.state.builds[crate].cell, land.state.builds[crate].turn], [Vector2i(44, 26), 1], "")
	t.eq(land.state.builds[radio].on, crate, "the radio's still on it")
	t.ok(Plot.box_of(land.state.builds[crate]).far_from(land.state.builds[radio].at) < 0.01, "where it went")


func test_what_cant_be_planned(t):
	begin()
	shed()
	t.eq(ask(SAM, BOX, Vector2i.ZERO), Homestead.NONSENSE, "going nowhere")
	var asked := Shifts.box_request(land.state, BOX, FAR)
	asked.pieces += 1
	t.eq(land.request(SAM, "plan_move", asked), Shifting.CHANGED, "a piece more than the host sees")
	asked = Shifts.box_request(land.state, BOX, FAR)
	asked.ids = PackedInt32Array()
	t.eq(land.request(SAM, "plan_move", asked), Shifting.CHANGED, "a build fewer")
	asked = Shifts.box_request(land.state, BOX, FAR)
	asked.ids = [shelves]
	t.eq(land.request(SAM, "plan_move", asked), "", "as a plain list too")
	land.state.moves.clear()
	t.eq(land.request(SAM, "plan_move", {"ids": [shelves], "ats": [Edges.of_cell(AT)], "off": FAR}), Homestead.NONSENSE, "two things go in a box")
	t.eq(land.request(SAM, "plan_move", {"ids": [shelves], "ats": [], "off": FAR, "to": {"cell": AT, "turn": 0}}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "plan_move", {"ids": [], "ats": [Edges.of_cell(AT)], "to": {"cell": AT, "turn": 0}}), Homestead.NONSENSE, "only a build goes by its ghost")
	t.eq(land.request(SAM, "plan_move", {"ids": [shelves], "ats": [], "to": {"cell": AT, "turn": 0}}), Homestead.NONSENSE, "where it is already")
	t.eq(land.request(SAM, "plan_move", {"box": BOX, "ids": [], "pieces": 21}), Homestead.NONSENSE, "")
	t.eq(land.request(JO, "plan_move", Shifts.box_request(land.state, BOX, FAR)), "", "a friend's shed")
	land.state.moves.clear()
	land.state.builds[33333] = {"what": "crate", "cell": AT + FAR + Vector2i(1, 1), "turn": 0, "left": 0, "by": SAM, "slots": Bag.empty(4)}
	t.eq(ask(SAM), Homestead.NOT_CLEAR, "something where it's going")
	land.state.builds.erase(33333)
	t.eq(ask(SAM), "", "")
	t.eq(ask(SAM), Shifting.ALREADY, "twice")
	t.eq(ask(SAM, BOX, FAR + Vector2i.DOWN), Shifting.ALREADY, "two moves of the same thing")


func test_as_many_moves_as_one_person_can_plan(t):
	begin()
	var crates := []
	for i in Shifting.MOST_EACH + 1:
		crates.append(put({"what": "crate", "cell": Vector2i(12 + i * 2, 12), "turn": 0, "slots": Bag.empty(4)}, SAM if i < Shifting.MOST_EACH else JO))
	for i in Shifting.MOST_EACH:
		t.eq(land.request(SAM, "plan_move", {"ids": [crates[i]], "ats": [], "off": Vector2i.DOWN}), "", "")
	land.state.marks[crates.back()] = {"by": JO}
	t.eq(land.request(SAM, "plan_move", {"ids": [crates.back()], "ats": [], "off": Vector2i.DOWN}), Shifting.TOO_MANY, "")
	t.eq(land.request(JO, "plan_move", {"ids": [crates.back()], "ats": [], "off": Vector2i.DOWN}), "", "a friend can still plan theirs")


func test_a_planned_move_holds_its_place(t):
	begin()
	shed()
	t.eq(ask(SAM), "", "")
	land.stand(SAM, BY_LANDING)
	give(SAM, {"wood": 100, "sticks": 100, "planks": 100, "stone": 100})
	var landing := AT + FAR + Vector2i(1, 1)
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": landing, "turn": 0}), Homestead.PLANNED, "nothing goes up where it's landing")
	t.eq(land.request(SAM, "want", {"what": "crate", "cell": landing, "turn": 0}), Homestead.PLANNED, "nor is planned there")
	t.eq(land.request(SAM, "plan_these", {"what": "stone_floor", "places": [Edges.of_cell(landing)]}), Homestead.PLANNED, "nor a floor")
	t.eq(land.request(SAM, "plan_these", {"what": "timber_wall", "places": [Edges.between(landing, landing + Vector2i.RIGHT)]}), Homestead.PLANNED, "nor a wall inside it")
	t.eq(land.request(SAM, "plan_these", {"what": "stone_floor", "places": [Edges.of_cell(landing + Vector2i(5, 0)), Edges.of_cell(landing)]}), "", "what's beside it is fine")
	t.ok(not land.state.plans.has(Edges.of_cell(landing)), "and only that's planned")
	var other := put({"what": "crate", "cell": AT + FAR + Vector2i(0, 5), "turn": 0, "slots": Bag.empty(4)})
	t.eq(land.request(SAM, "move", {"id": other, "cell": landing, "turn": 0}), Homestead.PLANNED, "nor is anything moved there")
	t.eq(land.request(SAM, "plan_move", {"ids": [other], "ats": [], "to": {"cell": landing, "turn": 0}}), Homestead.PLANNED, "nor planned to go there")
	land.stand(SAM, BY_SHED)
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": AT + Vector2i(1, 1), "turn": 0}), Shifting.MOVE_HERE, "nothing new on a floor that's moving")
	t.eq(land.request(SAM, "plan_these", {"what": "stone_floor", "places": [Edges.of_cell(AT + Vector2i(1, 1))]}), Shifting.MOVE_HERE, "nor a plan for one")
	t.eq(land.request(SAM, "take_down", {"id": shelves}), Shifting.CALL_OFF_FIRST, "")
	t.eq(land.request(SAM, "take_piece", {"at": Edges.between(AT, AT + Vector2i.UP)}), Shifting.CALL_OFF_FIRST, "")
	t.eq(land.request(SAM, "unroof", {"at": AT}), Shifting.CALL_OFF_FIRST, "")
	t.eq(land.request(SAM, "move", {"id": shelves, "cell": AT + Vector2i(0, 5), "turn": 0}), Shifting.ALREADY, "")
	var drive := put({"what": "driveway", "cell": Vector2i(40, 0), "turn": 0})
	t.eq(land.request(SAM, "plan_move", {"ids": [drive], "ats": [], "off": Vector2i(2, 0)}), "", "a piece of car park on its own")
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": [Vector2i(42, 0)], "plan": true}), Homestead.PLANNED, "no driveway laid where it's going")
	# Nothing grows back where it's landing.
	var cells := Plot.cells(Rect2i(AT + FAR, Vector2i(3, 3)))
	for night in 40:
		land._grow_overnight()
	t.ok(cells.all(func(cell): return not land.state.wild.has(cell)), "")


# A roof put on next door would join the moving shed's roof, and then neither could come off and the move couldn't go.
func test_no_roof_joins_one_thats_moving(t):
	begin()
	shed()
	room(Rect2i(AT + Vector2i(3, 0), Vector2i(3, 3)), JO)
	t.eq(ask(SAM), "", "")
	land.stand(JO, BY_SHED + Vector2(3.0, 0.0))
	give(JO, {"planks": 100})
	t.eq(land.request(JO, "roof", {"at": AT + Vector2i(4, 1), "what": "gable", "of": "planks", "turn": 0}), Shifting.MOVE_HERE, "next door's roof would touch it")
	t.ok(not land.state.roofs.has(AT + Vector2i(4, 1)), "")
	land.state.roofs.clear()
	give(SAM, {"planks": 100})
	t.eq(land.request(SAM, "roof", {"at": AT + Vector2i(1, 1), "what": "gable", "of": "planks", "turn": 0}), Shifting.MOVE_HERE, "nor a new roof over the moving shed")


func test_no_string_hung_from_whats_moving(t):
	begin()
	shed()
	t.eq(ask(SAM), "", "")
	give(SAM, {"grass": 10})
	var inside := Edges.between(AT + Vector2i(-1, 1), AT + Vector2i(0, 1))
	var outside := Edges.between(AT + Vector2i(2, 1), AT + Vector2i(3, 1))
	t.eq(land.request(SAM, "hang", {"what": "string_lights", "from": inside, "to": outside}), Shifting.MOVE_HERE, "")
	t.ok(land.state.strings.is_empty(), "")


func test_nothing_new_goes_on_a_moving_table(t):
	begin()
	var table := put({"what": "crate", "cell": Vector2i(40, 26), "turn": 0, "slots": Bag.empty(4)})
	land.stand(SAM, Vector2(42.5, 28.5))
	give(SAM, {"wireless": 1})
	var slot: int = land.state.people[SAM].bar.find_custom(func(one): return one != null and one.item == "wireless")
	var radio := {"slot": slot, "cell": Vector2i(40, 26), "turn": 0, "at": Vector2(40.5, 26.5), "angle": 0, "on": table}
	t.eq(land.request(SAM, "plan_move", {"ids": [table], "ats": [], "off": Vector2i(3, 0)}), "", "")
	t.eq(land.request(SAM, "set_down", radio), Shifting.MOVE_HERE, "nothing new goes onto a table that's moving")
	land.state.moves.clear()
	t.eq(land.request(SAM, "set_down", radio), "", "once it's called off")


func test_someone_standing_where_it_lands_makes_it_wait(t):
	begin()
	var crate := put({"what": "crate", "cell": Vector2i(40, 26), "turn": 0, "slots": Bag.empty(4)})
	land.stand(SAM, Vector2(42.5, 29.5))
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "off": Vector2i(2, 0)}), "", "")
	land.staff.walkers.append({"name": KIM, "id": 1, "at": Vector2(42.5, 26.5), "doing": "stock", "way": []})
	t.eq(work(SAM, id), "", "")
	t.eq(work(SAM, id), Homestead.SOMEONE_THERE, "staff stand in the way")
	t.ok(land.state.moves.has(id), "and the job waits")
	land.staff.walkers.clear()
	land.traffic.shoppers.append({"id": 9, "at": Vector2(42.5, 26.5), "doing": "shopping", "way": []})
	t.eq(work(SAM, id), Homestead.SOMEONE_THERE, "a driver on foot too")
	land.traffic.shoppers.clear()
	t.eq(work(SAM, id), "", "then it goes")
	t.eq(land.state.builds[crate].cell, Vector2i(42, 26), "")
	t.ok(not land.state.moves.has(id), "")


func test_a_seat_in_use_holds_it_up_when_the_works_done(t):
	begin()
	var bench := put({"what": "bench", "cell": Vector2i(40, 26), "turn": 0})
	land.stand(SAM, Vector2(42.5, 29.5))
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", {"ids": [bench], "ats": [], "off": Vector2i(0, 4)}), "", "")
	land.state.visitors_on = {bench: [0]}
	t.eq(work(SAM, id), "", "")
	t.eq(work(SAM, id), Homestead.SITTING, "")
	land.state.visitors_on = {}
	t.eq(work(SAM, id), "", "")
	t.eq(land.state.builds[bench].cell, Vector2i(40, 30), "")



func test_calling_one_off(t):
	begin()
	shed()
	var id: int = land.state.next_id
	t.eq(ask(SAM), "", "")
	land.stand(JO, Vector2(80.5, 5.5))
	t.eq(land.request(JO, "call_off_move", {"id": id}), Homestead.TOO_FAR, "a friend from far off")
	land.stand(JO, BY_LANDING)
	t.eq(land.request(JO, "call_off_move", {"id": id}), "", "or from close by where it's going")
	t.ok(not land.state.moves.has(id), "")
	id = land.state.next_id
	t.eq(ask(SAM), "", "")
	land.stand(SAM, Vector2(80.5, 5.5))
	t.eq(land.request(SAM, "call_off_move", {"id": id}), "", "my own from anywhere")
	t.ok(not land.state.moves.has(id), "")
	# Jo's crate in Sam's move, marked for Sam.
	var crate := put({"what": "crate", "cell": AT + Vector2i(2, 2), "turn": 0, "slots": Bag.empty(4)}, JO)
	land.state.marks[crate] = {"by": JO}
	id = land.state.next_id
	t.eq(ask(SAM), "", "")
	land.stand(JO, Vector2(80.5, 5.5))
	t.eq(land.request(JO, "call_off_move", {"id": id}), "", "something of mine's in it")
	t.eq(land.request(JO, "call_off_move", {"id": id}), Homestead.GONE, "")


func test_it_goes_if_something_in_it_goes(t):
	begin()
	shed()
	var id: int = land.state.next_id
	t.eq(ask(SAM), "", "")
	land.take_changes()
	land.change({"do": "build", "id": shelves, "build": null})
	t.ok(not land.state.moves.has(id), "")
	var changes := land.take_changes()
	t.eq(news_of(changes, "move_off"), [{"do": "move_off", "id": id, "of": "22 things"}], "and everyone's told")
	t.eq(Shifting.OFF % "22 things", "The move of 22 things is off: something in it went", "")
	shed(AT + Vector2i(0, 8))
	id = land.state.next_id
	t.eq(ask(SAM, Rect2i(AT + Vector2i(0, 8), Vector2i(3, 3))), "", "")
	land.change({"do": "piece", "at": Edges.of_cell(AT + Vector2i(1, 9)), "piece": null})
	t.ok(not land.state.moves.has(id), "a piece of it too")


func test_moves_are_saved_and_go_to_someone_joining(t):
	begin()
	shed()
	var id: int = land.state.next_id
	t.eq(ask(SAM), "", "")
	var saved := land.saved()
	var back := Homestead.new(saved.state, saved.today)
	t.eq(back.state.moves, land.state.moves, "kept")
	var welcome := {"player": JO, "position": Vector2.ZERO, "facing": 0.0, "state": back.state, "party": "", "steam_host": "", "is_new": false}
	var heard: Dictionary = Messages.open(Messages.pack("welcome", welcome), Messages.FROM_HOST)
	t.eq(heard.state.moves, land.state.moves, "in the state a friend joining is sent")
	var file := {"format": Session.SAVE_FORMAT, "saved_at": 0.0, "state": saved.state, "today": saved.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}
	t.ok(Session._is_usable(file), "the save opens")
	file.state = saved.state.merged({"moves": []}, true)
	t.ok(not Session._is_usable(file), "but not with moves that aren't")


func test_old_saves_and_bad_moves(t):
	begin()
	shed()
	var saved := land.saved()
	saved.state.erase("moves")
	t.eq(Homestead.new(saved.state, saved.today).state.moves, {}, "an old save has none")
	var id: int = land.state.next_id
	t.eq(ask(SAM), "", "")
	saved = land.saved()
	var good: Dictionary = saved.state.moves[id]
	saved.state.moves[id + 1] = good.merged({"ids": [4242]}, true)
	saved.state.moves[id + 2] = good.merged({"off": Vector2i.ZERO}, true)
	saved.state.moves[id + 3] = good.merged({"by": 7}, true)
	saved.state.moves[id + 4] = "x"
	saved.state.moves["y"] = good
	var single := {"by": SAM, "ids": [shelves], "ats": [], "to": {"cell": Vector2i(12, 30), "turn": 0}, "pack": 1, "set_up": 1, "of": "Shelves"}
	saved.state.moves[id + 5] = single
	saved.state.moves[id + 6] = single.merged({"to": {"cell": "here"}}, true)
	saved.state.next_id = id
	var back := Homestead.new(saved.state, saved.today)
	t.eq(back.state.moves.keys(), [id], "only the good one: the same shelves can't be in two")
	t.ok(back.state.next_id > id, "")


func test_old_land_moves_its_moves(t):
	var state := {"plot_size": Plot.FIRST_SIZE, "moves": {5: {"ids": [1], "ats": [Vector2i(3, 3), Vector2i(4, 3)], "off": Vector2i(2, 0)}, 6: {"ids": [2], "ats": [], "to": {"cell": Vector2i(4, 4), "turn": 0, "at": Vector2(4.5, 4.5)}}}}
	var by := OldLand.moves_by(state)
	OldLand.grow(state)
	t.eq(state.moves[5].ats, [Vector2i(3, 3) + by * 2, Vector2i(4, 3) + by * 2], "")
	t.eq(state.moves[5].off, Vector2i(2, 0), "")
	t.eq(state.moves[6].to.cell, Vector2i(4, 4) + by, "")
	t.eq(state.moves[6].to.at, Vector2(4.5, 4.5) + Vector2(by), "")


func test_the_biggest_request_fits(t):
	var ids := PackedInt32Array()
	for i in Shifting.MOST:
		ids.append(2000000000 + i)
	var body := {"action": "plan_move", "args": {"box": Rect2i(Vector2i(0, -2), Plot.SIZE + Vector2i(0, 2)), "ids": ids, "pieces": Shifting.MOST, "off": -Plot.SIZE}}
	var size := Messages.pack("request", body).size()
	print("  the biggest plan_move request is %d bytes" % size)
	t.ok(Messages.fits("request", body), "%d bytes" % size)
	t.ok(size < 2048, "")
	var opened: Variant = Messages.open(Messages.pack("request", body), Messages.FROM_PLAYER)
	t.eq(opened, body, "and a host opens it")


func test_moved_is_heard_once_where_it_lands(t):
	begin()
	shed()
	var news := {"do": "moved", "by": SAM, "ids": [shelves], "ats": [Edges.of_cell(AT - FAR)], "off": FAR, "moved": true}
	var at: Variant = LandSounds.moved_at(land.state, news)
	# The shelves' middle and the floor's, where it went.
	t.ok(at is Vector2 and at.distance_to((Plot.middle_of(land.state.builds[shelves]) + Vector2(AT) + Vector2(0.5, 0.5)) / 2.0) < 0.01, str(at))


# A pile in a move that's emptied and goes drops out of the move, and the rest still moves. A move of only that goes.
func test_a_pile_emptied_mid_move_drops_out(t):
	begin()
	shed()
	var pile := put({"what": "pile", "cell": AT + Vector2i(2, 2), "turn": 0, "slots": [{"item": "wood", "count": 3}]})
	var id: int = land.state.next_id
	t.eq(ask(SAM), "", "")
	t.ok(land.state.moves[id].ids.has(pile), "the pile's in it")
	var was: Dictionary = land.state.moves[id].duplicate(true)
	land.take_changes()
	land.set_build(pile, {"slots": Bag.empty(1)})
	t.ok(not land.state.builds.has(pile), "picked up, the pile's gone")
	t.ok(land.state.moves.has(id), "the move stays")
	t.eq(land.state.moves[id].ids, [shelves], "without the pile")
	t.eq([land.state.moves[id].pack, land.state.moves[id].set_up, land.state.moves[id].ats.size()], [was.pack, was.set_up, was.ats.size()], "and nothing else changes")
	var changes := land.take_changes()
	t.eq(news_of(changes, "move_off"), [], "it isn't called off")
	t.eq(news_of(changes, "move_plan").size(), 1, "everyone hears of it again")
	var lone := put({"what": "pile", "cell": Vector2i(40, 26), "turn": 0, "slots": [{"item": "wood", "count": 3}]})
	land.stand(SAM, Vector2(42.5, 28.5))
	id = land.state.next_id
	t.eq(land.request(SAM, "plan_move", {"ids": [lone], "ats": [], "off": Vector2i(2, 0)}), "", "")
	land.take_changes()
	land.set_build(lone, {"slots": Bag.empty(1)})
	t.ok(not land.state.moves.has(id), "nothing's left, so the move goes")
	t.eq(news_of(land.take_changes(), "move_off").size(), 1, "with a note")


# Jo marks a crate of Jo's, and Sam plans its move: Jo can't clear the mark till the move's called off.
func test_unmarking_whats_in_a_move_is_refused(t):
	begin()
	var crate := put({"what": "crate", "cell": Vector2i(52, 26), "turn": 0, "slots": Bag.empty(4)}, JO)
	t.eq(land.request(JO, "mark", {"ids": [crate], "ats": []}), "", "Jo marks it")
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "off": Vector2i(0, 2)}), "", "Sam plans its move")
	t.eq(land.request(JO, "unmark", {"ids": [crate], "ats": []}), Shifting.CALL_OFF_FIRST, "")
	t.ok(land.state.marks.has(crate), "the mark stays")
	t.eq(land.request(JO, "call_off_move", {"id": id}), "", "")
	t.eq(land.request(JO, "unmark", {"ids": [crate], "ats": []}), "", "once it's called off")
	t.ok(not land.state.marks.has(crate), "")


# Where a move's landing, nothing's dug, planted or dropped, and nothing's spilled there.
func test_a_landing_is_kept_clear(t):
	begin()
	var crate := put({"what": "crate", "cell": Vector2i(40, 26), "turn": 0, "slots": Bag.empty(4)})
	var to := Vector2i(43, 26)
	land.state.soil[to + Vector2i(1, 0)] = {"what": ""}
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "off": Vector2i(3, 0)}), "", "")
	t.eq(land.request(SAM, "plan_move", {"ids": [put({"what": "crate", "cell": Vector2i(40, 30), "turn": 0, "slots": Bag.empty(4)})], "ats": [], "off": Vector2i(4, 0)}), "", "")
	t.eq(Farming.why_not_till(land.state, to), Shifting.MOVE_HERE, "no digging")
	land.stand(SAM, Vector2(to) + Vector2(0.5, 1.5))
	give(SAM, {"radish_seeds": 1, "wood": 5})
	var bar: Array = land.state.people[SAM].bar
	var seeds: int = bar.find_custom(func(one): return one != null and one.item == "radish_seeds")
	land.state.soil[to] = {"what": ""}
	land._time += 1.0
	t.eq(land.request(SAM, "tend", {"cell": to, "slot": seeds}), Shifting.MOVE_HERE, "no planting")
	land.state.soil.erase(to)
	var wood: int = bar.find_custom(func(one): return one != null and one.item == "wood")
	t.ok(land.request(SAM, "drop", {"cell": to, "slot": wood, "many": 1}) != "", "no dropping")
	t.ok(not land._spill_spots(SAM, {"wood": 1}).values().has(to), "nothing spilled there")
	land.stand(SAM, Vector2(44.5, 30.5))
	t.ok(not land._spill_spots(SAM, {"wood": 1}).values().has(Vector2i(44, 30)), "nor where the other lands")
	for spot in Trips.spill_plan(land.state, to, "wood", 1, {}):
		t.ok(spot.cell != to, "staff don't spill there either")


# Someone standing where a move lands doesn't stop it being planned; it waits for them at the finish.
func test_someone_standing_there_doesnt_stop_planning(t):
	begin()
	var crate := put({"what": "crate", "cell": Vector2i(40, 26), "turn": 0, "slots": Bag.empty(4)})
	land.stand(JO, Vector2(42.5, 26.5))
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "off": Vector2i(2, 0)}), "", "planned")
	t.eq(land.request(SAM, "plan_move", {"ids": [put({"what": "crate", "cell": Vector2i(40, 30), "turn": 0, "slots": Bag.empty(4)})], "ats": [], "to": {"cell": Vector2i(42, 26), "turn": 0}}), Homestead.PLANNED, "")
