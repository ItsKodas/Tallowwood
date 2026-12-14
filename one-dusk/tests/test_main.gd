const SEMI := {"id": 3, "square": 5, "squares": 3, "kind": "semi", "col": false, "loose": false, "seconds_left": 60.0}
const UTE := {"id": 3, "square": 5, "squares": 1, "kind": "ute", "col": false, "loose": false, "seconds_left": 60.0}
const BY_THE_SEMI := Vector2(7.0, 13.5)

var tree: SceneTree = Engine.get_main_loop()


func open() -> Main:
	await tree.process_frame
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	tree.root.add_child(main)
	return main

func close(main: Main) -> void:
	main.free()
	Session.me = ""

func join(looks: Dictionary) -> void:
	Session.me = "Sam"
	Session.joined.emit("Sam", BY_THE_SEMI, 0.0)
	Session.looks_changed.emit(looks)

func view_with(vehicle: Dictionary, weather := "clear", phase := "dusk") -> Dictionary:
	var view := World.start(1, {"Sam": "cook", "Jo": "grower"}).view_for_players()
	view.phase = phase
	view.forecast.weather = weather
	view.yard.vehicles = [vehicle]
	return view

func press_use(main: Main) -> void:
	var press := InputEventAction.new()
	press.action = "use"
	press.pressed = true
	main._unhandled_input(press)


func test_joining_again_starts_from_nothing(t):
	var main: Main = await open()
	var crew := {"Sam": Looks.clean({"name": "Sam"}), "Jo": Looks.clean({"name": "Jo"})}
	var used := []
	main.use_pressed.connect(func(station): used.append(station))
	join(crew)
	Session.state_changed.emit(view_with(SEMI, "storm"))
	await tree.process_frame
	press_use(main)
	t.eq(used, ["vehicle:3"], "E works at the semi")
	t.ok(main.place.sky.light.rain, "raining")

	join(crew)
	await tree.process_frame
	t.eq(main.place.view, {}, "the old view is gone")
	t.eq(main.station, "", "nothing to use")
	t.eq(main._guide.here(), Here.NOTHING, "no key")
	press_use(main)
	t.eq(used, ["vehicle:3"], "E does nothing")
	t.eq(main.place.yard._vehicles, {}, "no semi")
	t.ok(not main.place.sky.light.rain, "and no rain")
	t.ok(Walking.is_free(Vector2(7.5, 14.5), main.crew._blocked), "nothing parked to bump into")

	Session.state_changed.emit(view_with(UTE))
	var ute: VehicleLook = main.place.yard._vehicles[3].node
	t.eq(ute.kind, "ute", "the same number, but a ute now")
	t.near(ute.position.x, 6.5, "already parked, not driving in")
	close(main)

func test_dropping_out_and_coming_back(t):
	var main: Main = await open()
	var crew := {"Sam": Looks.clean({"name": "Sam"}), "Jo": Looks.clean({"name": "Jo"})}
	join(crew)
	Session.player_moved.emit("Jo", Vector2(12.5, 7.0), 0.0)
	var view := view_with(SEMI)
	view.players["Jo"].connected = false
	Session.state_changed.emit(view)
	await tree.process_frame
	t.ok(main.crew._people["Jo"].is_away, "Jo dropped out")
	t.ok(main.crew._people["Jo"].visible, "and is still drawn")
	Session.state_changed.emit(view_with(SEMI))
	t.ok(not main.crew._people["Jo"].is_away, "Jo is back")
	# Now it's my turn.
	join(crew)
	Session.state_changed.emit(view_with(SEMI))
	await tree.process_frame
	t.eq(main.crew.spot, BY_THE_SEMI, "I'm where I was")
	t.eq(main.station, "vehicle:3", "and can carry on")
	close(main)

# The forecast in the pause is tomorrow's.
func test_tonights_weather_stays_until_the_next_prep(t):
	var place := Place.new()
	for step in [["dusk", "clear", false], ["pause", "storm", false], ["prep", "storm", true], ["dusk", "storm", true], ["pause", "hot", true], ["prep", "hot", false]]:
		place.show_view(view_with(SEMI, step[1], step[0]))
		place.sky.step(0.1)
		var when := "%s with %s forecast" % [step[0], step[1]]
		t.eq(place.sky.light.rain, step[2], "rain in " + when)
		t.eq(place._land._painted.get_shader_parameter("wet"), 1.0 if step[2] else 0.0, "wet ground in " + when)
	place.free()
	Blocks.kept.clear()

func test_serving_a_seated_diner_where_they_sit(t):
	var main: Main = await open()
	Session.me = "Sam"
	Session.joined.emit("Sam", Vector2(10.5, 9.2), -PI / 2.0)
	Session.looks_changed.emit({"Sam": Looks.clean({"name": "Sam"})})
	var view := view_with(SEMI)
	view.builds = [{"what": "bench", "cell": Vector2i(11, 9)}]
	view.yard.diners = [{"id": 20, "vehicle": 3, "says": "", "bench": true, "patience": 60.0, "served": false}]
	view.yard.orders = [20]
	Session.state_changed.emit(view)
	for i in 3:
		await tree.process_frame
	t.eq(main.station, "meat_pot", "empty hands")
	view.players["Sam"].holding = {"what": "plate", "id": 50}
	Session.state_changed.emit(view)
	for i in 3:
		await tree.process_frame
	t.eq(main.station, "vehicle:3", "with a plate")
	t.eq(main._guide.here().icon, "", "E does nothing for them yet, so it isn't offered")
	t.eq(main.place.station_near(Vector3(10.5, 0.0, 9.2), -PI / 2.0), "meat_pot", "the old way of asking still works")
	close(main)
	Blocks.kept.clear()

func test_a_pot_that_is_catching_smokes(t):
	await tree.process_frame
	var hearth := Hearth.new("sauce")
	tree.root.add_child(hearth)
	var pot := {"fire": {"heat": "flame", "seconds_left": 60.0}, "crate": null, "lid": false, "stirred_until": 0.0, "says": ""}
	for says in [["", false], [Lines.CATCHING, true], [Lines.BOILED_DOWN, false]]:
		pot.says = says[0]
		hearth.show_pot(pot, {}, 0.0)
		t.eq(hearth._puff.emitting, says[1], "says '%s'" % says[0])
	hearth.free()
	Blocks.kept.clear()
