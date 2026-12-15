extends RefCounted

# What placing something says about its sides and front.


func test_front_words(t):
	t.eq(SideMarks.words({"what": "bench", "turn": 0}), "The pale arrow points out the front", "a bench")
	t.eq(SideMarks.words({"what": "fridge", "turn": 0}), "Anyone can use it from any side. The pale arrow points out the front", "a fridge")
	t.eq(SideMarks.words({"what": "bed", "turn": 0}), "You can use it from any side. The pale arrow points out the head end", "a bed")
	t.eq(SideMarks.words({"what": "counter", "turn": 0}), "Customers line up on the green, and you serve from the blue", "a counter")
	t.eq(SideMarks.words({"what": "stump", "turn": 0}), "", "a stump has no front")


func test_front_matches_the_seats(t):
	for angle in [0, 90, 45, 270]:
		var bench := Plot.anywhere("bench", Vector2(10.5, 10.5), angle)
		var seat: Dictionary = Plot.seat(bench, 0, false)
		t.ok(Vector2.UP.rotated(Plot.angle_of(bench)).is_equal_approx(Vector2.from_angle(seat.facing)), "facing the same way at %d" % angle)
