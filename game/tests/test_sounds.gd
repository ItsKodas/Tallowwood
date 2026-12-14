extends "res://tests/helper.gd"

# What's heard when. What it sounds like is up to people.


func test_every_take_is_there(t):
	for name in Sounds.TAKES:
		for i in Sounds.TAKES[name]:
			t.ok(ResourceLoader.exists("res://sounds/%s-%d.ogg" % [name, i + 1]), name)
		t.ok(not ResourceLoader.exists("res://sounds/%s-%d.ogg" % [name, Sounds.TAKES[name] + 1]), "no more of " + name)
	for name in Sounds.LOOPS:
		t.ok(ResourceLoader.exists("res://sounds/%s.ogg" % name), name)


func test_everything_i_can_hit_or_make_has_a_sound(t):
	for what in Things.WILD:
		for is_last in [true, false]:
			t.ok(Sounds.TAKES.has(LandSounds.hit(what, is_last)), what)
	for item in Things.RECIPES:
		t.ok(LandSounds.MAKING.has(item) and Sounds.TAKES.has(LandSounds.MAKING[item][0]), item)
	for item in Things.STORABLE:
		t.ok(Sounds.TAKES.has(LandSounds.put(item)), item)
	for what in Things.BUILDS:
		t.ok(Things.BUILDS[what].in != "Ground" or Things.is_loose(what) or LandSounds.ON_PATHS.has(what), what)


func test_further_is_quieter(t):
	var loud := [0.0, 3.0, 7.0, 15.0, 30.0, 34.0, 100.0].map(Sounds.fades)
	for i in loud.size() - 1:
		t.ok(loud[i] >= loud[i + 1], str(loud))
	t.eq([loud[0], loud[2], loud[-1]], [1.0, 0.5, 0.0], "")


func test_the_bush_by_the_hour(t):
	t.eq([LandSounds.bush_at(12.0).crickets, LandSounds.bush_at(12.0).cicadas], [0.0, 1.0], "")
	t.eq([LandSounds.bush_at(22.0).crickets, LandSounds.bush_at(22.0).cicadas], [1.0, 0.0], "")
	t.eq(LandSounds.bush_at(2.0).crickets, 1.0, "after midnight too")
	t.eq([23.0, 2.0, 12.0].map(func(hour): return LandSounds.is_between(hour, 20.0, 4.5)), [true, true, false], "")


func test_underfoot(t):
	start([SAM])
	clear_land()
	var at := Vector2(23.5, 5.5)
	t.eq(LandSounds.underfoot(land.state, at), "step_grass", "")
	land.change({"do": "build", "id": 50, "build": {"what": "gravel_path", "cell": Vector2i(23, 5), "turn": 0, "left": 0}})
	t.eq(LandSounds.underfoot(land.state, at), "step_gravel", "")
	land.change({"do": "piece", "at": Edges.of_cell(Vector2i(23, 5)), "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	t.eq(LandSounds.underfoot(land.state, at), "step_boards", "")
