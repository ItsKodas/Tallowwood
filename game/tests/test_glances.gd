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


# How many waves someone standing at this hour, facing this way, gives a semi driving past.
func _waves(id: int, hour: float, facing: float) -> int:
	var was := Session.state
	Session.state = land.state
	land.state.hour = hour
	var highway := Highway.new()
	var shopper := [id, 20.5, 2.5, facing, -1, -1.0]
	PersonLook.body(highway.look_of(id))
	var waves := 0
	var semi_x := 40.0
	for frame in 60 * 8:
		semi_x -= Traffic.CRUISE * FRAME
		if frame % 6 == 0:
			highway.hear({"vehicles": PackedFloat32Array([900, Traffic.LENGTHS.keys().find("semi"), semi_x, 0.0, Traffic.CRUISE, -1, Traffic.DRIVING, 0.0, 0.0, 0.0, -1.0, 0.0]), "people": PackedFloat32Array(shopper)})
		highway.step(FRAME, 0.0)
		var manner: Manner = highway._shoppers[id].person.manner
		if manner._next == "wave":
			waves += 1
			manner._next = ""
	Session.state = was
	highway.free()
	return waves


# The first of these ids who'd wave at truck 900, or wouldn't.
func _one_who(waves: bool) -> int:
	for id in range(1, 200):
		if Glances.waves_at(id, 900) == waves:
			return id
	return -1


# At dusk, some lift a hand to a passing truck, once.
func test_wave_at_a_passing_truck(t):
	start()
	t.eq(_waves(_one_who(true), 18.0, -PI / 2.0), 1, "waved once")


func test_some_never_wave(t):
	start()
	t.eq(_waves(_one_who(false), 18.0, -PI / 2.0), 0, "not everyone waves")


func test_no_waving_in_the_day(t):
	start()
	t.eq(_waves(_one_who(true), 12.0, -PI / 2.0), 0, "not at midday")


func test_no_waving_with_their_back_to_it(t):
	start()
	t.eq(_waves(_one_who(true), 18.0, PI / 2.0), 0, "facing away")


# About one in four, so a crowd doesn't wave as one.
func test_about_one_in_four_wave(t):
	var waves := 0
	for id in range(1, 401):
		if Glances.waves_at(id, 900 + id % 7):
			waves += 1
	t.ok(waves > 70 and waves < 130, "%d of 400" % waves)


# How often someone of this kind picks the garden over a build of the same worth, both in sight.
func _soil_share(kind: String) -> float:
	var things := [{"at": Vector2(3.0, 0.5), "worth": Glances.OURS, "what": "soil"}, {"at": Vector2(3.0, -0.5), "worth": Glances.OURS, "what": "build"}]
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var soil := 0
	for i in 1000:
		var picked: Variant = Glances.pick(Vector2.ZERO, 0.0, things, luck, kind)
		soil += 1 if picked == things[0].at else 0
	return soil / 1000.0


func test_farmers_look_at_the_garden(t):
	var farmer := _soil_share("farmer")
	var local := _soil_share("local")
	t.ok(farmer >= 0.6 and farmer <= 0.73, "a farmer: %.3f" % farmer)
	t.ok(local >= 0.43 and local <= 0.57, "a local: %.3f" % local)


func test_travellers_look_about_most(t):
	t.ok(Glances.every("traveller").y < Glances.every("local").y, "more often")
	t.eq(Glances.every("local"), Glances.EVERY, "everyone else as before")
