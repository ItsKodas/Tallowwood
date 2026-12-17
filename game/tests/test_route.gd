extends "res://tests/helper.gd"

# Walking the short way round things, to wherever will do. Shared by walking to bed and by build jobs.

const FROM := Vector2(10.5, 20.5)


func test_route_walks_round_a_wall(t):
	start([SAM])
	clear_land()
	var blocked := Plot.blocked(land.state)
	# A wall straight across between here and there, with a way round at the bottom.
	for y in range(14, 26):
		blocked.edges[Edges.between(Vector2i(12, y), Vector2i(13, y))] = true
	var route := Route.find(FROM, {Vector2i(15, 20): true}, blocked)
	t.ok(route != null, "a way round")
	t.eq(route.ends_at(), Vector2i(15, 20), "")
	t.ok(route.length() > FROM.distance_to(Vector2(15.5, 20.5)) + 2.0, "longer than straight through: %.1f" % route.length())
	var spot := FROM
	var seconds := 0.0
	while not route.is_there() and not route.is_stuck() and seconds < 20.0:
		spot = route.step(spot, 0.05, blocked)
		seconds += 0.05
	t.ok(route.is_there(), "there after %.1f s" % seconds)
	t.ok(spot.distance_to(Vector2(15.5, 20.5)) < 0.05, "in the middle of the tile")
	t.eq(Route.find(FROM, {Vector2i(10, 20): true}, blocked).is_there(), true, "already there")


func test_no_route_is_null(t):
	start([SAM])
	clear_land()
	var blocked := Plot.blocked(land.state)
	for side in Edges.around(Vector2i(15, 20)):
		blocked.edges[side] = true
	t.eq(Route.find(FROM, {Vector2i(15, 20): true}, blocked), null, "walled in on all four sides")


func test_route_is_stuck_against_a_crowd(t):
	start([SAM])
	clear_land()
	var blocked := Plot.blocked(land.state)
	var route := Route.find(FROM, {Vector2i(18, 20): true}, blocked)
	for y in range(10, 30):
		blocked.cells[Vector2i(14, y)] = true
	var spot := FROM
	var seconds := 0.0
	while not route.is_stuck() and seconds < 10.0:
		spot = route.step(spot, 0.05, blocked)
		seconds += 0.05
	t.ok(route.is_stuck() and not route.is_there(), "stuck after %.1f s" % seconds)
