extends RefCounted

# What placing something says about its sides and front.


func test_front_words(t):
	t.eq(SideMarks.words({"what": "bench", "turn": 0, "cell": Vector2i(5, 5)}, {}), "The pale arrows show which way you'll face", "a bench")
	t.eq(SideMarks.words({"what": "fridge", "turn": 0}), "Anyone can use it from any side. The pale arrow points out the front", "a fridge")
	t.eq(SideMarks.words({"what": "bed", "turn": 0}), "You can use it from any side. The pale arrow points out the head end", "a bed")
	t.eq(SideMarks.words({"what": "counter", "turn": 0}), "Customers line up on the green, and you serve from the blue", "a counter")
	t.eq(SideMarks.words({"what": "stump", "turn": 0, "cell": Vector2i(5, 5)}, {"builds": {}}), "You face the side you sit down from, or a lit fire if there's one near. The pale arrows show both ways", "a stump has no front")


func test_front_matches_the_seats(t):
	for angle in [0, 90, 45, 270]:
		var bench := Plot.anywhere("bench", Vector2(10.5, 10.5), angle)
		var seat: Dictionary = Plot.seat(bench, 0, false)
		t.ok(Vector2.UP.rotated(Plot.angle_of(bench)).is_equal_approx(Vector2.from_angle(seat.facing)), "facing the same way at %d" % angle)


# Placing a seat shows which way whoever sits there will face, from the side they sit down from.
func test_seat_arrows_face_the_way_you_sit(t):
	var bench := {"what": "bench", "cell": Vector2i(10, 10), "turn": 1}
	var arrows := SideMarks.arrows_for(bench, {"builds": {}})
	t.eq(arrows.size(), 2, "one for each seat")
	for place in 2:
		var seat: Dictionary = Plot.seat(bench, place, false)
		t.ok(arrows[place].way.is_equal_approx(Vector2.from_angle(seat.facing)), "the way the seat faces")
		t.ok(arrows[place].at.distance_to(seat.at + Vector2.from_angle(seat.facing) * SideMarks.SEAT_ARROW) < 0.01, "in front of it")
	var table := {"what": "picnic_table", "cell": Vector2i(10, 10), "turn": 0}
	var middle := Plot.middle_of(table)
	for arrow in SideMarks.arrows_for(table, {"builds": {}}):
		t.ok(arrow.way.dot(middle - arrow.at) > 0.0, "towards the table, from behind the seat")
	var log := {"what": "log_bench", "cell": Vector2i(10, 10), "turn": 0}
	var ways := SideMarks.arrows_for(log, {"builds": {}}).map(func(arrow): return arrow.way)
	t.eq(ways.size(), 4, "with no fire, each seat either way")
	var fire := {"what": "campfire", "cell": Vector2i(10, 7), "turn": 0, "left": 0}
	var to_fire := SideMarks.arrows_for(log, {"builds": {1: fire}})
	t.eq(to_fire.size(), 2, "with a fire, one way")
	for arrow in to_fire:
		t.ok(arrow.way.dot(Plot.middle_of(fire) - Plot.middle_of(log)) > 0.0, "towards the fire")
	t.eq(SideMarks.words(log, {"builds": {1: fire}}), "The pale arrows show which way you'll face", "")


# Car parks: placing a space or driveway says why cars wouldn't use it.
func test_car_space_words(t):
	var kit = preload("res://tests/test_car_parks.gd").new()
	kit.fresh()
	var lone := {"what": "car_space", "cell": Vector2i(40, 40), "turn": 0}
	t.eq(SideMarks.words(lone, kit.land.state), LaneMap.NOT_FACING, "a space facing grass")
	kit.sample(-1)
	for id: int in kit.land.state.builds.keys():
		var build: Dictionary = kit.land.state.builds[id]
		if build.what == "car_space" and build.cell == Vector2i(34, 16):
			kit.land.change({"do": "build", "id": id, "build": null})
	var good := {"what": "car_space", "cell": Vector2i(34, 16), "turn": 0}
	t.eq(SideMarks.words(good, kit.land.state), "", "one cars will use says nothing")


func test_car_space_arrow(t):
	var space := {"what": "car_space", "cell": Vector2i(10, 10), "turn": 0}
	var arrows := SideMarks.arrows_for(space, {"builds": {}})
	t.eq(arrows.size(), 1, "one arrow")
	t.eq(arrows[0].color, SideMarks.FRONT, "out of its front")
	t.ok(arrows[0].way.is_equal_approx(Vector2.UP), "pointing up")
	t.ok(arrows[0].at.y < 10.0, "in front of it: %s" % arrows[0].at)
