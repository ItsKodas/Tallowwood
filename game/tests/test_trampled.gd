extends "res://tests/helper.gd"

# Long grass, weeds and wildflowers don't stop building: they're flattened under what goes down, and nothing's given for
# them. Trees, logs, rocks and the like still have to be cleared first.


func here() -> Vector2i:
	return Vector2i((Plot.START_SPOTS[0] + PLAYS_AT).floor()) + Vector2i(1, 1)


func test_soft_plants_dont_stop_a_build(t):
	start()
	for what in Things.TRAMPLED:
		grow(here(), what)
		land.take_changes()
		give(SAM, Things.BUILDS.crate.cost)
		t.eq(land.request(SAM, "place", {"what": "crate", "cell": here(), "turn": 0}), "", "on %s" % what)
		t.ok(not land.state.wild.has(here()), "%s flattened" % what)
		t.ok(land.take_changes().any(func(one): return one.do == "wild" and one.cell == here() and one.what == ""), "and everyone's told")
		var id: int = land.state.next_id - 1
		land.change({"do": "build", "id": id, "build": null})


func test_the_rest_still_needs_clearing(t):
	start()
	for what in ["gum", "log", "rock", "boulder", "bush", "sapling", "gum_stump"]:
		grow(here(), what)
		give(SAM, Things.BUILDS.crate.cost)
		t.eq(land.request(SAM, "place", {"what": "crate", "cell": here(), "turn": 0}), Homestead.CLEAR_IT, what)
		t.eq(land.state.wild.get(here()), what, "still there")


func test_soft_plants_dont_stop_a_floor(t):
	start()
	grow(here(), "flowers")
	t.eq(Carpentry.why_not(land.state, "timber_floor", Edges.of_cell(here()), []), "", "a floor can go on wildflowers")
	land.change({"do": "piece", "at": Edges.of_cell(here()), "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	t.ok(not land.state.wild.has(here()), "and flattens them")
	grow(here() + Vector2i(1, 0), "log")
	t.eq(Carpentry.why_not(land.state, "timber_floor", Edges.of_cell(here() + Vector2i(1, 0)), []), Homestead.CLEAR_IT, "not on a log")


func test_up_on_a_table_flattens_nothing(t):
	start()
	grow(here(), "grass")
	land.change({"do": "build", "id": 900, "build": {"what": "crate", "cell": here(), "turn": 0, "left": 0, "on": 5}})
	t.eq(land.state.wild.get(here()), "grass", "")
	land.change({"do": "build", "id": 901, "build": {"what": "crate", "cell": here(), "turn": 0, "left": 0}})
	t.ok(not land.state.wild.has(here()), "")
