# Dusk ends the moment the last diner is done, so the news about them arrives after they've left the view.
const STEP := 0.05
const SERVED := {"type": "served", "diner": 7, "dish": "parmy", "result": "hit", "says": "Beautiful."}


func view(has_people: bool) -> Dictionary:
	var vehicle := {"id": 3, "square": 2, "squares": 1, "kind": "ute", "col": false, "loose": false}
	var diner := {"id": 7, "vehicle": 3, "bench": false, "served": false, "left": false, "patience": 60.0, "says": ""}
	return {
		"phase": "dusk" if has_people else "pause", "builds": [], "now": 0.0,
		"yard": {"squares": 8, "orders": [], "bell": {"held": []}, "vehicles": [vehicle] if has_people else [], "diners": [diner] if has_people else []},
	}

func run_for(yard: YardLook, seconds: float) -> void:
	for i in int(seconds / STEP):
		yard._process(STEP)

func finish(yard: YardLook) -> void:
	yard.free()
	Blocks.kept.clear()


func test_the_last_diner_eats_and_goes_home(t):
	var yard := YardLook.new()
	yard.show_yard(view(true))
	run_for(yard, 0.5)
	yard.show_yard(view(false))
	run_for(yard, 0.2)
	yard.hear(SERVED)
	run_for(yard, 1.0)
	t.eq(yard.bubbles().map(func(b): return b.says), ["Beautiful."], "still here, saying so")
	run_for(yard, 40.0)
	t.eq(yard.bubbles(), [], "gone")
	var left := yard.get_children().filter(func(part): return not part.is_queued_for_deletion())
	t.eq(left.size(), 1, "and their ute too, leaving only what's built")
	finish(yard)

func test_news_about_strangers_is_ignored(t):
	var yard := YardLook.new()
	yard.hear(SERVED)
	yard.show_yard(view(false))
	yard.hear(SERVED)
	yard.hear({"type": "left_hungry", "diner": 99})
	yard.hear({"type": "drove_on", "vehicle": 99})
	t.eq(yard.bubbles(), [], "nothing to show")
	finish(yard)


func semi(square: int) -> Dictionary:
	return {"id": 3, "square": square, "squares": 3, "kind": "semi", "col": false, "loose": false, "seconds_left": 60.0}

func diner(id: int, vehicle: int, served := false) -> Dictionary:
	return {"id": id, "vehicle": vehicle, "bench": true, "served": served, "patience": 60.0, "says": ""}

func busy_view(vehicles: Array, diners: Array, benches := []) -> Dictionary:
	var out := view(true)
	out.yard.vehicles = vehicles
	out.yard.diners = diners
	out.builds = benches.map(func(cell): return {"what": "bench", "cell": cell})
	return out

# However long it waited on the road first.
func test_nobody_gets_out_before_their_vehicle_is_parked(t):
	for waited in [0.0, 1.0, 8.0]:
		var yard := YardLook.new()
		yard.show_yard(busy_view([semi(0)], []))
		run_for(yard, waited)
		yard.show_yard(busy_view([semi(5)], [diner(7, 3)]))
		var person: Person = yard._diners[7].person
		var steps := 0
		while not person.visible and steps < 400:
			yard._process(STEP)
			steps += 1
		var vehicle: Dictionary = yard._vehicles[3]
		var away := Vector2(vehicle.node.position.x, vehicle.node.position.z).distance_to(vehicle.goal)
		t.ok(person.visible, "they do get out")
		t.ok(away < 0.05, "after %.0f s on the road, they got out with the semi %.2f away" % [waited, away])
		finish(yard)

# R29: a seat is free again once its diner is done, even though they're still here.
func test_a_seat_is_free_once_its_diner_is_done(t):
	var bench := Vector2i(8, 9)
	var first := []
	for i in Tuning.BENCH_SEATS:
		first.append(diner(10 + i, 3))
	var yard := YardLook.new()
	yard.show_yard(busy_view([semi(5)], first, [bench]))
	run_for(yard, 1.0)
	t.ok(first.all(func(d): return yard._diners[d.id].person._is_sitting), "the bench is full")

	for d in first:
		d.served = true
	yard.show_yard(busy_view([semi(5)], first, [bench]))
	run_for(yard, 0.2)
	for d in first:
		yard.hear(SERVED.merged({"diner": d.id}, true))
	run_for(yard, 2.0)
	t.ok(first.all(func(d): return yard._diners[d.id].person._is_sitting), "they eat sitting down")
	run_for(yard, 10.0)
	for d in first:
		var shown: Dictionary = yard._diners[d.id]
		t.ok(not shown.person._is_sitting and shown.at.distance_to(shown.door) < 0.1, "then %d waits by the semi" % d.id)

	var ute := {"id": 4, "square": 10, "squares": 1, "kind": "ute", "col": false, "loose": false}
	yard.show_yard(busy_view([semi(5), ute], first + [diner(20, 4)], [bench]))
	run_for(yard, 20.0)
	t.ok(yard._diners[20].person._is_sitting, "the next one gets a seat")
	finish(yard)

func test_arriving_after_someone_has_eaten(t):
	var yard := YardLook.new()
	yard.show_yard(busy_view([semi(5)], [diner(7, 3, true)], [Vector2i(8, 9)]))
	run_for(yard, 1.0)
	t.ok(not yard._diners[7].person._is_sitting, "they don't take a seat")
	finish(yard)

func test_seated_diners_are_listed_by_vehicle(t):
	var bench := Vector2i(8, 9)
	var diners := [diner(10, 3), diner(11, 3)]
	var yard := YardLook.new()
	yard.show_yard(busy_view([semi(5)], [], [bench]))
	yard.show_yard(busy_view([semi(5)], diners, [bench]))
	yard._process(STEP)
	t.eq(yard.seated(), {}, "still walking over")
	run_for(yard, 20.0)
	t.eq(yard.seated(), {3: [Vector3i(8, 9, 0), Vector3i(8, 9, 1)]}, "both sitting")
	diners[0].served = true
	yard.show_yard(busy_view([semi(5)], diners, [bench]))
	yard._process(STEP)
	t.eq(yard.seated(), {3: [Vector3i(8, 9, 1)]}, "one is eating")
	finish(yard)

# With a plate in hand they'd look like crew bringing food.
func test_hands_are_empty_after_eating(t):
	var yard := YardLook.new()
	yard.show_yard(busy_view([semi(5)], [diner(7, 3)], [Vector2i(8, 9)]))
	run_for(yard, 0.5)
	yard.show_yard(busy_view([semi(5)], [diner(7, 3, true)], [Vector2i(8, 9)]))
	yard.hear(SERVED)
	run_for(yard, YardLook.EATS_SECONDS - 0.5)
	t.eq(yard._diners[7].person._holding, "plate", "eating")
	run_for(yard, 1.0)
	t.eq(yard._diners[7].person._holding, "", "finished, and still here")
	t.ok(yard._diners[7].person._held.mesh == null, "nothing to see in them either")
	finish(yard)

func test_signs_about_to_run_out_are_urgent(t):
	var yard := YardLook.new()
	var hurried := diner(8, 3)
	hurried.patience = 10.0
	yard.show_yard(busy_view([semi(5)], [diner(7, 3), hurried]))
	yard._process(STEP)
	t.eq(yard.bubbles().map(func(b): return b.urgent), [false, true], "only the second")
	finish(yard)

# They say it as soon as they're out where someone can hear it, and only the once.
func test_a_diner_says_their_order_out_loud(t):
	var yard := YardLook.new()
	var asked := diner(7, 3).merged({"says": ""})
	yard.show_yard(busy_view([semi(5)], [asked]))
	yard._process(STEP)
	t.eq(yard.bubbles().map(func(b): return b.says), [""], "nobody has asked")
	asked.says = "Fill me up."
	yard.show_yard(busy_view([semi(5)], [asked]))
	run_for(yard, 0.5)
	t.eq(yard.bubbles().map(func(b): return b.says), ["Fill me up."], "now they have")
	run_for(yard, YardLook.SPEECH_SECONDS)
	yard.show_yard(busy_view([semi(5)], [asked]))
	run_for(yard, 0.5)
	t.eq(yard.bubbles().map(func(b): return b.says), [""], "that's enough")
	finish(yard)

# I joined after they'd ordered.
func test_old_orders_are_not_said_again(t):
	var yard := YardLook.new()
	yard.show_yard(busy_view([semi(5)], [diner(7, 3).merged({"says": "Fill me up."})]))
	run_for(yard, 0.5)
	t.eq(yard.bubbles().map(func(b): return b.says), [""], "it's on their ticket")
	finish(yard)

func test_a_ticket_marks_one_person(t):
	var yard := YardLook.new()
	var jo := {"name": "Jo", "color": Color.BLUE}
	yard.mark({8: [jo], 99: [jo]})
	yard.show_yard(busy_view([semi(5)], [diner(7, 3), diner(8, 3)]))
	yard._process(STEP)
	var ring: MeshInstance3D = yard._marks[8].node
	t.ok(ring.visible, "a ring")
	t.eq(Vector2(ring.position.x, ring.position.z), yard._diners[8].at, "around their feet")
	t.ok(not yard._marks[99].node.visible, "none for someone who isn't here")
	yard.mark({8: [jo]})
	t.eq([yard._marks.keys(), yard._marks[8].node], [[8], ring], "only made again if who's on it changes")
	yard.mark({8: [{"name": "Sam", "color": Color.RED}, jo]})
	t.ok(yard._marks[8].node != ring, "two people share it")
	yard.mark({})
	t.eq(yard._marks, {}, "put back")
	finish(yard)
