extends RefCounted

# People bump into what they can see, not the tiles it stands on: round trunks and rocks they slide past, bushes they push
# through, and corners they only clip they go round.

const FRAME := 1.0 / 60.0


static func _grown(things: Dictionary) -> Obstacles:
	var out := Obstacles.new()
	for cell in things:
		out.grown[cell] = things[cell]
	return out


static func _walk(spot: Vector2, direction: Vector2, seconds: float, blocked: Obstacles) -> Vector2:
	for i in roundi(seconds / FRAME):
		spot = Walking.step(spot, direction, FRAME, blocked)
	return spot


static func _foot(cell: Vector2i, what: String) -> Vector2:
	return WildBody.placed(cell, what).foot


# A row of gums along the way, one in every tile: it used to be a wall.
func test_through_a_row_of_trees(t):
	var row := {}
	for x in range(10, 30):
		row[Vector2i(x, 10)] = "gum"
	var blocked := _grown(row)
	var crossed := 0
	for x in range(11, 28):
		# Between two of them.
		var one := _foot(Vector2i(x, 10), "gum")
		var other := _foot(Vector2i(x + 1, 10), "gum")
		var gap := (one.x + other.x) / 2.0
		var room: float = one.distance_to(other) - WildBody.of(Vector2i(x, 10), "gum")[1] - WildBody.of(Vector2i(x + 1, 10), "gum")[1]
		var spot := _walk(Vector2(gap, 7.5), Vector2.DOWN, 3.0, blocked)
		if spot.y > 12.0:
			crossed += 1
			t.ok(room > Walking.ELBOW * 2.0, "only where there's room, not %.2f at %d" % [room, x])
		else:
			t.ok(room < Walking.ELBOW * 2.0 + 0.05, "%.2f is room enough at %d" % [room, x])
	t.ok(crossed >= 12, "through most gaps: %d of 17" % crossed)


func test_round_a_trunk(t):
	var cell := Vector2i(20, 10)
	var blocked := _grown({cell: "gum"})
	var foot := _foot(cell, "gum")
	for off in [0.05, -0.05, 0.15, -0.3]:
		var spot := _walk(Vector2(foot.x + off, foot.y - 2.0), Vector2.DOWN, 1.5, blocked)
		t.ok(spot.y > foot.y + 1.0, "past it from %.2f off, at %s" % [off, spot])
		t.ok(absf(spot.x - foot.x) < 0.6, "and not far out of the way: %s" % spot)
	# Straight at it, nobody walks through it.
	var head_on := _walk(Vector2(foot.x, foot.y - 2.0), Vector2.DOWN, 1.5, blocked)
	t.ok(head_on.distance_to(foot) >= WildBody.of(cell, "gum")[1] + Walking.ELBOW - 0.01, "not through it: %s" % head_on)


func test_a_tree_only_takes_its_trunk(t):
	var cell := Vector2i(20, 10)
	var blocked := _grown({cell: "gum"})
	var foot := _foot(cell, "gum")
	t.ok(not Walking.is_free(foot, blocked), "the trunk")
	t.ok(not Walking.is_free(foot + Vector2(0.4, 0.0), blocked), "right up against it")
	t.ok(Walking.is_free(foot + Vector2(0.55, 0.0), blocked), "beside it")
	t.ok(Walking.is_free(Vector2(cell) + Vector2(0.02, 0.02), blocked), "the corner of its tile")
	# The rest stay off its tile.
	t.ok(blocked.is_taken(cell) and not blocked.is_open(cell + Vector2i.LEFT, cell), "travellers go round")


func test_too_close_to_squeeze_between(t):
	var blocked := Obstacles.new()
	blocked.boxes[1] = Box.of(Vector2(20.0, 10.0), Vector2.ZERO)
	blocked.boxes[2] = Box.of(Vector2(20.5, 10.0), Vector2.ZERO)
	var spot := Vector2(20.25, 8.0)
	for i in 180:
		spot = Walking.step(spot, Vector2.DOWN, FRAME, blocked)
		t.ok(Walking.is_free(spot, blocked), "never in either")
	t.ok(spot.y < 10.0, "no way between: %s" % spot)


func test_pushing_through_a_bush(t):
	var cell := Vector2i(20, 10)
	var bush := _grown({cell: "bush"})
	var open := Obstacles.new()
	var from := Vector2(_foot(cell, "bush").x, 8.0)
	var slow := _walk(from, Vector2.DOWN, 1.0, bush)
	var fast := _walk(from, Vector2.DOWN, 1.0, open)
	t.ok(slow.y > 9.0, "it doesn't stop anyone: %s" % slow)
	t.ok(fast.y - slow.y > 0.4, "but it slows them: %.2f against %.2f" % [slow.y, fast.y])
	t.near(bush.slowing(_foot(cell, "bush")), 0.5, "half speed in the middle")
	t.near(bush.slowing(_foot(cell, "bush") + Vector2(0.7, 0.0)), 1.0, "full speed beside it")
	t.ok(bush.is_taken(cell), "travellers still go round")


func test_round_a_corner_only_clipped(t):
	var blocked := Obstacles.new()
	blocked.cells[Vector2i(20, 10)] = true
	# Its left edge is at 20.0, so someone whose middle's at 19.85 clips it by 0.13.
	var spot := _walk(Vector2(19.85, 8.0), Vector2.DOWN, 1.5, blocked)
	t.ok(spot.y > 11.5, "round it: %s" % spot)
	# Square on, they stop.
	var square := _walk(Vector2(20.5, 8.0), Vector2.DOWN, 1.5, blocked)
	t.near(square.y, 10.0 - Walking.ELBOW, "stopped at it")
	t.near(square.x, 20.5, "and not sideways")
	# Further in than a clip, they stop too.
	var deep := _walk(Vector2(20.1, 8.0), Vector2.DOWN, 1.5, blocked)
	t.ok(deep.y < 10.0, "stopped: %s" % deep)


func test_never_pushed_into_a_wall(t):
	var cell := Vector2i(20, 10)
	var blocked := _grown({cell: "boulder"})
	var foot := _foot(cell, "boulder")
	# A wall along the left of the boulder's tile, right beside it.
	for y in range(8, 13):
		blocked.edges[Edges.between(Vector2i(19, y), Vector2i(20, y))] = true
	var spot := Vector2(20.3, 8.0)
	for i in 180:
		spot = Walking.step(spot, Vector2.DOWN, FRAME, blocked)
		t.ok(Walking.is_free(spot, blocked), "never in the wall or the boulder: %s" % spot)
	t.ok(spot.x > 20.0, "this side of the wall: %s, boulder at %s" % [spot, foot])


func test_out_from_on_top_of_a_trunk(t):
	var cell := Vector2i(20, 10)
	var blocked := _grown({cell: "gum"})
	var out := Walking.way_out(_foot(cell, "gum"), blocked)
	t.ok(Walking.is_free(out, blocked), "free at %s" % out)
	t.ok(out.distance_to(_foot(cell, "gum")) < 1.6, "and close by")


func test_log_lies_along_its_tile(t):
	var cell := Vector2i(20, 10)
	var blocked := _grown({cell: "log"})
	var body := WildBody.of(cell, "log")
	var along := Vector2.DOWN.rotated(body[0].angle)
	var foot := _foot(cell, "log")
	t.ok(not Walking.is_free(foot + along * 0.5, blocked), "along it")
	t.ok(Walking.is_free(foot + along.orthogonal() * 0.55, blocked), "beside it")


func test_what_planners_see_is_unchanged(t):
	var state := {"wild": {Vector2i(5, 5): "gum", Vector2i(6, 5): "bush", Vector2i(7, 5): "grass", Vector2i(8, 5): "rock"}, "builds": {}, "walls": {}}
	var blocked := Plot.blocked(state)
	for cell in [Vector2i(5, 5), Vector2i(6, 5), Vector2i(8, 5)]:
		t.ok(blocked.is_taken(cell), "%s" % cell)
		t.ok(not blocked.is_open(cell + Vector2i.UP, cell), "%s" % cell)
	t.ok(not blocked.is_taken(Vector2i(7, 5)) and blocked.is_open(Vector2i(7, 4), Vector2i(7, 5)), "grass isn't in anyone's way")
	t.ok(blocked.cells.is_empty(), "nothing grown takes a whole tile from people")


# However thick the bush, a step only looks at the tiles round it.
func test_a_thick_forest_is_quick(t):
	var all := {}
	for x in Plot.SIZE.x:
		for y in Plot.SIZE.y:
			all[Vector2i(x, y)] = ["gum", "wattle", "bush", "rock"][(x * 7 + y * 3) % 4]
	var blocked := _grown(all)
	var spot := Vector2(20.5, 10.5)
	var started := Time.get_ticks_usec()
	for i in 600:
		spot = Walking.step(spot, Vector2.from_angle(i * 0.05), FRAME, blocked)
	var each := (Time.get_ticks_usec() - started) / 600.0
	# A frame is about 16000 of them.
	t.ok(each < 1000.0, "%.0f microseconds a step" % each)


# The stump's wider than the trunk was, so whoever cut it down is just inside it: they're eased straight back out.
func test_out_of_the_stump_they_cut(t):
	for x in range(10, 30):
		var cell := Vector2i(x, 10)
		var blocked := _grown({cell: "gum"})
		var spot := _walk(Vector2(_foot(cell, "gum").x + 0.1, 8.0), Vector2.DOWN, 1.0, blocked)
		blocked.grown[cell] = "gum_stump"
		var out := Walking.way_out(spot, blocked)
		t.ok(Walking.is_free(out, blocked), "free at %s" % out)
		t.ok(out.distance_to(spot) < 0.15, "and barely moved: %.2f" % out.distance_to(spot))


# How far a corner can be clipped and still be gone round: up to Walking.SLIP.
func test_how_much_of_a_corner_is_gone_round(t):
	var blocked := Obstacles.new()
	blocked.cells[Vector2i(20, 10)] = true
	var slips := _walk(Vector2(20.0 - Walking.ELBOW + 0.19, 8.0), Vector2.DOWN, 1.5, blocked)
	t.ok(slips.y > 11.5, "clipped by 0.19, round it: %s" % slips)
	var stops := _walk(Vector2(20.0 - Walking.ELBOW + 0.22, 8.0), Vector2.DOWN, 1.5, blocked)
	t.near(stops.y, 10.0 - Walking.ELBOW, "clipped by 0.22, stopped")


# The end of a wall too, but never across it.
func test_round_the_end_of_a_wall(t):
	var blocked := Obstacles.new()
	# Along the top of tiles (20, 10) to (22, 10), ending at x 23.
	for x in range(20, 23):
		blocked.edges[Edges.between(Vector2i(x, 9), Vector2i(x, 10))] = true
	var spot := _walk(Vector2(23.0 + Walking.ELBOW - 0.1, 8.5), Vector2.DOWN, 1.5, blocked)
	t.ok(spot.y > 11.0, "round its end: %s" % spot)
	var face := _walk(Vector2(21.5, 8.5), Vector2.DOWN, 1.5, blocked)
	t.ok(face.y < 10.0, "not through it: %s" % face)
	t.near(face.x, 21.5, "and not along it")
