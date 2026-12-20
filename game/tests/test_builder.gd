extends "res://tests/building_land.gd"

# The builder: my character walks to each job on the list and swings the hammer, asking the host as each blow lands. The
# host here is a real Homestead. Each PC is a small stand-in that asks it straight away, and can hold answers back.

const STEP := 0.05


# Just what the worker moves and shows.
class Body:
	extends RefCounted
	var spot := Vector2.ZERO
	var facing := 0.0
	var held := ""
	var held_count := 0
	var work := ""
	var pace := 1.0


# One player's PC, asking the host on the same machine.
class PC:
	extends RefCounted
	signal answered(action: String, why: String)
	var land: Homestead
	var me: String
	var answer_tag := ""
	var asked: Array[Dictionary] = []
	# Answers kept back, [action, why, tag], until let go.
	var holding := false
	var held: Array = []
	# Tags whose answers never come.
	var losing: Array = []
	var state: Dictionary:
		get:
			return land.state

	func _init(on: Homestead, name: String) -> void:
		land = on
		me = name

	func ask(action: String, args := {}, tag := "") -> bool:
		asked.append({"action": action, "args": args, "tag": tag})
		var why := land.request(me, action, args)
		if tag in losing:
			return true
		if holding:
			held.append([action, why, tag])
			return true
		answer_tag = tag
		answered.emit(action, why)
		return true

	func let_go() -> void:
		var all := held.duplicate()
		held.clear()
		for one in all:
			answer_tag = one[2]
			answered.emit(one[0], one[1])

	func jobs_asked() -> Array:
		return asked.filter(func(one): return one.tag.begins_with("job:"))

	func headings() -> Array:
		return asked.filter(func(one): return one.action == "heading").map(func(one): return one.args)


# [worker, pc, body] for each player working.
var crew: Array = []
var _blocked: Obstacles


func hire(name: String) -> Array:
	var pc := PC.new(land, name)
	var body := Body.new()
	body.spot = land.spot_of(name)
	var worker := Builder.new(pc, body, func(): return _blocked)
	pc.answered.connect(func(_action, why):
		if pc.answer_tag.begins_with("job:"):
			worker.hear(pc.answer_tag, why))
	var one := [worker, pc, body]
	crew.append(one)
	_blocked = Plot.blocked(land.state)
	return one


# Time passes for everyone, and the host's news reaches each worker, as it does in main.
func work(seconds: float, in_build := true, until := Callable()) -> void:
	for i in ceili(seconds / STEP):
		for one in crew:
			one[0].step(STEP, in_build)
			land.stand(one[1].me, one[2].spot)
		land._time += STEP
		var news := land.take_changes()
		if not news.is_empty():
			_blocked = Plot.blocked(land.state)
		for change in news:
			for one in crew:
				one[0].heard(change, in_build)
		if until.is_valid() and until.call():
			return


func piece_jobs(worker: Builder, from := Vector2(20.5, 4.5)) -> void:
	var batch := []
	for at in land.state.plans:
		batch.append({"kind": Jobs.PIECE, "place": {"at": at}})
	worker.jobs.add_batch(land.state, batch, from)


func all_planks() -> int:
	return land.state.people.values().reduce(func(sum, person): return sum + Carry.count(person, "planks"), 0)


# Floors already down, for walls to go on.
func floor_under(cells: Array) -> void:
	for cell in cells:
		raise("timber_floor", Edges.of_cell(cell))
	land.take_changes()


func room(corner: Vector2i, name := SAM) -> void:
	draw("timber_floor", Edges.of_cell(corner), Edges.of_cell(corner + Vector2i(1, 1)), true, name)
	draw("timber_wall", Edges.of_cell(corner), Edges.of_cell(corner + Vector2i(1, 1)), true, name)


func test_builds_a_room_from_a_list(t):
	begin()
	room(Vector2i(14, 8))
	var cost := 0
	for at in land.state.plans:
		cost += Things.PIECES[land.state.plans[at].what].cost.get("planks", 0)
	give(SAM, {"planks": 60})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	t.eq(sam[0].jobs.list.size(), 12, "4 floors and 8 walls")
	work(120.0, true, func(): return sam[0].jobs.list.is_empty())
	work(STEP)
	t.eq(land.state.plans.size(), 0, "all built")
	t.eq(60 - all_planks(), cost, "paid for once each")
	t.eq(sam[2].work, "", "and stands where it finished")


func test_two_workers_pay_once(t):
	begin()
	room(Vector2i(14, 8))
	var cost := 0
	for at in land.state.plans:
		cost += Things.PIECES[land.state.plans[at].what].cost.get("planks", 0)
	give(SAM, {"planks": 60})
	give(JO, {"planks": 60})
	var sam := hire(SAM)
	var jo := hire(JO)
	piece_jobs(sam[0])
	piece_jobs(jo[0], Vector2(17.5, 11.5))
	work(120.0, true, func(): return sam[0].jobs.list.is_empty() and jo[0].jobs.list.is_empty())
	t.eq(land.state.plans.size(), 0, "")
	t.eq(120 - all_planks(), cost, "each piece paid for once, between them")


func test_short_waits_and_moves_on(t):
	begin()
	floor_under([Vector2i(14, 8), Vector2i(14, 10)])
	draw("stone_wall", Edges.between(Vector2i(14, 8), Vector2i(15, 8)))
	draw("timber_wall", Edges.between(Vector2i(14, 10), Vector2i(15, 10)))
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0], Vector2(14.5, 7.5))
	t.eq(Things.PIECES[land.state.plans[sam[0].jobs.list[0].place.at].what].name, "Stone wall", "the stone one first")
	work(30.0, true, func(): return land.state.plans.size() == 1)
	t.eq(land.state.plans.size(), 1, "the timber one went up")
	work(STEP)
	t.eq(sam[0].jobs.list.size(), 1, "")
	t.ok(sam[0].jobs.list[0].why.begins_with("Needs "), "the stone one waits: %s" % sam[0].jobs.list[0].why)
	t.ok(not sam[1].jobs_asked().any(func(one): return one.args.get("at") == sam[0].jobs.list[0].place.at), "and never asked the host")


func test_holds_a_hammer_while_swinging(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(23, 6)))
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	var was_swinging := false
	for i in 100:
		sam[2].held = Things.WATERING_CAN
		sam[2].work = ""
		work(STEP)
		if sam[2].work == "hammer":
			was_swinging = true
			t.eq(sam[2].held, Things.HAMMER, "a hammer, whatever's picked")
			t.eq(sam[2].held_count, 1, "")
			t.near(sam[2].pace, Homestead.swing_seconds(land.state.people[SAM], land.state.hour), "")
			break
	t.ok(was_swinging, "")


func test_answers_go_to_their_own_job(t):
	begin()
	var a := Edges.between(Vector2i(20, 4), Vector2i(20, 5))
	floor_under([Vector2i(20, 4), Vector2i(17, 8)])
	draw("timber_wall", a)
	draw("timber_wall", Edges.between(Vector2i(17, 8), Vector2i(18, 8)))
	give(SAM, {"planks": 10})
	# Jo's in the way of the first.
	land.stand(JO, Edges.middle(a))
	var sam := hire(SAM)
	piece_jobs(sam[0], Vector2(20.5, 4.5))
	var first: Dictionary = sam[0].jobs.list[0]
	t.eq(first.place.at, a, "")
	sam[1].holding = true
	work(10.0, true, func(): return not sam[1].jobs_asked().is_empty())
	var tag: String = sam[1].jobs_asked()[0].tag
	# Something else holds it up meanwhile, and the worker moves on.
	first.why = Homestead.CLEAR_IT
	work(10.0, true, func(): return sam[1].jobs_asked().any(func(one): return one.tag != tag))
	first.why = ""
	sam[1].let_go()
	t.eq(first.why, Homestead.SOMEONE_THERE, "the late answer marks the job it was for")
	t.ok(sam[0].jobs.list.all(func(job): return job == first or job.why == ""), "not the one being done now")


# Review Focus 1.
func test_a_lost_answer_doesnt_shift_the_rest(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(18, 8)))
	var b := Edges.between(Vector2i(16, 8), Vector2i(16, 9))
	floor_under([Vector2i(16, 8)])
	draw("timber_wall", b)
	draw("timber_floor", Edges.of_cell(Vector2i(14, 8)))
	give(SAM, {"planks": 10})
	land.stand(JO, Edges.middle(b))
	var sam := hire(SAM)
	piece_jobs(sam[0], Vector2(19.5, 8.5))
	t.eq(sam[0].jobs.list.map(func(job): return job.place.at), [Edges.of_cell(Vector2i(18, 8)), Edges.of_cell(Vector2i(14, 8)), b], "floors first")
	sam[1].losing = ["job:%d" % sam[0].jobs.list[0].serial]
	work(60.0, true, func(): return sam[0].jobs.list.size() == 1 and sam[0].jobs.list[0].why != "")
	t.eq(land.state.plans.keys(), [b], "both floors went down")
	t.eq(sam[0].jobs.list[0].why, Homestead.SOMEONE_THERE, "and the wall's own answer marked the wall")


func test_heading_answers_never_mark_a_job(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(18, 8)))
	var sam := hire(SAM)
	piece_jobs(sam[0])
	sam[0].hear("heading", Homestead.GONE)
	sam[0].hear("job:999", Homestead.GONE)
	sam[0].hear("", Homestead.GONE)
	t.eq(sam[0].jobs.list[0].why, "", "")


func test_take_over_stops_at_once(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(10, 12)))
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(0.5)
	t.eq(sam[0].doing(), {sam[0].jobs.list[0].serial: Jobs.WALKING}, "on the way")
	var at: Vector2 = sam[2].spot
	sam[0].take_over()
	t.eq(sam[2].work, "", "")
	t.eq(sam[1].headings().back(), {}, "friends see I've stopped")
	work(2.0, false)
	t.eq(sam[2].spot, at, "stays stopped out of build mode")
	t.eq(sam[0].jobs.list.size(), 1, "the list kept")
	work(0.5, true)
	t.ok(sam[2].spot != at, "back in build mode, on it goes")


# Walking takes over from the worker every step. With no job of its own on, that leaves whatever I'm swinging alone, so I
# go on chopping as I walk, and everyone sees it. A hammer it was swinging still stops.
func test_taking_over_leaves_my_own_swing_alone(t):
	begin()
	var sam := hire(SAM)
	sam[2].work = "axe"
	work(1.0, false)
	t.eq(sam[2].work, "axe", "standing, with nothing on the list")
	sam[0].take_over()
	t.eq(sam[2].work, "axe", "walking off")
	work(1.0, false)
	t.eq(sam[2].work, "axe", "no jobs")
	sam[0].idle = Builder.IDLE_STOP
	work(STEP, false)
	t.eq(sam[2].work, "axe", "idle")
	draw("timber_floor", Edges.of_cell(Vector2i(23, 6)))
	give(SAM, {"planks": 2})
	sam[0].touched()
	sam[2].work = ""
	piece_jobs(sam[0])
	work(5.0, true, func(): return sam[2].work == "hammer")
	t.eq(sam[2].work, "hammer", "on a job")
	sam[0].take_over()
	t.eq(sam[2].work, "", "its hammer stops")


func test_stops_when_passed_out(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(10, 12)))
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(0.5)
	land.set_person(SAM, {"out": {"at": sam[2].spot}})
	var at: Vector2 = sam[2].spot
	work(1.0)
	t.eq(sam[2].spot, at, "out cold")
	t.eq(sam[1].headings().back(), {}, "")
	land.set_person(SAM, {"out": {}, "asleep": true})
	work(1.0)
	t.eq(sam[2].spot, at, "asleep")


func test_cant_get_there_waits_for_the_land(t):
	begin()
	var cell := Vector2i(12, 12)
	# A room with no door, with the plan in the middle, out of reach from outside.
	for x in range(cell.x - 3, cell.x + 4):
		for y in range(cell.y - 3, cell.y + 4):
			if Vector2i(x, y) != cell:
				raise("timber_floor", Edges.of_cell(Vector2i(x, y)))
	for at in Pieces.laid("timber_wall", Edges.of_cell(cell - Vector2i(3, 3)), Edges.of_cell(cell + Vector2i(3, 3)), true):
		raise("timber_wall", at)
	t.eq(draw("timber_floor", Edges.of_cell(cell)), "", "planned inside")
	land.take_changes()
	_blocked = null
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(1.0)
	t.eq(sam[0].jobs.list[0].why, Jobs.CANT_GET_THERE, "")
	work(Builder.RETRY_SECONDS + 1.0)
	t.eq(sam[0].jobs.list[0].why, Jobs.CANT_GET_THERE, "never on the timer")
	sam[0].heard({"do": "piece", "at": Edges.between(cell, cell + Vector2i.DOWN), "piece": null}, true)
	t.eq(sam[0].jobs.list[0].why, "", "but when the land changes")


func test_a_stuck_walk_gives_up(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(10, 4)))
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(0.3)
	t.ok(sam[0]._route != null, "on the way")
	# Something steps across the way that finding a way doesn't know about, as a crowd of people can: only bumping into it
	# shows it's there, so finding the way again finds the same way.
	var crowd := Plot.blocked(land.state)
	crowd.boxes[-1] = Box.of_rect(Rect2(18.0, -40.0, 1.0, Plot.SIZE.y + 80.0))
	_blocked = crowd
	work(5.0, true, func(): return sam[0].jobs.list[0].why != "")
	t.eq(sam[0].jobs.list[0].why, Jobs.CANT_GET_THERE, "no way round them")
	t.ok(sam[2].spot.x > 18.9, "never walked through them: %s" % sam[2].spot)
	t.eq(sam[2].work, "", "")


# Review Focus 5.
func test_turning_mid_walk_keeps_the_route(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(10, 12)))
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(0.5)
	var route: Route = sam[0]._route
	t.ok(route != null, "walking")
	var was := Iso.turn
	Iso.turn = 2
	Iso.eighth = 0.5
	work(0.5)
	t.ok(sam[0]._route == route, "the same way, in tiles")
	Iso.turn = was
	Iso.eighth = 0.0
	work(30.0, true, func(): return sam[0].jobs.list.is_empty())
	t.ok(sam[0].jobs.list.is_empty(), "and it got there")


func test_heading_follows_the_job(t):
	begin()
	var floor := Edges.of_cell(Vector2i(14, 8))
	draw("timber_floor", Edges.of_cell(Vector2i(14, 8)))
	var want_id: int = land.state.next_id
	land.request(SAM, "want", {"what": "crate", "cell": Vector2i(17, 10), "turn": 0})
	give(SAM, {"planks": 20, "wood": 20})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	sam[0].jobs.add_batch(land.state, [{"kind": Jobs.WANT, "place": Jobs.place_of(land.state.wanted[want_id])}], Vector2.ZERO)
	work(60.0, true, func(): return sam[0].jobs.list.is_empty())
	work(STEP)
	var headings: Array = sam[1].headings()
	t.eq(headings[0], {"at": floor}, "the floor first")
	t.eq(headings[1], {"id": want_id}, "then the planned crate")
	t.ok(headings.size() >= 3 and headings[2].has("id") and headings[2].id != want_id, "then the crate it became: %s" % [headings])
	t.eq(headings.back(), {}, "and nothing once done")
	for i in range(1, headings.size()):
		t.ok(headings[i] != headings[i - 1], "never the same twice in a row")


func test_heading_clears_when_only_waiting_jobs_are_left(t):
	begin()
	floor_under([Vector2i(14, 8)])
	draw("stone_wall", Edges.between(Vector2i(14, 8), Vector2i(15, 8)))
	draw("timber_floor", Edges.of_cell(Vector2i(14, 10)))
	give(SAM, {"planks": 1})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(30.0, true, func(): return land.state.plans.size() == 1)
	work(1.0)
	t.eq(sam[1].headings().back(), {}, "")
	t.eq(sam[1].headings().count({}), 1, "said once")


func test_old_half_built_save_can_be_finished(t):
	begin()
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(16, 9), "turn": 0, "left": 2, "by": JO}})
	land.take_changes()
	_blocked = null
	var sam := hire(SAM)
	sam[0].jobs.add_batch(land.state, [{"kind": Jobs.FINISH, "place": Jobs.place_of(land.state.builds[id])}], Vector2.ZERO)
	work(30.0, true, func(): return sam[0].jobs.list.is_empty())
	t.eq(land.state.builds[id].left, 0, "finished")
	t.ok(sam[1].jobs_asked().all(func(one): return one.action == "hammer"), "")


func test_idle_counts_down_then_stops(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(6, 10)), Edges.of_cell(Vector2i(17, 16)), true)
	give(SAM, {"planks": 200})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	sam[0].idle = Builder.IDLE_STOP - Builder.COUNTDOWN_SECONDS - 1.0
	work(0.5)
	t.eq(sam[0].top_line, "", "")
	work(1.0)
	t.eq(sam[0].top_line, Jobs.COUNTDOWN % 30, "counting down")
	work(30.0)
	t.eq(sam[0].top_line, Jobs.STOPPED, "")
	var asked: int = sam[1].asked.size()
	var at: Vector2 = sam[2].spot
	work(5.0)
	t.eq(sam[1].asked.size(), asked, "nothing more asked")
	t.eq(sam[2].spot, at, "stood still")
	t.eq(sam[2].work, "", "")
	t.ok(sam[0].jobs.list.size() > 0, "the list kept")
	sam[0].touched()
	work(1.0)
	t.eq(sam[0].top_line, "", "going again")
	t.ok(sam[1].asked.size() > asked or sam[2].spot != at, "")


func test_leaving_keeps_the_budget(t):
	begin()
	for x in range(10, 16):
		draw("timber_floor", Edges.of_cell(Vector2i(x, 12)))
	var each: int = Things.PIECES.timber_floor.cost.planks
	give(SAM, {"planks": each * 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	sam[0].jobs.set_budget(land.state, SAM)
	t.eq(sam[0].jobs.list.filter(func(job): return job.in_budget).size(), 2, "two can be paid for")
	# A friend gives me more as I go.
	give(SAM, {"planks": each * 10})
	work(60.0, false, func(): return land.state.plans.size() <= 3)
	work(10.0, false)
	t.eq(land.state.plans.size(), 4, "only the two in the budget")
	t.eq(sam[2].work, "", "and it stops")
	t.eq(sam[1].headings().back(), {}, "")


# One job after another in reach: the hammer's ready before it lands, so the host never throws a blow away for coming too
# soon, and there's no wait between jobs.
func test_no_blow_comes_too_soon(t):
	begin()
	room(Vector2i(14, 8))
	give(SAM, {"planks": 60})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(120.0, true, func(): return sam[0].jobs.list.is_empty())
	var blows: Array = sam[1].jobs_asked().filter(func(one): return one.action == "build_piece")
	t.eq(blows.size(), 12, "one blow for each of the 12 pieces")


# Two characters on one piece: when both have set off for it, the one whose name comes first keeps it and the other moves
# on, so they neither swap back and forth nor stay paired on every piece. Building it twice would be fine, only slower.
func test_two_on_one_piece_one_gives_way(t):
	for who in [[JO, SAM, true], [SAM, JO, false]]:
		begin()
		draw("timber_floor", Edges.of_cell(Vector2i(14, 8)), Edges.of_cell(Vector2i(16, 8)), true)
		give(who[0], {"planks": 10})
		crew = []
		var mine := hire(who[0])
		piece_jobs(mine[0])
		work(0.3)
		var on: Dictionary = mine[1].headings().back()
		t.ok(on.has("at"), "heading for a piece: %s" % on)
		land.change({"do": "heading", "name": who[1], "to": on})
		work(1.0)
		t.eq(mine[1].headings().back() == on, who[2], "%s %s" % [who[0], "keeps it" if who[2] else "gives way to " + who[1]])


# A friend's planned build can be cleared from Build: my character walks over to it.
func test_clears_a_friends_planned_build(t):
	begin()
	var cell := Vector2i(12, 12)
	land.stand(JO, Vector2(12.5, 10.5))
	t.eq(land.request(JO, "want", {"what": "crate", "cell": cell, "turn": 0}), "", "Jo plans a crate")
	land.take_changes()
	var sam := hire(SAM)
	sam[0].add(Jobs.UNPLAN, {"rect": Rect2i(Edges.of_cell(cell), Vector2i.ONE), "who": JO}, sam[2].spot)
	work(30.0, true, func(): return sam[0].jobs.list.is_empty())
	t.eq(land.state.wanted.size(), 0, "cleared")
	t.eq(sam[0].jobs.list, [], "and done")


# Jo's plans run further than my character reaches from one spot: it walks on to the rest.
func test_clears_a_long_line_of_friends_plans(t):
	begin()
	var from := Edges.of_cell(Vector2i(4, 12))
	var to := Edges.of_cell(Vector2i(56, 12))
	land.stand(JO, Vector2(6.5, 10.5))
	t.eq(draw("timber_floor", from, to, false, JO), "", "Jo plans a long path of floor")
	land.take_changes()
	var sam := hire(SAM)
	sam[0].add(Jobs.UNPLAN, {"rect": Rect2i(from, to - from + Vector2i.ONE), "who": JO}, sam[2].spot)
	work(60.0, true, func(): return sam[0].jobs.list.is_empty())
	t.eq(land.state.plans.size(), 0, "all of it cleared")


# Clearing Jo's plans leaves mine alone, though they're in the same place.
func test_clearing_a_friends_plans_keeps_mine(t):
	begin()
	land.stand(JO, Vector2(12.5, 10.5))
	draw("timber_floor", Edges.of_cell(Vector2i(12, 12)), Edges.of_cell(Vector2i(12, 12)), false, JO)
	draw("timber_floor", Edges.of_cell(Vector2i(13, 12)), Edges.of_cell(Vector2i(13, 12)), false, SAM)
	land.take_changes()
	var sam := hire(SAM)
	var rect := Rect2i(Edges.of_cell(Vector2i(12, 12)), Edges.of_cell(Vector2i(13, 12)) - Edges.of_cell(Vector2i(12, 12)) + Vector2i.ONE)
	sam[0].add(Jobs.UNPLAN, {"rect": rect, "who": JO}, sam[2].spot)
	work(30.0, true, func(): return sam[0].jobs.list.is_empty())
	t.eq(land.state.plans.keys(), [Edges.of_cell(Vector2i(13, 12))], "only Jo's went")


# Asleep or knocked out, nobody's carrying anything or heading anywhere any more, so friends can have it.
func test_sleep_and_knocks_let_go(t):
	begin()
	for how in [{"asleep": true}, {"out": {"at": Vector2(22.5, 6.5)}}]:
		var id: int = land.state.next_id
		land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(22, 6), "turn": 0, "left": 0}})
		t.eq(land.request(SAM, "carry", {"id": id}), "", "carrying it")
		t.eq(land.request(SAM, "heading", {"id": id}), "", "")
		land.set_person(SAM, how)
		t.eq([land.state.get("carrying", {}), land.state.get("heading", {}).get(SAM, {})], [{}, {}], "let go: %s" % how)
		land.set_person(SAM, {"asleep": false, "out": {}})
		land.change({"do": "build", "id": id, "build": null})
		land.take_changes()



# The morning can come while a job's on its way to the host. "Not started yet" isn't a failure: once the day starts, the work goes on.
func test_a_job_waits_out_the_morning(t):
	begin()
	room(Vector2i(14, 8))
	give(SAM, {"planks": 60})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(3.0)
	land.state.awaits_start = true
	work(3.0)
	t.ok(sam[0].jobs.list.all(func(job): return job.get("why", "") == ""), "nothing's marked as failed: %s" % [sam[0].jobs.list.map(func(job): return job.get("why", ""))])
	land.state.awaits_start = false
	work(120.0, true, func(): return sam[0].jobs.list.is_empty())
	t.eq(land.state.plans.size(), 0, "and it all gets built")


# While the day waits, your character does no work, but still puts back what it was carrying.
func test_waiting_puts_back_what_is_carried(t):
	begin()
	var sam := hire(SAM)
	land.state["carrying"] = {SAM: 5}
	sam[0].step(STEP, false, true)
	t.eq(sam[1].asked.map(func(one): return [one.action, one.args]), [["carry", {"id": 0}]], "")


# Jo comes back as Joanne while my character's on its way to clear her plans: it still clears them, under her new name.
func test_clearing_a_friends_plans_follows_a_rename(t):
	begin()
	var from := Edges.of_cell(Vector2i(40, 12))
	land.stand(JO, Vector2(40.5, 10.5))
	t.eq(draw("timber_floor", from, from + Vector2i(4, 0), false, JO), "", "Jo plans some floor")
	land.take_changes()
	var sam := hire(SAM)
	sam[0].add(Jobs.UNPLAN, {"rect": Rect2i(from, Vector2i(5, 1)), "who": JO}, sam[2].spot)
	land.go_away(JO)
	land.rename_person(JO, "Joanne")
	# As Session tells the view, before the next step.
	for change in land.take_changes():
		sam[0].heard(change, true)
	t.ok(land.state.plans.values().all(func(plan): return plan.by == "Joanne"), "her plans are under her new name")
	work(30.0, true, func(): return sam[0].jobs.list.is_empty())
	t.eq(land.state.plans.size(), 0, "and they're cleared")


func put_crate(cell: Vector2i, by := SAM) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": cell, "turn": 0, "left": 0, "by": by}})
	land.take_changes()
	return id


func plan_move(name: String, id: int, off: Vector2i) -> int:
	var move: int = land.state.next_id
	var why := land.request(name, "plan_move", {"ids": [id], "ats": [], "off": off})
	assert(why == "", why)
	return move


# A move I plan in Build goes on my jobs, and my character packs it up where it is, walks over and sets it up where it's
# going, a swing at a time.
func test_works_a_planned_move_from_both_ends(t):
	begin()
	var crate := put_crate(Vector2i(16, 8))
	var sam := hire(SAM)
	var id := plan_move(SAM, crate, Vector2i(20, 0))
	var landing := Rect2i(Vector2i(36, 8), Vector2i.ONE)
	work(STEP)
	t.eq(sam[0].jobs.list.map(func(job): return [job.kind, job.place]), [[Jobs.SHIFT, {"move": id}]], "on my jobs")
	# Where my character was as the last of the packing up was done.
	var seen := {}
	work(60.0, true, func():
		if not seen.has("packed") and land.state.moves.has(id) and land.state.moves[id].pack == 0:
			seen.packed = sam[2].spot
		return not land.state.moves.has(id))
	var packed_from: Vector2 = seen.get("packed", Vector2.INF)
	t.ok(not land.state.moves.has(id), "moved")
	t.eq(land.state.builds[crate].cell, landing.position, "")
	t.ok(Plot.far_from(packed_from, Rect2i(Vector2i(16, 8), Vector2i.ONE)) <= Homestead.BUILD_REACH + Homestead.REACH_SLACK, "packed up by where it was: %s" % packed_from)
	t.ok(Plot.far_from(sam[2].spot, landing) <= Homestead.BUILD_REACH + Homestead.REACH_SLACK, "set up where it's going")
	t.ok(not landing.has_point(Vector2i(sam[2].spot.floor())), "standing off where it landed")
	var asked: Array = sam[1].jobs_asked().map(func(one): return [one.action, one.args])
	t.ok(not asked.is_empty() and asked.all(func(one): return one == ["work_move", {"id": id}]), "%s" % [asked])
	work(STEP)
	t.eq(sam[0].jobs.list, [], "done")


# Only my own moves, planned in Build, go on my jobs, and only as they're planned: a swing at one I've dropped doesn't put it
# back.
func test_only_moves_i_plan_in_build_go_on_my_jobs(t):
	begin()
	var a := put_crate(Vector2i(16, 8))
	var b := put_crate(Vector2i(16, 10))
	var jos := put_crate(Vector2i(18, 10), JO)
	var sam := hire(SAM)
	plan_move(SAM, a, Vector2i(0, 6))
	work(STEP, false)
	t.eq(sam[0].jobs.list, [], "not in Build")
	var id := plan_move(SAM, b, Vector2i(0, 6))
	plan_move(JO, jos, Vector2i(0, 6))
	var news := land.take_changes()
	for change in news:
		sam[0].heard(change, true)
	t.eq(sam[0].jobs.list.map(func(job): return job.place), [{"move": id}], "mine, not Jo's")
	sam[0].jobs.drop(0)
	land._time += 1.0
	t.eq(land.request(JO, "work_move", {"id": id}), "", "Jo helps")
	for change in land.take_changes():
		sam[0].heard(change, true)
	t.eq(sam[0].jobs.list, [], "dropped stays dropped")


# A box moved one tile along: the crate next to the one I was taking down has moved in where it was, and my job goes rather
# than taking that one down.
func test_a_moved_box_drops_my_jobs_on_it(t):
	begin()
	var a := put_crate(Vector2i(16, 8))
	var b := put_crate(Vector2i(17, 8))
	var sam := hire(SAM)
	sam[0].add(Jobs.TAKE_DOWN, Jobs.place_of(land.state.builds[b]), sam[2].spot)
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", Shifts.box_request(land.state, Rect2i(Vector2i(16, 8), Vector2i(2, 1)), Vector2i(1, 0))), "", "")
	for i in 20:
		land._time += 1.0
		land.request(SAM, "work_move", {"id": id})
	t.ok(not land.state.moves.has(id), "moved")
	t.eq(land.state.builds[a].cell, Vector2i(17, 8), "a is where b was")
	for change in land.take_changes():
		sam[0].heard(change, true)
	t.eq(sam[0].jobs.list, [], "")


# While I walk my character myself in Build, it stops where it is and goes to no job. It carries on once I let go.
func test_pause_while_i_walk(t):
	begin()
	draw("timber_floor", Edges.of_cell(Vector2i(23, 14)))
	give(SAM, {"planks": 2})
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(0.5)
	t.eq(sam[0].doing().values(), [Jobs.WALKING], "on its way")
	var at: Vector2 = sam[2].spot
	for i in 20:
		sam[0].pause()
		work(STEP)
	t.eq(sam[2].spot, at, "stopped where it is")
	t.ok(not sam[0].is_working(), "")
	t.eq(sam[2].work, "", "")
	t.eq(sam[0].jobs.list.size(), 1, "the list's kept")
	work(30.0, true, func(): return land.state.plans.is_empty())
	t.eq(land.state.plans.size(), 0, "and carried on")


# Someone standing where it lands holds the move up once the work's done: the job says so, and tries again till they've
# gone.
func test_a_move_held_up_waits_and_tries_again(t):
	begin()
	var crate := put_crate(Vector2i(20, 8))
	var sam := hire(SAM)
	var id := plan_move(SAM, crate, Vector2i(2, 0))
	land.staff.walkers.append({"name": "Kim", "id": 1, "at": Vector2(22.5, 8.5), "doing": "stock", "way": []})
	work(20.0, true, func(): return sam[0].jobs.list.any(func(job): return job.why != ""))
	t.eq(sam[0].jobs.list.map(func(job): return job.why), [Homestead.SOMEONE_THERE], "")
	t.eq(Jobs.short_words(sam[0].jobs.list[0].why), "someone there", "on the job sheet")
	t.ok(land.state.moves.has(id), "")
	land.staff.walkers.clear()
	work(20.0, true, func(): return not land.state.moves.has(id))
	t.eq(land.state.builds[crate].cell, Vector2i(22, 8), "then it goes")


# On the Plan side, a move I plan is left for whoever does it: it doesn't go on my jobs.
func test_a_move_planned_on_the_plan_side_isnt_my_job(t):
	begin()
	var crate := put_crate(Vector2i(16, 8))
	var sam := hire(SAM)
	plan_move(SAM, crate, Vector2i(0, 6))
	for change in land.take_changes():
		sam[0].heard(change, true, false)
	t.eq(sam[0].jobs.list, [], "")


# A move held up by someone sitting on it waits without pulling my character away from the floors after it, again and
# again: it's tried again once there's nothing else to do.
func test_a_held_up_move_doesnt_pull_me_off_other_jobs(t):
	begin()
	var bench := put_crate(Vector2i(20, 8))
	land.state.builds[bench].what = "bench"
	var sam := hire(SAM)
	var id := plan_move(SAM, bench, Vector2i(0, 3))
	land.take_changes()
	land.state.visitors_on = {bench: [0]}
	sam[0].add(Jobs.SHIFT, {"move": id}, sam[2].spot)
	for x in 6:
		draw("timber_floor", Edges.of_cell(Vector2i(26 + x * 2, 16)))
	give(SAM, {"planks": 20})
	piece_jobs(sam[0], sam[2].spot)
	var shift_serial: int = sam[0].jobs.list[0].serial
	var seen := {"held": false, "back": false}
	work(40.0, true, func():
		var job: Dictionary = sam[0].jobs.list[0] if not sam[0].jobs.list.is_empty() else {}
		if not seen.held and not job.is_empty() and job.why == Homestead.SITTING:
			seen.held = true
		elif seen.held and sam[0]._serial == shift_serial and not land.state.plans.is_empty():
			seen.back = true
		return land.state.plans.is_empty())
	t.ok(seen.held, "held up by someone sitting")
	t.ok(not seen.back, "never back to it while there were floors to lay")
	t.eq(land.state.plans.size(), 0, "the floors went down")
	t.ok(land.state.moves.has(id), "the move still waits")


# Standing just off where it lands, but close enough to be in the way, my character steps clear rather than holding up its
# own move.
func test_never_holds_up_its_own_move(t):
	begin()
	var crate := put_crate(Vector2i(20, 8))
	var id := plan_move(SAM, crate, Vector2i(2, 0))
	land.take_changes()
	land.stand(SAM, Vector2(21.9, 8.5))
	var sam := hire(SAM)
	sam[0].add(Jobs.SHIFT, {"move": id}, sam[2].spot)
	work(20.0, true, func(): return not land.state.moves.has(id))
	t.ok(not land.state.moves.has(id), "moved: %s" % [sam[0].jobs.list.map(func(job): return job.why)])
	t.eq(land.state.builds[crate].cell, Vector2i(22, 8), "")


# A crate of planks across the land, too far from the room for its planks to count: my character walks over, takes as
# many as the room wants, and builds it.
func test_fetches_what_s_too_far_away(t):
	begin()
	room(Vector2i(14, 8))
	var cost := 0
	for at in land.state.plans:
		cost += Things.PIECES[land.state.plans[at].what].cost.get("planks", 0)
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(60, 40), "turn": 0, "left": 0, "slots": [{"item": "planks", "count": 40}, {"item": "planks", "count": 40}, null, null]}})
	land.take_changes()
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(STEP * 3)
	t.ok(sam[0].doing().values().has(Jobs.FETCHING % "planks"), "off for planks: %s" % [sam[0].doing()])
	work(300.0, true, func(): return sam[0].jobs.list.is_empty())
	work(STEP)
	t.eq(land.state.plans.size(), 0, "all built")
	t.eq(80 - Bag.count(land.state.builds[id].slots, "planks"), cost, "took what the room wanted")
	t.eq(all_planks(), 0, "and used it all")


# With no room to carry them, my character doesn't walk back and forth: the jobs wait, and it tries again now and then.
func test_no_room_to_fetch_waits(t):
	begin()
	room(Vector2i(14, 8))
	var full := []
	for slot in land.state.people[SAM].bar.size():
		full.append({"item": "stone", "count": Bag.stack_of("stone")})
	var pack := []
	for slot in land.state.people[SAM].get("pack", []).size():
		pack.append({"item": "stone", "count": Bag.stack_of("stone")})
	land.set_person(SAM, {"bar": full, "pack": pack})
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(60, 40), "turn": 0, "left": 0, "slots": [{"item": "planks", "count": 40}, null, null, null]}})
	land.take_changes()
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(120.0)
	var fetches: int = sam[1].asked.filter(func(one): return one.action == "fetch").size()
	t.ok(fetches >= 1 and fetches <= ceili(120.0 / Builder.FETCH_RETRY) + 1, "tried now and then, not every moment: %d" % fetches)
	t.ok(sam[0].jobs.list.all(func(job): return job.why != ""), "the jobs wait")
	t.ok(sam[2].spot.distance_to(Vector2(60, 40)) < 6.0, "and it stays by the crate: %s" % sam[2].spot)
	# Room made: it tries again, and the planks come.
	full[0] = null
	land.set_person(SAM, {"bar": full})
	work(Builder.FETCH_RETRY + 30.0, true, func(): return all_planks() > 0 or land.state.plans.size() < 12)
	t.ok(all_planks() > 0 or land.state.plans.size() < 12, "with room, it fetched")


# Room for one stack of planks, and a room that wants more: my character goes back for the rest.
func test_fetches_again_for_the_rest(t):
	begin()
	var corner := Vector2i(12, 8)
	draw("timber_floor", Edges.of_cell(corner), Edges.of_cell(corner + Vector2i(5, 5)), true, SAM)
	draw("timber_wall", Edges.of_cell(corner), Edges.of_cell(corner + Vector2i(5, 5)), true, SAM)
	var cost := 0
	for at in land.state.plans:
		cost += Things.PIECES[land.state.plans[at].what].cost.get("planks", 0)
	t.ok(cost > Bag.stack_of("planks"), "more than one stack: %d" % cost)
	var full := []
	for slot in land.state.people[SAM].bar.size():
		full.append({"item": "stone", "count": Bag.stack_of("stone")})
	full[0] = null
	var pack := []
	for slot in land.state.people[SAM].get("pack", []).size():
		pack.append({"item": "stone", "count": Bag.stack_of("stone")})
	land.set_person(SAM, {"bar": full, "pack": pack})
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(60, 40), "turn": 0, "left": 0, "slots": [{"item": "planks", "count": 50}, {"item": "planks", "count": 50}, {"item": "planks", "count": 50}, null]}})
	land.take_changes()
	var sam := hire(SAM)
	piece_jobs(sam[0])
	work(1500.0, true, func(): return sam[0].jobs.list.is_empty())
	work(STEP)
	t.eq(land.state.plans.size(), 0, "all built")
	t.ok(sam[1].asked.filter(func(one): return one.action == "fetch").size() >= 2, "more than one trip")

