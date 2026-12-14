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
	t.eq(main._overlay.prompt, "", "no prompt")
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
