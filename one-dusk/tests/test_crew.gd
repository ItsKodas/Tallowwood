const NAMES := ["Sam", "Alex", "Jo", "Kit", "Robin", "Lee", "Ash", "Max", "Nic", "Pat"]
const FRAME := 1.0 / 60.0
const IDLE := {"ticket": 0, "busy": "", "at": ""}


func looks_of(names: Array) -> Dictionary:
	var out := {}
	for player in names:
		out[player] = Looks.clean({"name": player})
	return out

# One person's PC, just welcomed at the start place, with everyone else heard where they are.
func arrive(me: String, names: Array, heard: Dictionary) -> Crew:
	Session.me = me
	var crew := Crew.new()
	crew.enter(Session.START_PLACE.position, 0.0)
	crew.show_looks(looks_of(names))
	for player in heard:
		crew.hear(player, heard[player], 0.0)
	for i in roundi((Crew.LOOK_AROUND_SECONDS + 0.1) / FRAME):
		crew.step(FRAME)
	return crew

func finish(crew: Crew) -> void:
	crew.free()
	Session.me = ""
	Blocks.kept.clear()

func check_apart(t, spots: Array, what: String) -> void:
	var blocked := Walking.blocked_cells({"builds": [], "yard": {"vehicles": []}})
	var closest := INF
	for i in spots.size():
		t.ok(Walking.is_free(spots[i], blocked), "%s: person %d isn't inside anything" % [what, i + 1])
		for j in i:
			closest = minf(closest, spots[i].distance_to(spots[j]))
	t.ok(closest >= Walking.ROOM_EACH, "%s: the closest two are %.1f apart" % [what, closest])


# Carrying on a saved evening welcomes everyone at the start place at once.
func test_a_crew_that_arrives_together_stands_apart(t):
	for size in [2, 6, 10]:
		var names := NAMES.slice(0, size)
		for hears_the_others in [true, false]:
			var spots := []
			for me in names:
				var heard := {}
				if hears_the_others:
					for player in names:
						heard[player] = Session.START_PLACE.position
				var crew := arrive(me, names, heard)
				spots.append(crew.spot)
				finish(crew)
			check_apart(t, spots, "%d, hearing others: %s" % [size, hears_the_others])

# However late each one gets round to it, they come to the same answer.
func test_a_crew_that_arrives_one_by_one_stands_apart(t):
	for order in [NAMES, ["Pat", "Jo", "Sam", "Nic", "Kit", "Alex", "Max", "Lee", "Ash", "Robin"]]:
		var heard := {}
		for player in NAMES:
			heard[player] = Session.START_PLACE.position
		for me in order:
			var crew := arrive(me, NAMES, heard)
			heard[me] = crew.spot
			finish(crew)
		check_apart(t, heard.values(), "one by one")

func test_coming_back_means_my_old_place(t):
	Session.me = "Sam"
	var crew := Crew.new()
	crew.enter(Vector2(5.0, 8.0), 1.0)
	crew.show_looks(looks_of(["Sam", "Jo"]))
	crew.step(FRAME)
	t.eq(crew.spot, Vector2(5.0, 8.0), "not moved")
	finish(crew)

func test_people_come_and_go(t):
	Session.me = "Sam"
	var crew := Crew.new()
	crew.enter(Vector2(5.0, 8.0), 0.0)
	crew.show_looks(looks_of(["Sam", "Jo"]))
	crew.step(FRAME)
	t.eq(crew.name_places().keys(), ["Sam"], "Jo is hidden until we hear where")
	crew.hear("Jo", Vector2(12.5, 7.0), 0.0)
	crew.step(FRAME)
	t.eq(crew.name_places().keys(), ["Sam", "Jo"], "both")
	var view := World.start(1, {"Sam": "cook", "Jo": "grower"}).view_for_players()
	view.players["Jo"].connected = false
	crew.show_view(view)
	t.ok(crew._people["Jo"].is_away, "dropped out, and still here")
	view.players["Jo"].connected = true
	crew.show_view(view)
	t.ok(not crew._people["Jo"].is_away, "back")
	crew.show_looks(looks_of(["Sam"]))
	t.eq(crew.name_places().keys(), ["Sam"], "left for good")
	crew.hear("Jo", Vector2(12.5, 7.0), 0.0)
	crew.step(FRAME)
	t.eq(crew.name_places().keys(), ["Sam"], "late news about Jo is ignored")
	finish(crew)

# For the ticket on the strip, and the ring around whoever's waiting for it.
func test_everyone_can_see_who_is_on_an_order(t):
	var crew := arrive("Sam", ["Sam", "Jo", "Alex"], {"Jo": Vector2(12.5, 7.0), "Alex": Vector2(14.5, 7.0)})
	t.eq([crew.tickets(), crew.others().values()], [{}, [IDLE, IDLE]], "nobody yet")
	crew.ticket = 7
	crew.step(FRAME)
	crew.hear("Jo", Vector2(12.5, 7.0), 0.0, "", 9)
	crew.hear("Alex", Vector2(14.5, 7.0), 0.0, "plate", 7)
	t.eq(crew.tickets().keys(), [7, 9], "two orders")
	t.eq(crew.tickets()[7].map(func(one): return one.name), ["Sam", "Alex"], "two people on one")
	t.eq(crew.tickets()[9][0].color, PlainLook.PEOPLE[Looks.clean({"name": "Jo"}).color], "in Jo's shirt color")
	t.eq(crew.others(), {"Jo": IDLE.merged({"ticket": 9}, true), "Alex": {"ticket": 7, "busy": "plate", "at": ""}}, "what the others are up to")
	var view := World.start(1, {"Sam": "cook", "Jo": "grower", "Alex": "fire"}).view_for_players()
	view.players.Jo.connected = false
	crew.show_view(view)
	t.eq(crew.others().Jo, IDLE, "Jo dropped out")
	crew.show_looks(looks_of(["Sam"]))
	t.eq([crew.others(), crew.tickets().keys()], [{}, [7]], "and Alex left")
	finish(crew)

func test_i_can_tell_which_truck_someone_is_fixing(t):
	var crew := arrive("Sam", ["Sam", "Jo"], {"Jo": Vector2(12.5, 7.0)})
	var view := World.start(1, {"Sam": "cook", "Jo": "builder"}).view_for_players()
	for i in 2:
		view.yard.vehicles.append({"id": 7 + i, "kind": "ute", "squares": 1, "col": false, "loose": true, "square": 1 + i * 3, "seconds_left": 30.0})
	var place: Rect2 = Stations.places(view)["vehicle:8"]
	crew.hear("Jo", place.get_center() + Vector2(0.0, 1.0), 0.0, "patch")
	crew.show_view(view)
	t.eq(crew.others().Jo.at, "vehicle:8", "the nearest one")
	finish(crew)

# Someone new walks in from the road, and nobody sees them before that.
func test_walking_in(t):
	Session.me = "Sam"
	var crew := Crew.new()
	crew.enter(Session.START_PLACE.position, 0.0)
	crew.walks_in = true
	crew.show_looks(looks_of(["Alex", "Sam"]))
	crew.hear("Alex", Session.START_PLACE.position, 0.0)
	crew.step(FRAME)
	t.ok(crew.spot.y > 12.0, "I start at the road")
	t.ok(not crew.name_places().has("Alex"), "and Alex hasn't picked a spot, so isn't drawn")
	for i in roundi(4.0 / FRAME):
		crew.step(FRAME)
	t.ok(crew.spot.y < Crew.STANDING_BEFORE, "then I'm in, at %s" % crew.spot)
	finish(crew)

# Where they are now isn't where they'll stand.
func test_someone_still_walking_in_is_not_in_the_way(t):
	var first := arrive("Sam", ["Sam", "Alex"], {})
	var spot := first.spot
	finish(first)
	var second := arrive("Sam", ["Sam", "Alex"], {"Alex": Vector2(spot.x, Crew.WALKS_IN_FROM)})
	t.eq(second.spot, spot, "the same spot")
	finish(second)
