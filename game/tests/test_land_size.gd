extends "res://tests/helper.gd"

# These keep to the clock, so they run on their own, after the rest (see tests/run.gd).
const RUN_ALONE := ["test_no_way_is_only_looked_for_once"]

# The land is 88 by 68 since 0.4.2. Whatever's on it has to fit in what someone who joins is sent.

const SIDES_ROUND: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const TEN := ["Sam", "Jo", "Di", "Al", "Bo", "Cy", "Ed", "Flo", "Gus", "Hal"]


func _can_join(t, why: String) -> void:
	var bytes := Messages.pack("welcome", {"player": SAM, "position": Plot.START, "facing": 0.0, "state": land.state, "party": "", "steam_host": "", "is_new": false})
	var unsqueezed := var_to_bytes(land.state).size()
	t.ok(bytes.size() <= Messages.KINDS.welcome.most_bytes, "%s: squeezed to %d bytes" % [why, bytes.size()])
	t.ok(unsqueezed < Messages.MOST_UNSQUEEZED_BYTES, "%s: %d bytes unsqueezed" % [why, unsqueezed])
	t.ok(Messages.open(bytes, Messages.FROM_HOST) != null, "%s: and it opens" % why)


func _ten_here() -> void:
	start(TEN.slice(0, 1))
	for name in TEN.slice(1):
		var long: String = (name + "abcdefghijklmnop").left(Looks.NAME_LETTERS)
		land.arrive(long, Looks.clean({"name": long}))


func test_everything_built_still_lets_friends_join(t):
	_ten_here()
	land.state.wild = {}
	var piece := {"what": "timber_wall", "drew": SAM, "built": SAM}
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, Plot.SIZE)):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if Plot.is_land(cell + side):
				land.state.walls[Edges.between(cell, cell + side)] = piece.duplicate()
	for i in 600:
		land.state.builds[land.state.next_id] = {"what": "crate", "cell": Vector2i(i % Plot.SIZE.x, i / Plot.SIZE.x), "turn": 0, "left": 0,
			"slots": [{"item": "wood", "count": 9}, {"item": "stone", "count": 9}, null, null], "by": SAM, "is_private": false}
		land.state.next_id += 1
	_can_join(t, "every tile floored, roofed and walled")


func test_ten_people_planning_everywhere_still_lets_friends_join(t):
	_ten_here()
	var cells := Plot.cells(Rect2i(Vector2i.ZERO, Plot.SIZE))
	for i in TEN.size() * Carpentry.MOST_PLANNED:
		var at := Edges.of_cell(cells[i % cells.size()]) + (Vector2i.ZERO if i < cells.size() else Vector2i.RIGHT if i < cells.size() * 2 else Vector2i.DOWN)
		land.state.plans[at] = {"what": "timber_floor" if i < cells.size() else "timber_wall", "by": TEN[i / Carpentry.MOST_PLANNED]}
	# There are fewer places on the whole land than ten people may plan, so every one is planned.
	t.eq(land.state.plans.size(), cells.size() * 3, "")
	_can_join(t, "every tile planned, with a wall on two sides")


func test_the_start_moved_with_the_land(t):
	# An old save's tank and everyone in it land exactly where new land has them.
	var by := Vector2(OldLand.moves_by({}))
	t.eq(Plot.START, Vector2(22.5, 4.5) + by, "")
	t.eq(Water.STARTER_CELL, Vector2i(17, 4) + Vector2i(by), "")
	t.eq(Plot.START_SPOTS[0], Plot.START, "")
	t.eq(Plot.START_SPOTS[9], Vector2(22.5, 2.2) + by, "")


# Bigger land makes a search for somewhere nobody can get to slow, so it's only done once while nothing changes.
func test_no_way_is_only_looked_for_once(t):
	start()
	land.state.wild = {}
	var blocked := Plot.blocked(land.state)
	var shut_in := Vector2i(Plot.START) + Vector2i(6, 3)
	for side in SIDES_ROUND:
		blocked.cells[shut_in + side] = true
	t.eq(Plot.way(Vector2i(Plot.START), {shut_in: true}, blocked), null, "walled in")
	var first := Time.get_ticks_usec()
	t.eq(Plot.way(Vector2i(Plot.START), {shut_in: true}, blocked), null, "still")
	t.ok(Time.get_ticks_usec() - first < 2000, "and quick the second time: %d us" % (Time.get_ticks_usec() - first))
	t.eq(Plot.way(Vector2i(Plot.START), {}, blocked), null, "nowhere to go is nowhere")
	blocked.cells.erase(shut_in + Vector2i.LEFT)
	t.ok(Plot.way(Vector2i(Plot.START), {shut_in: true}, blocked) != null, "a way in once it's opened up")


# Whatever was looked for before, every answer is what a fresh search gives.
func test_remembered_answers_are_right(t):
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for land_number in [11, 12]:
		var state := Homestead.start(land_number).state
		var blocked := Plot.blocked(state)
		for i in 40:
			var from := Vector2i(luck.randi_range(0, Plot.SIZE.x - 1), luck.randi_range(-2, Plot.SIZE.y - 1))
			var goal := Vector2i(luck.randi_range(0, Plot.SIZE.x - 1), luck.randi_range(-2, Plot.SIZE.y - 1))
			var answer: Variant = Plot.way(from, {goal: true}, blocked)
			var fresh: Variant = Plot.way(from, {goal: true}, Plot.blocked(state))
			t.eq(answer == null, fresh == null, "%s to %s on land %d" % [from, goal, land_number])


# Filling and emptying shelves goes on all day. It leaves what's in the way as it was, and what's been found out about it.
func test_filling_a_shelf_keeps_whats_worked_out(t):
	start()
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(Plot.START) + Vector2i(4, 4), "turn": 0, "left": 0, "slots": [], "by": "Sam"}})
	var blocked := land.in_the_way()
	land.set_build(id, {"notes": "full up"})
	t.ok(land.in_the_way() == blocked, "the same, after what's in it changed")
	land.set_build(id, {"cell": land.state.builds[id].cell + Vector2i(1, 0)})
	t.ok(land.in_the_way() != blocked, "worked out again once it's moved")


# The map only draws the ground again when a build's put down, moved or taken up.
func test_the_map_ground_only_redraws_when_builds_move(t):
	var map := MapView.new()
	var crate := {"what": "crate", "cell": Vector2i(30, 6), "turn": 0, "left": 0, "slots": []}
	map._under_places = {5: Plot.place_of(crate)}
	map._is_under_stale = false
	map._on_changed({"do": "build", "id": 5, "build": crate.merged({"slots": [["timber", 3]]}, true)})
	t.eq(map._is_under_stale, false, "filled")
	map._on_changed({"do": "build", "id": 5, "build": crate.merged({"cell": Vector2i(31, 6)}, true)})
	t.eq(map._is_under_stale, true, "moved")
	map._is_under_stale = false
	map._on_changed({"do": "build", "id": 5, "build": null})
	t.eq(map._is_under_stale, true, "taken up")
	map.free()


# Each player's view works out what's in the way again the same way, only when a build's put down, moved or taken up.
func test_the_view_only_works_out_the_way_again_when_builds_move(t):
	var folks := Folks.new()
	var crate := {"what": "crate", "cell": Vector2i(30, 6), "turn": 0, "left": 0, "slots": []}
	folks._places = {5: Plot.place_of(crate)}
	folks._is_blocked_old = false
	folks.build_changed(5, crate.merged({"slots": [["timber", 3]]}, true))
	t.eq(folks._is_blocked_old, false, "filled")
	folks.build_changed(5, crate.merged({"turn": 1}, true))
	t.eq(folks._is_blocked_old, true, "turned")
	folks._is_blocked_old = false
	folks.build_changed(6, crate)
	t.eq(folks._is_blocked_old, true, "a new one")
	folks.free()
