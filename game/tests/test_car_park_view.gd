extends RefCounted

# Car parks in the whole scene as it's played: Main draws the cars parked in spaces when someone joins, lets them go when
# they leave, and nothing sounds until there's news of one moving. Nothing goes on the network.

const SAM := "Sam"
const CAR := 1400001
const FOLDER := "user://test_car_park_view/"


# The whole scene, joined onto a land with a car parked in a space beside the start. Gives [land, main, was, space].
func _scene(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.take_changes()
	var space: int = land.state.next_id
	land.state.next_id += 1
	land.state.builds[space] = {"what": Parking.SPACE, "cell": Vector2i(Plot.START.floor()) + Vector2i(0, 3), "turn": 0, "left": 0}
	land.state.in_spaces[space] = {"id": CAR, "kind": "car"}
	var was := [Session.state, Session.me, Session.world, Session.folder]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	Session.folder = FOLDER
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = FOLDER + "test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await tree.process_frame
	return [land, main, was, space]


func _end_scene(tree: SceneTree, main: Main, was: Array) -> void:
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	Session.folder = was[3]


# As a change from the host comes in: into the land, then to Main.
func _hear(main: Main, change: Dictionary) -> void:
	Homestead.apply(Session.state, change)
	main._on_changed(change)


func test_joining_draws_parked_cars_and_lets_them_go(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _scene(tree)
	var main: Main = started[1]
	var space: int = started[3]
	var cars: Dictionary = main._highway._vehicles
	t.ok(cars.has(CAR), "joining, the parked car's drawn")
	if cars.has(CAR):
		t.eq([cars[CAR].doing, cars[CAR].bay], [Traffic.IN_SPACE, space], "parked in its space")
		var look: Node3D = cars[CAR].look
		t.ok(Vector2(look.position.x, look.position.z).distance_to(Plot.middle_of(Session.state.builds[space])) < 0.01, "in the middle of it")
	_hear(main, {"do": "in_space", "space": space, "car": {}})
	t.ok(not cars.has(CAR) or cars[CAR].doing != Traffic.IN_SPACE, "once the land says it's left, it isn't parked")
	await _end_scene(tree, main, started[2])


# The day's end empties every space at once. Nobody's heard getting in or starting up: a car's only heard once there's
# news of it backing out.
func test_emptied_spaces_make_no_sound(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _scene(tree)
	var main: Main = started[1]
	var space: int = started[3]
	var parked := Plot.middle_of(Session.state.builds[space])
	main._sounds.muted = false
	main._sounds.ears = parked
	var engine := "engine %d" % CAR
	main._land_sounds._hear_road()
	t.ok(not main._sounds._when.has("car_door") and not main._sounds.sounding().has(engine), "parked, it's quiet")
	_hear(main, {"do": "in_space", "space": 0, "car": {}})
	for i in 5:
		main._land_sounds._hear_road()
	t.ok(main._highway._vehicles.has(CAR), "still drawn until there's news of it")
	t.ok(not main._sounds._when.has("car_door"), "no door")
	t.ok(not main._sounds.sounding().has(engine), "no engine: %s" % [main._sounds.sounding()])
	var news := PackedFloat32Array([CAR, Traffic.LENGTHS.keys().find("car"), parked.x, parked.y - 0.05, -0.5, -1.0, Traffic.BACKING_OUT, parked.x, space, PI / 2.0, -1.0, 0.0])
	main._highway.hear({"vehicles": news, "people": PackedFloat32Array()})
	main._land_sounds._hear_road()
	t.ok(main._sounds._when.has("car_door"), "but its door shuts once it's backing out")
	t.ok(main._sounds.sounding().has(engine), "and it starts up")
	await _end_scene(tree, main, started[2])
