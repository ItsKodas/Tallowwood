extends "res://tests/helper.gd"

# Which side of a bed or swag someone gets in from: a long side that's free, the nearer one if both are, or else over the
# foot. Never through a wall, or into anything solid. Every turn, walls on either side and both, and corners.

const CELL := Vector2i(21, 20)
const KINDS := ["bed", "swag"]


func begin() -> void:
	start()
	clear_land()


func put(what: String, turn: int, cell := CELL) -> Dictionary:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": turn, "left": 0, "by": SAM}})
	return land.state.builds[id]


# A wall all along one side of it: way is which way out from it, in tiles.
func wall(build: Dictionary, way: Vector2i) -> void:
	var rect := Plot.area(build)
	for cell in Plot.cells(rect):
		if not rect.has_point(cell + way):
			land.change({"do": "piece", "at": Edges.between(cell, cell + way), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})


static func feet_of(build: Dictionary) -> Vector2:
	return Vector2.from_angle(Plot.angle_of(build) + PI / 2.0)


# Out from one long side, in tiles: the one on my left lying in it with mine true.
static func across(build: Dictionary, is_mine := true) -> Vector2i:
	var out := Vector2i(feet_of(build).orthogonal().round())
	return out if is_mine else -out


# Where I am, a little way out from the side I'm on.
static func mine(build: Dictionary) -> Vector2:
	return Plot.middle_of(build) + Vector2(across(build)) * 1.4 + feet_of(build) * 0.3


func way(build: Dictionary) -> Dictionary:
	return ToBed.way_in(build, mine(build), Plot.blocked(land.state))


# Each kind of bed at every turn, on fresh land, with whatever done to it.
func each(t, check: Callable) -> void:
	for what in KINDS:
		for turn in 4:
			begin()
			var build := put(what, turn)
			check.call(t, build, "%s turned %d" % [what, turn])


func test_nearer_side_with_nothing_in_the_way(t):
	each(t, func(t, build, label):
		var got := way(build)
		t.ok(got.side.is_equal_approx(Vector2(across(build))), "%s: my side, got %s" % [label, got.side])
		t.near(absf(got.side.dot(feet_of(build))), 0.0, "%s: a long side" % label)
		var middle := Plot.middle_of(build)
		t.ok(got.edge.is_equal_approx(middle + got.side * ToBed.SITS_IN[build.what]), "%s: sits on the edge" % label)
		t.ok(got.stand.is_equal_approx(middle + got.side * (ToBed.SITS_IN[build.what] + ToBed.STANDS_OFF)), "%s: stands off it" % label)
		var other := ToBed.way_in(build, Plot.middle_of(build) - Vector2(across(build)) * 1.4, Plot.blocked(land.state))
		t.ok(other.side.is_equal_approx(-Vector2(across(build))), "%s: from the other side, that side" % label))


func test_wall_on_my_side(t):
	each(t, func(t, build, label):
		wall(build, across(build))
		t.ok(way(build).side.is_equal_approx(-Vector2(across(build))), "%s: the other long side" % label))


func test_wall_on_the_other_side(t):
	each(t, func(t, build, label):
		wall(build, across(build, false))
		t.ok(way(build).side.is_equal_approx(Vector2(across(build))), "%s: still mine" % label))


func test_walls_both_sides(t):
	each(t, func(t, build, label):
		wall(build, across(build))
		wall(build, across(build, false))
		var got := way(build)
		t.ok(got.side.is_equal_approx(feet_of(build)), "%s: over the foot, got %s" % [label, got.side])
		t.ok(got.edge.is_equal_approx(Plot.middle_of(build) + feet_of(build) * ToBed.FOOT), "%s: sits on the foot" % label))


func test_corner(t):
	each(t, func(t, build, label):
		var feet := Vector2i(feet_of(build).round())
		wall(build, across(build))
		wall(build, -feet)
		t.ok(way(build).side.is_equal_approx(-Vector2(across(build))), "%s: walled my side and the head: the other side" % label))
	each(t, func(t, build, label):
		var feet := Vector2i(feet_of(build).round())
		wall(build, across(build))
		wall(build, feet)
		t.ok(way(build).side.is_equal_approx(-Vector2(across(build))), "%s: walled my side and the foot: the other side" % label))
	each(t, func(t, build, label):
		var feet := Vector2i(feet_of(build).round())
		wall(build, across(build, false))
		wall(build, -feet)
		t.ok(way(build).side.is_equal_approx(Vector2(across(build))), "%s: walled the other side and the head: mine" % label))


func test_something_solid_beside_it(t):
	each(t, func(t, build, label):
		var beside: Vector2i = Plot.cells(Plot.area(build))[0] + across(build)
		put("crate", 0, beside)
		t.ok(way(build).side.is_equal_approx(-Vector2(across(build))), "%s: a crate on my side: the other side" % label))


func test_walled_all_round(t):
	each(t, func(t, build, label):
		var feet := Vector2i(feet_of(build).round())
		for side in [across(build), across(build, false), feet, -feet]:
			wall(build, side)
		var got := way(build)
		t.ok(got.get("is_straight", false), "%s: no side free, so straight in" % label)
		t.eq(got.stand, mine(build), "%s: from where I am" % label))


# In an alcove, walled along both long sides with a crate at the foot, coming from the head end: straight to the nearest
# edge there's no wall in front of, from where they are, never round to a walled side.
func test_alcove(t):
	each(t, func(t, build, label):
		var feet := feet_of(build)
		wall(build, across(build))
		wall(build, across(build, false))
		put("crate", 0, Vector2i((Plot.middle_of(build) + feet * 1.5).floor()))
		var from := Plot.middle_of(build) - feet * 1.6
		var blocked := Plot.blocked(land.state)
		var got := ToBed.way_in(build, from, blocked)
		t.ok(got.get("is_straight", false), "%s: straight in" % label)
		t.eq(got.stand, from, "%s: from where I am" % label)
		t.ok(Edges.is_clear(from, got.edge, blocked.edges), "%s: no wall between me and where I sit" % label))


# Wherever it chooses, there's room to stand and no wall between there and the bed.
func test_stand_is_free_and_clear(t):
	each(t, func(t, build, label):
		var feet := Vector2i(feet_of(build).round())
		for walls in [[], [across(build)], [across(build, false)], [across(build), across(build, false)], [across(build), -feet], [across(build), feet]]:
			begin()
			build = put(build.what, build.turn)
			for side in walls:
				wall(build, side)
			var blocked := Plot.blocked(land.state)
			var got := way(build)
			t.ok(Walking.is_free(got.stand, blocked), "%s, walls %s: room to stand at %s" % [label, walls, got.stand])
			t.ok(Edges.is_clear(got.stand, Plot.middle_of(build), blocked.edges), "%s, walls %s: no wall in the way" % [label, walls]))


# Swags side by side: a swag isn't solid, but nobody stands on the next one to get into theirs.
func test_not_from_the_next_swag(t):
	for turn in 4:
		begin()
		var mine_one := put("swag", turn)
		var next: Vector2i = Plot.cells(Plot.area(mine_one))[0] + across(mine_one)
		put("swag", turn, next)
		var got := ToBed.way_in(mine_one, mine(mine_one), Plot.blocked(land.state), ToBed.beds_of(land.state))
		t.ok(got.side.is_equal_approx(-Vector2(across(mine_one))), "turned %d: the side away from the other swag, got %s" % [turn, got.side])


# Coming at it end on, a little either side of the middle line as each PC draws them: the same side every time.
func test_end_on_is_always_the_same_side(t):
	each(t, func(t, build, label):
		var feet := feet_of(build)
		var sides := []
		for off in [-0.08, -0.01, 0.0, 0.01, 0.08]:
			var from: Vector2 = Plot.middle_of(build) + feet * 1.6 + Vector2(across(build)) * off
			sides.append(ToBed.way_in(build, from, Plot.blocked(land.state)).side)
		t.ok(sides.all(func(side): return side.is_equal_approx(sides[0])), "%s: %s" % [label, sides]))
