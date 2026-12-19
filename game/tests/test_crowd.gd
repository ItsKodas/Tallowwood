extends "res://tests/helper.gd"

# Strangers and staff step round each other, keep left, and make way for us. Nobody waits for good behind anyone.

const FRAME := 1.0 / 60.0
# A wall of rocks down x = 15, with a gap one cell wide at y = 8.
const WALL_X := 15
const GAP := Vector2i(15, 8)


func _open() -> void:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9


func _wall_with_a_gap() -> void:
	for y in range(2, 15):
		if Vector2i(WALL_X, y) != GAP:
			grow(Vector2i(WALL_X, y), "rock")


static func _middle(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2.ONE * 0.5


# Someone shopping, on their way from one cell to another.
func _shopper(id: int, from: Vector2i, to: Vector2i, extra := {}) -> Dictionary:
	var way: Variant = Plot.way(from, {to: true}, land.in_the_way())
	var out := {"id": id, "at": _middle(from), "facing": 0.0, "way": way if way != null else [], "doing": "in", "item": "", "wait": 0.0, "carries": "", "seat": {}, "speed": 2.1}
	out.merge(extra, true)
	land.traffic.shoppers.append(out)
	return out


# Everyone takes a step. Gives how many are still walking.
func _step_all() -> int:
	land.traffic.crowd_frame()
	var walking := 0
	for one in land.traffic.shoppers:
		if not one.way.is_empty() and one.wait <= 0.0 and one.doing != "sitting":
			land.traffic._walk(one, FRAME)
			walking += 1
	for one in land.staff.walkers:
		if not one.way.is_empty():
			land.staff._walk(one, FRAME)
			walking += 1
	return walking


func _left_of(way: Vector2) -> Vector2:
	return Vector2(way.y, -way.x)


func test_head_on_they_pass(t):
	_open()
	var one := _shopper(1, Vector2i(8, 8), Vector2i(22, 8))
	var other := _shopper(2, Vector2i(22, 8), Vector2i(8, 8))
	var closest := 99.0
	var asides := [0.0, 0.0]
	for i in 60 * 12:
		if _step_all() == 0:
			break
		closest = minf(closest, one.at.distance_to(other.at))
		if absf(one.at.x - other.at.x) < 0.5:
			asides = [one.get("aside", Vector2.ZERO).dot(_left_of(Vector2.RIGHT)), other.get("aside", Vector2.ZERO).dot(_left_of(Vector2.LEFT))]
	t.ok(closest >= Crowd.APART * 0.9, "never closer than %s" % closest)
	t.ok(asides[0] > 0.05 and asides[1] > 0.05, "each to their own left: %s" % [asides])
	t.ok(one.way.is_empty() and other.way.is_empty(), "both got there")


func test_doorway_never_locks(t):
	_open()
	_wall_with_a_gap()
	var one := _shopper(1, Vector2i(12, 8), Vector2i(18, 8))
	var other := _shopper(2, Vector2i(18, 8), Vector2i(12, 8))
	var through := 99.0
	for i in 60 * 10:
		_step_all()
		if one.at.x > WALL_X + 1.0 and other.at.x < WALL_X:
			through = i * FRAME
			break
	# Three cells each way to the gap at a walk, and then a wait for the other.
	t.ok(through <= 4.0, "both through in %s seconds" % through)


func test_stepping_aside_stays_on_open_ground(t):
	_open()
	for cell in [Vector2i(14, 4), Vector2i(14, 5), Vector2i(19, 9), Vector2i(20, 9), Vector2i(21, 9)]:
		grow(cell, "rock")
	build(SAM, "crate", Vector2i(16, 7))
	var car := land.traffic.add(true, "car")
	car.merge({"doing": Traffic.PARKED, "x": 17.0, "y": Plot.LAYBY, "spot": 17.0, "wants": [], "speed": 0.0}, true)
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var walkers := []
	for i in 20:
		var from := Vector2i(luck.randi_range(9, 12), luck.randi_range(1, 12))
		var to := Vector2i(luck.randi_range(22, 26), luck.randi_range(1, 12))
		if i % 2 == 1:
			var swap := from
			from = to
			to = swap
		walkers.append(_shopper(i + 1, from, to))
	var blocked := land.in_the_way()
	var box := Box.of(Vector2(car.x, car.y), Vector2(Traffic.LENGTHS.car, Traffic.HALF_WIDE * 2.0))
	var bad := []
	for i in 60 * 20:
		if _step_all() == 0:
			break
		for one in walkers:
			if not Walking.is_free(one.at, blocked):
				bad.append(one.at)
			var aside: Vector2 = one.get("aside", Vector2.ZERO)
			if box.far_from(one.at - aside) >= 0.5 and box.far_from(one.at) < 0.49:
				bad.append(one.at)
	t.eq(bad.slice(0, 5), [], "everyone on open ground")


func test_a_still_player_is_passed(t):
	_open()
	_wall_with_a_gap()
	var one := _shopper(1, Vector2i(11, 8), Vector2i(19, 8))
	var most_held := 0.0
	var through := 99.0
	for i in 60 * 10:
		land.crowd.players_at({SAM: _middle(GAP)})
		_step_all()
		most_held = maxf(most_held, one.get("held", 0.0))
		if one.at.x > WALL_X + 1.5:
			through = i * FRAME
			break
	t.ok(most_held >= 1.0, "waited %s" % most_held)
	t.ok(through <= 4.5 / Traffic.WALK + Crowd.PASSES_AFTER + 0.5, "then walked through, in %s" % through)


func test_they_make_room_for_a_moving_player(t):
	_open()
	var one := _shopper(1, Vector2i(8, 8), Vector2i(24, 8))
	var player := Vector2(26.5, 8.5)
	var aside_then := -1.0
	for i in 60 * 6:
		player.x -= Walking.SPEED * FRAME
		land.crowd.players_at({SAM: player})
		_step_all()
		var guessed := player + Vector2.LEFT * Walking.SPEED * Crowd.GUESSES_AHEAD
		if aside_then < 0.0 and guessed.distance_to(one.at) < Crowd.APART + 0.2:
			aside_then = one.get("aside", Vector2.ZERO).length()
		if player.x < one.at.x - 1.0:
			break
	t.ok(aside_then >= 0.2, "stepped %s aside before they met" % aside_then)


func test_staff_are_never_held_long(t):
	_open()
	_wall_with_a_gap()
	# Boxed in, in the gap, going nowhere.
	_shopper(1, GAP, GAP, {"doing": "applying"})
	var walker := {"name": "Kim", "id": 77, "at": Vector2(11.5, 8.5), "facing": 0.0, "way": Plot.way(Vector2i(11, 8), {Vector2i(19, 8): true}, land.in_the_way()), "doing": "to_post", "carries": "", "wait": 0.0, "seen": 0}
	land.staff.walkers.append(walker)
	var most_held := 0.0
	for i in 60 * 10:
		_step_all()
		most_held = maxf(most_held, walker.get("held", 0.0))
		if walker.way.is_empty():
			break
	t.ok(walker.way.is_empty(), "got there")
	t.ok(most_held <= Crowd.PASSES_AFTER + 0.5, "held %s at most" % most_held)


func test_nobody_waits_for_good_behind_someone_still(t):
	_open()
	_wall_with_a_gap()
	_shopper(1, GAP, GAP, {"doing": "sitting", "way": []})
	var one := _shopper(2, Vector2i(11, 8), Vector2i(19, 8))
	var through := 99.0
	for i in 60 * 10:
		_step_all()
		if one.at.x > WALL_X + 1.5:
			through = i * FRAME
			break
	t.ok(through <= 4.5 / Traffic.WALK + Crowd.PASSES_AFTER + 1.0, "past in %s" % through)


func test_aside_still_moves_on(t):
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	var crate := build(SAM, "crate", Vector2i(24, 3))
	give(SAM, {"wood": 10})
	land.request(SAM, "store_all", {"id": crate})
	var sign := build(SAM, "sign", Vector2i(20, 1))
	land.request(SAM, "paint", {"id": sign, "sells": ["wood"]})
	land.traffic.add(true, "car", ["wood"])
	for i in 4000:
		if not land.traffic.shoppers.is_empty():
			break
		land.traffic.step(0.05)
	var shopper: Dictionary = land.traffic.shoppers[0]
	shopper.aside = Vector2(0.3, 0.0)
	shopper.at += shopper.aside
	for i in 60 * 30:
		land.traffic.step(FRAME)
		if shopper.carries == "wood":
			break
	t.eq(shopper.carries, "wood", "got there and bought it")
	t.eq(land.today.no_way, 0, "")


func test_only_one_new_way_a_frame(t):
	var crowd := Crowd.new()
	for id in range(1, 11):
		crowd.ask_reroute(id)
		crowd.ask_reroute(id)
	var given := []
	for frame in 12:
		crowd.new_frame()
		var first: Variant = crowd.reroute_next()
		t.eq(crowd.reroute_next(), null, "only one in frame %d" % frame)
		if first != null:
			given.append(first)
	t.eq(given, range(1, 11), "each once, in turn")


# Round a corner, they curve into it: no sudden turn, and still on open ground and right where they were going.
func test_turns_are_smooth(t):
	_open()
	# On the inside of the first corner, where the curve goes.
	grow(Vector2i(10, 9), "rock")
	var one := _shopper(1, Vector2i(8, 8), Vector2i(8, 8))
	one.way = [Vector2i(9, 8), Vector2i(10, 8), Vector2i(11, 8), Vector2i(11, 9), Vector2i(11, 10), Vector2i(12, 11), Vector2i(13, 11)]
	var last_at: Vector2 = one.at
	var last_way := Vector2.ZERO
	var sharpest := 0.0
	var facing_most := 0.0
	var last_facing: float = one.facing
	var blocked := land.in_the_way()
	for i in 60 * 6:
		if _step_all() == 0:
			break
		var moved: Vector2 = one.at - last_at
		if moved.length() > 0.001:
			if last_way != Vector2.ZERO:
				sharpest = maxf(sharpest, absf(last_way.angle_to(moved)))
			last_way = moved
		facing_most = maxf(facing_most, absf(angle_difference(last_facing, one.facing)))
		last_facing = one.facing
		last_at = one.at
		t.ok(Walking.is_free(one.at, blocked), "on open ground at %s" % one.at)
	t.ok(one.way.is_empty(), "got there")
	# Within what counts as there, as it always has.
	t.ok(one.at.distance_to(Vector2(13.5, 11.5)) <= 0.021, "right where they were going: %s" % one.at)
	# A quarter turn takes about a third of a second, not one frame.
	t.ok(sharpest < 0.15, "turns at most %s in a frame" % sharpest)
	t.ok(facing_most < 0.15, "and faces round at most %s in a frame" % facing_most)


# Round a corner, someone close behind at the same pace is still behind: the one in front doesn't stop or step aside for them.
func test_round_a_corner_they_look_ahead(t):
	_open()
	var leader := _shopper(2, Vector2i(8, 8), Vector2i(8, 8), {"speed": 2.1})
	leader.way = [Vector2i(9, 8), Vector2i(10, 8), Vector2i(10, 9), Vector2i(10, 10), Vector2i(10, 11)]
	var follower := _shopper(1, Vector2i(8, 8), Vector2i(8, 8), {"speed": 2.1})
	follower.at = Vector2(7.9, 8.5)
	follower.way = [Vector2i(8, 8), Vector2i(9, 8), Vector2i(10, 8), Vector2i(10, 9), Vector2i(10, 10), Vector2i(10, 11)]
	var held := 0.0
	var aside := 0.0
	for i in 60 * 5:
		if _step_all() == 0:
			break
		if not leader.way.is_empty():
			held = maxf(held, leader.get("held", 0.0))
			aside = maxf(aside, leader.get("aside", Vector2.ZERO).length())
	t.eq(held, 0.0, "the one in front never held up")
	t.ok(aside < 0.01, "nor stepped aside: %s" % aside)


# Each box is kept by the squares round it, so whoever's near it only looks at the boxes in their own square.
func test_walkers_see_a_turned_car_turned(t):
	var by_square := Crowd._boxes_of([{"x": 30.0, "y": 12.0, "kind": "car", "facing": PI / 2.0}])
	var boxes := {}
	for square: Vector2i in by_square:
		for box: Box in by_square[square]:
			boxes[box] = true
	t.eq(boxes.size(), 1, "one box")
	t.ok(by_square.has(Vector2i(3, 1)), "in the square it's in: %s" % [by_square.keys()])
	var corners: Array[Vector2] = boxes.keys()[0].corners()
	var xs := corners.map(func(one): return one.x)
	var ys := corners.map(func(one): return one.y)
	t.ok(is_equal_approx(ys.max() - ys.min(), 3.0), "3.0 long along y: %s" % [corners])
	t.ok(is_equal_approx(xs.max() - xs.min(), 2.0 * Traffic.HALF_WIDE), "and as wide as a car along x")
	t.eq(Crowd._boxes_of([{"x": 30.0, "y": 12.0, "kind": "car", "facing": PI / 2.0, "doing": Traffic.IN_SPACE}]), {}, "one in a space is left to the car layer")


# Kept by square, a box is still seen from anywhere near enough to it: just over the edge of a square, or at a corner.
func test_a_walker_near_a_car_over_a_square_edge_keeps_clear(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	for at: Vector2 in [Vector2(31.9, 12.0), Vector2(32.1, 12.0), Vector2(23.95, 15.95), Vector2(24.05, 16.05)]:
		var boxes := Crowd._boxes_of([{"x": at.x, "y": at.y, "kind": "car", "facing": PI / 4.0}])
		# 0.4 off its long side, closer than CLEAR_OF_VEHICLES, stepping aside from 1.0 off.
		var side := Vector2.from_angle(PI / 4.0).orthogonal()
		var spot := at + side * (Traffic.HALF_WIDE + 0.4)
		t.ok(not Crowd._is_clear(spot, at + side * (Traffic.HALF_WIDE + 1.0), blocked, boxes), "too close to a car at %s" % at)
		t.ok(Crowd._is_clear(at + side * (Traffic.HALF_WIDE + 0.6), at + side * (Traffic.HALF_WIDE + 1.0), blocked, boxes), "but not further off, at %s" % at)
