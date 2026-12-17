extends "res://tests/helper.gd"

# Z with a bed nearby: which bed, the way there, and getting in at the end.

const NEAR_BED := Vector2i(24, 8)
const FAR_BED := Vector2i(30, 8)
# Where Sam starts in these tests.
const HERE := Plot.START + PLAYS_AT


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.state.hour = 21.0


func put(what: String, cell: Vector2i, extra := {}, turn := 0) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": turn, "left": 0, "by": SAM}.merged(extra, true)})
	return id


func find(skip := []) -> Dictionary:
	return ToBed.nearest(land.state, HERE, Plot.blocked(land.state), skip)


func test_the_nearer_one(t):
	begin()
	var near := put("bed", NEAR_BED)
	put("swag", FAR_BED)
	t.eq(find().get("bed"), near, "")


# A swag leaves you sore, so a proper bed nearby comes first, even if it's further.
func test_a_proper_bed_first(t):
	begin()
	put("swag", NEAR_BED)
	var bed := put("bed", FAR_BED)
	t.eq(find().get("bed"), bed, "")
	land.state.builds[bed].cell = Vector2i(22, 26)
	t.eq(find().get("bed"), bed - 1, "the bed's too far, so the swag")


func test_not_one_thats_taken_or_unfinished(t):
	begin()
	var near := put("bed", NEAR_BED)
	var far := put("swag", FAR_BED)
	land.set_person(JO, {"asleep": true, "bed": near})
	t.eq(find().get("bed"), far, "someone's in it")
	land.set_person(JO, {"asleep": false, "bed": 0})
	land.state.builds[near].left = 2
	t.eq(find().get("bed"), far, "not finished")
	land.state.builds[near].left = 0
	t.eq(find([near]).get("bed"), far, "already found taken")
	t.eq(ToBed.nearest(land.state, HERE, Plot.blocked(land.state), [], far).get("bed"), far, "the one I said yes to")
	t.ok(not ToBed.is_free_bed(land.state, 12345) and not ToBed.is_free_bed(land.state, put("crate", Vector2i(10, 10))), "only beds")


func test_only_nearby(t):
	begin()
	put("bed", Vector2i(22, 26))
	t.eq(find(), {}, "about 20 m off")
	var near := put("bed", Vector2i(22, 15))
	t.eq(find().get("bed"), near, "about 10 m off")


func test_none_walled_in(t):
	begin()
	put("bed", NEAR_BED)
	var blocked := Plot.blocked(land.state)
	for cell in Plot.cells(Rect2i(NEAR_BED - Vector2i.ONE, Vector2i(3, 4))):
		if not blocked.is_taken(cell):
			blocked.cells[cell] = true
	t.eq(ToBed.nearest(land.state, HERE, blocked), {}, "")


func test_already_beside_it(t):
	begin()
	var id := put("bed", NEAR_BED)
	var beside := Vector2(NEAR_BED) + Vector2(-0.5, 0.5)
	var found := ToBed.nearest(land.state, beside, Plot.blocked(land.state))
	t.eq([found.get("bed"), found.get("way", []).size()], [id, 1], "")
	t.ok(ToBed.new(found).is_there(), "nowhere to walk")


# Every way, for beds turned every way, has nothing to walk through, and the host lets me in at the end of it.
func test_in_at_the_end(t):
	for turn in 4:
		begin()
		var id := put("bed", NEAR_BED, {}, turn)
		var blocked := Plot.blocked(land.state)
		var found := find()
		var way: Array = found.get("way", [])
		t.ok(found.get("bed") == id and way.size() >= 2 and way[0] == HERE, "turn %d" % turn)
		for i in way.size() - 1:
			t.ok(Arrival._is_clear(way[i], way[i + 1], blocked), "turn %d, nothing to walk through" % turn)
		land.stand(SAM, way[-1])
		t.eq(land.request(SAM, "lie_down", {"bed": id}), "", "turn %d" % turn)


func test_walking_there(t):
	begin()
	put("bed", FAR_BED)
	var blocked := Plot.blocked(land.state)
	var walk := ToBed.new(find())
	t.ok(not walk.has_moved(land.state), "")
	var spot := HERE
	var seconds := 0.0
	var is_free := true
	while not walk.is_there() and seconds < 10.0:
		spot = walk.step(spot, 0.05, blocked)
		is_free = is_free and Walking.is_free(spot, blocked)
		seconds += 0.05
	t.ok(walk.is_there() and seconds < HERE.distance_to(Vector2(FAR_BED)) / Walking.SPEED + 1.0, "there in %.2f s" % seconds)
	t.ok(is_free and not walk.is_stuck(), "")
	land.state.builds[walk.bed].turn = 1
	t.ok(walk.has_moved(land.state), "turned round")


# A fast PC takes tiny steps, hundreds a second. That's still getting somewhere.
func test_not_stuck_at_a_high_frame_rate(t):
	begin()
	put("bed", FAR_BED)
	var blocked := Plot.blocked(land.state)
	var walk := ToBed.new(find())
	var spot := HERE
	var seconds := 0.0
	while not walk.is_there() and not walk.is_stuck() and seconds < 10.0:
		spot = walk.step(spot, 1.0 / 500.0, blocked)
		seconds += 1.0 / 500.0
	t.ok(walk.is_there() and not walk.is_stuck(), "there in %.2f s" % seconds)


func test_stuck_when_something_is_in_the_way(t):
	begin()
	put("bed", FAR_BED)
	var walk := ToBed.new(find())
	var blocked := Plot.blocked(land.state)
	var spot := HERE
	for x in range(24, 31):
		for y in range(-1, 20):
			blocked.cells[Vector2i(x, y)] = true
	blocked.cells.erase(Vector2i(FAR_BED))
	# It slides along the wall as far as that gets it nearer, then it's stuck.
	var seconds := 0.0
	while not walk.is_stuck() and seconds < 10.0:
		spot = walk.step(spot, 0.05, blocked)
		seconds += 0.05
	t.ok(walk.is_stuck() and not walk.is_there() and seconds < 6.0, "stuck after %.2f s" % seconds)
	t.ok(spot.x <= 24.0 - Walking.ELBOW + 0.01, "against the wall")
