extends RefCounted

# Coming to new land for the first time.


func test_theres_always_a_way_in(t):
	for number in 40:
		var state: Dictionary = Homestead.start(number).state
		var blocked := Plot.blocked(state)
		var way := Arrival.way_in(Plot.START_SPOTS[0], blocked)
		t.ok(way.size() >= 2 and way[0].y < 0.0 and way[-1] == Plot.START_SPOTS[0], "land %d" % number)
		for i in way.size() - 1:
			t.ok(Arrival._is_clear(way[i], way[i + 1], blocked), "land %d, nothing to walk through" % number)


func test_walled_in_skips_the_walk(t):
	var blocked := Obstacles.new()
	var here := Vector2i(Plot.START)
	for cell in Plot.cells(Rect2i(here - Vector2i(2, 2), Vector2i(5, 5))):
		blocked.cells[cell] = true
	blocked.cells.erase(here)
	t.eq(Arrival.way_in(Plot.START, blocked), [] as Array[Vector2], "")


func test_every_idea_fits(t):
	for name in ["Jo", "Koda", "Sixteen Letters!"]:
		var ideas := Arrival.ideas(name)
		t.ok(ideas.size() >= 10 and ideas.all(func(words): return Looks.tidy(words, Homestead.PLACE_LETTERS) == words), name)
