extends "res://tests/helper.gd"

# How vehicles look as they come in and go out, with news of them every tenth of a second.

const FRAME := 1.0 / 60.0


func test_they_turn_smoothly(t):
	for kind in Traffic.LENGTHS:
		start()
		clear_land()
		land.traffic._until_next = [1e9, 1e9]
		var crate := build(SAM, "crate", Vector2i(24, 3))
		land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
		var sign := build(SAM, "sign", Vector2i(20, 1))
		land.request(SAM, "paint", {"id": sign, "sells": ["wood"]})
		var vehicle := land.traffic.add(true, kind, ["wood"])
		var highway := Highway.new()
		var last := {}
		var worst := 0.0
		var most := 0.0
		for frame in 60 * 60:
			land.traffic.step(FRAME)
			if frame % 6 == 0:
				highway.hear(land.traffic.packed())
			highway.step(FRAME, 0.0)
			if not highway._vehicles.has(vehicle.id):
				break
			var turned := wrapf(highway._vehicles[vehicle.id].look.rotation.y - PI, -PI, PI)
			most = maxf(most, absf(turned))
			if last.has("turned"):
				var turning: float = (turned - last.turned) / FRAME
				if last.has("turning"):
					worst = maxf(worst, absf(turning - last.turning))
				last.turning = turning
			last.turned = turned
		highway.free()
		# The delivery truck and the ambulance aren't customers.
		t.eq(land.today.stopped, 0 if kind in Traffic.AT_WORK else 1, "the %s stopped" % kind)
		t.ok(rad_to_deg(worst) < 15.0, "%s: turning never changes by more than %.1f degrees a second in a frame" % [kind, rad_to_deg(worst)])
		t.ok(rad_to_deg(most) > 5.0 and rad_to_deg(most) < 35.0, "%s: %.0f degrees at most" % [kind, rad_to_deg(most)])


# News that comes half a second late doesn't carry it past its spot, so it never has to roll backwards.
func test_late_news_never_makes_one_reverse(t):
	start()
	var highway := Highway.new()
	var one := func(x, speed, doing): return {"vehicles": PackedFloat32Array([1, 0, x, Plot.LAYBY, speed, -1, doing, 20.0, 0.0]), "people": PackedFloat32Array()}
	highway.hear(one.call(21.0, 3.0, Traffic.PULLING_IN))
	var last := 99.0
	var is_backwards := false
	for frame in 60:
		if frame == 30:
			highway.hear(one.call(20.0, 0.0, Traffic.PARKED))
		highway.step(FRAME, 0.0)
		var x: float = highway._vehicles[1].x
		is_backwards = is_backwards or x > last + 0.001
		last = x
	highway.free()
	t.ok(not is_backwards and last >= 19.95, "ends at %.2f" % last)


# The made-up traffic on the loading screen has every field the highway reads, so it shows without a script error.
func test_the_first_look_traffic_is_whole(t):
	var traffic := FirstLook._traffic(Plot.START)
	t.eq(traffic.vehicles.size() % Traffic.VEHICLE_FIELDS, 0, "whole vehicles")
	t.eq(traffic.people.size() % Traffic.SHOPPER_FIELDS, 0, "whole people")
	var highway := Highway.new()
	# It's drawn behind the loading screen.
	highway.is_loading = true
	highway.hear(traffic)
	t.eq(highway._shoppers.size(), traffic.people.size() / Traffic.SHOPPER_FIELDS, "everyone heard")
	highway.free()


# Some cars are a tall 4WD wagon, the same length on the road, in every colour.
func test_some_cars_are_a_four_wd(t):
	var fours := range(60).filter(func(id): return VehicleLook.is_four_wd({"kind": "car", "id": id, "col": false}))
	t.ok(fours.size() >= 15 and fours.size() <= 25, "about a third: %d" % fours.size())
	t.eq(fours.map(func(id): return id % VehicleLook.CABS.size()).reduce(func(seen, c): seen[c] = true; return seen, {}).size(), VehicleLook.CABS.size(), "in every colour")
	t.ok(not VehicleLook.is_four_wd({"kind": "ute", "id": 6, "col": false}), "never a ute")
	var look := VehicleLook.new({"kind": "car", "id": fours[0], "col": false})
	t.ok(look.shapes()[0].mesh.get_aabb().end.y > 0.95, "taller than a station wagon")
	look.free()


# Wheels turn as it rolls along, the other way when it backs up, and still while it's stopped.
func test_wheels_turn_as_it_goes(t):
	var look := VehicleLook.new({"kind": "car", "id": 1, "col": false})
	var wheel: MeshInstance3D = look._turning[0]
	look._roll()
	var was := wheel.rotation.z
	look.position.x += 1.0
	look._roll()
	var turned := wheel.rotation.z
	t.ok(turned < was - 1.0, "forwards turns it: %.2f" % (turned - was))
	t.ok(not is_equal_approx(look._turning[0].rotation.z, look._turning[1].rotation.z), "each wheel at its own angle")
	look._roll()
	t.eq(wheel.rotation.z, turned, "stopped, it stays")
	look.position.x -= 0.5
	look._roll()
	t.ok(wheel.rotation.z > turned, "backing up turns it back")
	t.eq(look._turning.size(), 2, "both axles")
	look.free()


# Hubs aren't all alike.
func test_hubs_differ(t):
	var hubs := {}
	for id in 12:
		var look := VehicleLook.new({"kind": "car", "id": id, "col": false})
		hubs[look._turning[0].mesh] = true
		look.free()
	t.ok(hubs.size() >= VehicleLook.HUBS.size(), "every kind of hub turns up: %d" % hubs.size())


# A crate of wood and a sign for it, with a semi on its way in for some. Gives the semi.
func _semi_for_wood() -> Dictionary:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	var crate := build(SAM, "crate", Vector2i(24, 3))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	var sign := build(SAM, "sign", Vector2i(20, 1))
	land.request(SAM, "paint", {"id": sign, "sells": ["wood"]})
	return land.traffic.add(true, "semi", ["wood"])


# Truckers stretch as they get out, and everyone watching sees it.
func test_stretch_is_the_same_on_every_pc(t):
	var semi := _semi_for_wood()
	var was := Session.state
	Session.state = land.state
	var mine := Highway.new()
	var yours := Highway.new()
	var out_for := -1.0
	var seen := [false, false]
	for frame in 60 * 90:
		land.traffic.step(FRAME)
		if frame % 6 == 0:
			mine.hear(land.traffic.packed())
			yours.hear(land.traffic.packed())
		mine.step(FRAME, 0.0)
		yours.step(FRAME, 0.0)
		if not land.traffic.shoppers.is_empty():
			out_for = maxf(out_for, 0.0) + FRAME
		if out_for > 1.0 or not mine._shoppers.has(semi.id):
			if out_for > 1.0:
				break
			continue
		for i in 2:
			seen[i] = seen[i] or [mine, yours][i]._shoppers[semi.id].person.manner.idle == Moving.stretch_pose(semi.id)
	Session.state = was
	mine.free()
	yours.free()
	t.eq(seen, [true, true], "both saw the stretch")


# A friend who joins as the trucker walks off doesn't see them stretch where they are.
func test_a_joiner_sees_no_late_stretch(t):
	var semi := _semi_for_wood()
	var was := Session.state
	Session.state = land.state
	for i in 60 * 90:
		land.traffic.step(FRAME)
		var shopper := land.traffic.shopper(semi.id)
		if not shopper.is_empty() and shopper.at.distance_to(Traffic._door_of(semi)) > 1.0:
			break
	var joiner := Highway.new()
	var stretched := false
	for frame in 60 * 4:
		land.traffic.step(FRAME)
		if frame % 6 == 0:
			joiner.hear(land.traffic.packed())
		joiner.step(FRAME, 0.0)
		if joiner._shoppers.has(semi.id):
			var manner: Manner = joiner._shoppers[semi.id].person.manner
			stretched = stretched or manner.idle in ["stretch", "stretch_back"] or manner._next in ["stretch", "stretch_back"]
	Session.state = was
	joiner.free()
	t.ok(not stretched, "no stretch halfway along")


# Staff come to work, not off a long drive.
func test_staff_never_stretch(t):
	start()
	var id := 1
	while not Moving.stretches(id, Kinds.of(id, "car")):
		id += 1
	var was := Session.state
	Session.state = land.state
	land.state.staff = {"Kim": {"look": id, "job": "counter"}}
	var highway := Highway.new()
	PersonLook.body(highway.look_of(id))
	var door := Traffic._door_of({"spot": 20.0, "kind": "car"})
	highway.hear({"vehicles": PackedFloat32Array([id, 0, 20.0, Plot.LAYBY, 0.0, -1, Traffic.PARKED, 20.0, 0.0]), "people": PackedFloat32Array([id, door.x, door.y, 0.0, -1, -1.0])})
	var manner: Manner = highway._shoppers[id].person.manner
	t.eq(manner._next, "", "no stretch")
	Session.state = was
	highway.free()


# Someone the camera can't see isn't posed, but still goes where the news says, and walks on from there when seen again.
func test_people_out_of_sight_are_not_posed(t):
	start()
	var highway := Highway.new()
	highway.sees = func(at: Vector2, _reach := 0.0) -> bool: return at.x < 25.0 or at.x > 30.0
	PersonLook.body(highway.look_of(5))
	var x := 20.0
	var posed_hidden := 0
	var last_steps := 0
	var jump := 0
	for frame in 60 * 6:
		x += 2.1 * FRAME
		if frame % 6 == 0:
			highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([5, x, 4.5, 0.0, -1, -1.0])})
		var person: Person = highway._shoppers[5].person
		var posed := person.posed
		highway.step(FRAME, 0.0)
		if not person.visible:
			posed_hidden += person.posed - posed
			t.ok(absf(person.position.x - highway._shoppers[5].walk.step(highway._time, 0.0).position.x) < 0.01, "follows the news")
		jump = maxi(jump, person.steps() - last_steps)
		last_steps = person.steps()
	highway.free()
	t.eq(posed_hidden, 0, "not posed out of sight")
	t.ok(jump <= 1, "no jump in steps: %d" % jump)
	t.ok(last_steps > 10, "walked on: %d" % last_steps)


func test_face_name_is_worked_out_once(t):
	start()
	var highway := Highway.new()
	var before := FarFace.keys_made
	var x := 20.0
	for frame in 60:
		x += 2.1 * FRAME
		if frame % 6 == 0:
			highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([6, x, 4.5, 0.0, -1, -1.0])})
		highway.step(FRAME, 0.0)
	highway.free()
	t.eq(FarFace.keys_made - before, 1, "once, as they came")


# Far from where we are, strangers are posed every other frame, and walk on just the same.
func test_far_people_are_posed_every_other_frame(t):
	start()
	var highway := Highway.new()
	highway.near = Vector2(0.0, 4.5)
	var posed := []
	var steps := []
	for x in [5.0, 30.0]:
		var id := 40 + int(x)
		# Their shapes are made, so they're dressed the frame they're heard.
		PersonLook.body(highway.look_of(id))
		for frame in 120:
			x += 2.1 * FRAME
			if frame % 6 == 0:
				highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([id, x, 4.5, 0.0, -1, -1.0])})
			highway.step(FRAME, 0.0)
		posed.append(highway._shoppers[id].person.posed)
		steps.append(highway._shoppers[id].person.steps())
	highway.free()
	t.eq(posed[0], 120, "near, every frame")
	t.ok(posed[1] >= 58 and posed[1] <= 62, "far, every other: %d" % posed[1])
	t.ok(absi(steps[0] - steps[1]) <= 1, "the same steps: %s" % [steps])


# One new person a frame: a rush of strangers never makes a frame stutter.

func _news(people: Array) -> Dictionary:
	var fields := PackedFloat32Array()
	for one: Array in people:
		fields.append_array(PackedFloat32Array(one))
	return {"vehicles": PackedFloat32Array(), "people": fields}


# Someone at x along the road, standing, carrying nothing.
func _at(id: int, x: float, y := 6.5) -> Array:
	return [id, x, y, 0.0, -1, -1.0]


func _ready_shapes(ids: Array) -> void:
	for id: int in ids:
		PersonLook.body(Kinds.look_of(id, Kinds.of(id, "car")))


# A day of strangers coming and going leaves behind no faces nobody wears.
func test_far_faces_nobody_wears_are_let_go(t):
	start()
	var was := Session.state
	Session.state = land.state
	var tree: SceneTree = Engine.get_main_loop()
	var highway := Highway.new()
	tree.root.add_child(highway)
	highway.hear(_news([]))
	for batch in 50:
		var ids := range(9001 + batch * 10, 9011 + batch * 10)
		_ready_shapes(ids)
		highway.hear(_news(ids.map(func(id): return _at(id, 10.0 + id % 10))))
		for frame in 12:
			highway.step(FRAME, 0.0)
		# A few faces each while they're here.
		for id in ids:
			if highway._shoppers.has(id):
				var one: Person = highway._shoppers[id].person
				for face in ["smile", "left", "beam"]:
					FarFace.of(one._look, PersonLook.HEAD, face, false, one._face_key)
		highway.hear(_news([]))
		highway.step(FRAME, 0.0)
		await tree.process_frame
	for frame in 70:
		highway.step(FRAME, 0.0)
	var left: Array = Blocks.kept.keys().filter(func(name): return name.begins_with("far face ") and name.contains("[") and not FarFace.wearers.has(name.substr(name.find("["))))
	t.eq(left.size(), 0, "faces nobody wears: %s" % [left.slice(0, 3)])
	highway.free()
	Session.state = was


func test_one_new_person_a_frame(t):
	start()
	var was := Session.state
	Session.state = land.state
	var highway := Highway.new()
	highway.hear(_news([]))
	var ids := range(7001, 7011)
	_ready_shapes(ids)
	highway.hear(_news(ids.map(func(id): return _at(id, 10.0 + id - 7000))))
	t.eq(highway._shoppers.size(), 0, "nobody dressed in the news itself")
	for frame in 10:
		highway.step(1.0 / 60.0, 0.0)
		t.eq(highway._shoppers.size(), frame + 1, "one more on frame %d" % frame)
		# They keep moving while they wait.
		highway.hear(_news(ids.map(func(id): return _at(id, 10.0 + id - 7000 + frame * 0.05))))
	var last: Person = highway._shoppers[7010].person
	t.ok(absf(last.position.x - (20.0 + 0.45)) < 0.2, "drawn where they are now: %s" % last.position)
	highway.free()
	Session.state = was


func test_gone_before_dressed_is_never_made(t):
	start()
	var was := Session.state
	Session.state = land.state
	var highway := Highway.new()
	highway.hear(_news([]))
	_ready_shapes([7101, 7102])
	highway.hear(_news([_at(7101, 10.0), _at(7102, 11.0)]))
	highway.hear(_news([_at(7102, 11.0)]))
	highway.step(1.0 / 60.0, 0.0)
	highway.step(1.0 / 60.0, 0.0)
	t.eq(highway._shoppers.keys(), [7102], "")
	highway.free()
	Session.state = was


func test_loading_dresses_everyone_at_once(t):
	start()
	var was := Session.state
	Session.state = land.state
	var ids := range(7201, 7211)
	var news := _news(ids.map(func(id): return _at(id, 10.0 + id - 7200)))
	var loading := Highway.new()
	loading.hear(_news([]))
	loading.is_loading = true
	loading.hear(news)
	t.eq(loading._shoppers.size(), 10, "behind the loading screen")
	var joined := Highway.new()
	joined.hear(news)
	t.eq(joined._shoppers.size(), 10, "the first news a friend hears")
	joined.clear()
	joined.hear(news)
	t.eq(joined._shoppers.size(), 10, "and the first after it's cleared")
	loading.free()
	joined.free()
	Session.state = was


func test_cleared_nobody_waiting_is_dressed(t):
	start()
	var was := Session.state
	Session.state = land.state
	var highway := Highway.new()
	highway.hear(_news([]))
	highway.hear(_news([_at(7301, 10.0), _at(7302, 11.0)]))
	highway.clear()
	highway.step(1.0 / 60.0, 0.0)
	highway.step(1.0 / 60.0, 0.0)
	t.eq(highway._shoppers.size(), 0, "")
	highway.free()
	Session.state = was


# A friend joining mid-rush sees at once everyone whose shapes are made. Nobody's shapes are made in the news itself: the
# others wait their turn, a shape a frame, so joining never freezes.
func test_a_cold_join_never_freezes(t):
	start()
	var was := Session.state
	Session.state = land.state
	for key in Blocks.kept.keys():
		if key is String and key.begins_with(PersonLook.SHAPES):
			Blocks.kept.erase(key)
	_ready_shapes([7501])
	var cold := range(7502, 7512).filter(func(id): return not PersonLook.is_ready(Kinds.look_of(id, Kinds.of(id, "car"))))
	t.ok(cold.size() >= 5, "most of them need shapes: %d" % cold.size())
	var highway := Highway.new()
	var before := PersonLook.made
	highway.hear(_news([_at(7501, 10.0)] + cold.map(func(id): return _at(id, 12.0 + id - 7500))))
	t.eq(PersonLook.made, before, "no shapes made in the news")
	t.ok(highway._shoppers.has(7501), "the one with shapes is there at once")
	t.eq(highway._waiting.size(), cold.size(), "the rest wait")
	for frame in 400:
		if highway._waiting.is_empty():
			break
		before = PersonLook.made
		highway.step(1.0 / 60.0, 0.0)
		t.ok(PersonLook.made - before <= 1, "a shape a frame at most")
	t.eq(highway._shoppers.size(), cold.size() + 1, "and they're all there in the end")
	highway.free()
	Session.state = was


# A trucker heard at the semi's door. stretches says whether they do, dressed after this many frames of 1/60 s.
func _trucker_stretches(frames: int) -> bool:
	var id := 7401
	var highway := Highway.new()
	highway.hear(_news([]))
	_ready_shapes([id])
	PersonLook.body(Kinds.look_of(id, "trucker"))
	var door := Traffic._door_of({"spot": 20.0, "kind": "semi"})
	var news := {"vehicles": PackedFloat32Array([id, Traffic.LENGTHS.keys().find("semi"), 20.0, Plot.LAYBY, 0.0, -1, Traffic.PARKED, 20.0, 0.0]), "people": PackedFloat32Array([id, door.x, door.y, 0.0, -1, -1.0])}
	highway.hear(news)
	# Still waiting their turn for this long.
	highway._time += frames / 60.0
	highway.step(1.0 / 60.0, 0.0)
	var manner: Manner = highway._shoppers[id].person.manner
	var does := manner._next != "" or manner.idle != ""
	highway.free()
	return does


func test_a_late_trucker_still_stretches(t):
	start()
	var was := Session.state
	Session.state = land.state
	t.ok(_trucker_stretches(3), "dressed three frames late")
	t.ok(not _trucker_stretches(240), "but not four seconds late: they're already walking")
	Session.state = was
