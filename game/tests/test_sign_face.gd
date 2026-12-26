extends "res://tests/helper.gd"

# What the road sign shows.


func test_what_the_sign_shows(t):
	start()
	land.state.place_name = ""
	t.eq(Builds.sign_says(land.state), ["OPEN"], "")
	land.state.is_closed = true
	t.eq(Builds.sign_says(land.state), ["CLOSED"], "")
	land.state.rest_open = true
	t.eq(Builds.sign_says(land.state), ["CLOSED", "REST AREA"], "resting drivers still stop while closed")
	land.state.is_closed = false
	land.state.place_name = "Glasshouse Stop"
	t.eq(Builds.sign_says(land.state), ["Glasshouse Stop", "REST AREA"], "")
	land.state.is_closed = true
	t.eq(Builds.sign_says(land.state), ["Glasshouse Stop", "CLOSED", "REST AREA"], "")
	land.state.rest_open = false
	t.eq(Builds.sign_says(land.state), ["Glasshouse Stop", "CLOSED"], "")

func test_the_name_is_drawn_in_the_games_letters(t):
	t.eq(PixelFont.rows_of("Hi"), ["#..#.#", "#..#..", "#..#.#", "####.#", "#..#.#", "#..#.#", "#..#.#"], "")
	t.eq(PixelFont.rows_of("I\u4e00I"), ["###.....###", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.", "###.....###"],
		"a letter that isn't drawn leaves a space")
	t.eq(PixelFont.rows_of(" "), [], "")

func test_a_place_named_like_a_plate_is_still_a_name(t):
	start()
	for name in ["OPEN", "CLOSED", "REST AREA"]:
		land.state.place_name = name
		land.state.is_closed = true
		land.state.rest_open = true
		t.eq(Builds.sign_rows(land.state).map(func(row): return row.kind), ["name", "closed", "rest"], name)

func test_only_the_current_name_is_kept(t):
	var room := Vector2(66.0, 37.0)
	var first := Builds._name_picture("Glasshouse Stop", "bold", room)
	t.ok(Builds._name_picture("Glasshouse Stop", "bold", room) == first, "painted once")
	Builds._name_picture("Beerwah Rest", "bold", room)
	t.eq(Builds._names.keys(), [["Beerwah Rest", "bold", room]], "the old name's picture goes")

func test_the_guide_shows_the_honesty_box_for_it(t):
	start()
	var crate: int = land.state.next_id
	land.change({"do": "build", "id": crate, "build": {"what": "crate", "cell": Vector2i(20, 6), "turn": 0, "left": 0, "by": SAM, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	var slots: Array = Bag.empty(Things.BUILDS.crate.slots)
	Bag.put(slots, "wood", 1)
	land.set_build(crate, {"slots": slots})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "sign", "cell": Vector2i(20, 1), "turn": 0, "left": 0, "by": SAM}})
	land.state.money = 0
	var step := Guide.next(land.state)
	t.eq(step[0], {"icon": Tills.BOX}, str(step))
