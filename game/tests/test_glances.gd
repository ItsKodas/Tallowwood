extends "res://tests/helper.gd"

# Strangers look about at what's around as they go, most of all at what we've made, and wave at a passing truck.

const FRAME := 1.0 / 60.0


func _luck() -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = 11
	return out


func test_nothing_behind_them_is_picked(t):
	var things := [{"at": Vector2(-3.0, 0.0), "worth": 3.0}, {"at": Vector2(-2.0, 1.0), "worth": 1.0}]
	var luck := _luck()
	for i in 50:
		t.eq(Glances.pick(Vector2.ZERO, 0.0, things, luck), null, "")


func test_friends_work_is_looked_at_most(t):
	var sign := Vector2(3.0, 0.5)
	var things := [{"at": sign, "worth": 3.0}, {"at": Vector2(3.0, -0.5), "worth": 1.0}, {"at": Vector2(20.0, 0.0), "worth": 3.0}]
	var luck := _luck()
	var at_sign := 0
	for i in 1000:
		var picked: Variant = Glances.pick(Vector2.ZERO, 0.0, things, luck)
		t.ok(picked != Vector2(20.0, 0.0), "too far to see")
		at_sign += 1 if picked == sign else 0
	t.ok(at_sign >= 650 and at_sign <= 850, "%d of 1000 at the sign" % at_sign)


func test_the_head_never_turns_all_the_way(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	one.stand_at(Vector2.ZERO, 0.0, FRAME)
	one.glance(Vector2(-3.0, 0.0))
	for i in 120:
		one.stand_at(Vector2.ZERO, 0.0, FRAME)
	t.ok(absf(one._neck.rotation.y) <= Person.LOOKS_ROUND + 0.05, "turned %s" % one._neck.rotation.y)
	one.glance(Vector2(0.0, 3.0))
	for i in 120:
		one.stand_at(Vector2.ZERO, 0.0, FRAME)
	t.ok(absf(one._neck.rotation.y) > 0.3, "looks to the side: %s" % one._neck.rotation.y)
	one.free()


func test_glancing_keeps_them_walking(t):
	var steps := []
	for is_glancing in [false, true]:
		var one := Person.new()
		one.wear(Looks.clean({}))
		var x := 0.0
		for i in 572:
			x += 2.1 * FRAME
			if is_glancing and i % 90 == 0:
				one.glance(Vector2(x + 2.0, 3.0) if i % 180 == 0 else null)
			one.stand_at(Vector2(x, 0.0), 0.0, FRAME)
		steps.append(one.steps())
		one.free()
	t.eq(steps[0], steps[1], "the same steps")


func test_wave_at_a_passing_truck(t):
	start()
	var was := Session.state
	Session.state = land.state
	land.state.hour = 18.0
	var highway := Highway.new()
	var shopper := [77, 20.5, 2.5, -PI / 2.0, -1, -1.0]
	var waves := 0
	var semi_x := 40.0
	for frame in 60 * 8:
		semi_x -= Traffic.CRUISE * FRAME
		if frame % 6 == 0:
			highway.hear({"vehicles": PackedFloat32Array([900, Traffic.LENGTHS.keys().find("semi"), semi_x, 0.0, Traffic.CRUISE, -1, Traffic.DRIVING, 0.0, 0.0]), "people": PackedFloat32Array(shopper)})
		highway.step(FRAME, 0.0)
		var manner: Manner = highway._shoppers[77].person.manner
		if manner._next == "wave":
			waves += 1
			manner._next = ""
	Session.state = was
	highway.free()
	t.eq(waves, 1, "waved once")
