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
