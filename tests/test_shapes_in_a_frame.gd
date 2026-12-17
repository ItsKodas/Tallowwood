extends "res://tests/helper.gd"

# Body shapes for people as they turn up, in a real frame of the game: one a frame at most, whoever needs it, so a frame never
# makes two.


func _begin(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await tree.process_frame
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


# Every body shape forgotten, so warming has plenty left to do and everyone's look needs making.
func _forget_shapes() -> void:
	for key in Blocks.kept.keys():
		if key is String and key.begins_with(PersonLook.SHAPES):
			Blocks.kept.erase(key)


func test_a_frame_makes_one_shape(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_forget_shapes()
	# A stranger pulls in, and a friend arrives, while warming's still going.
	main._highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array()})
	main._highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([9301, 20.0, 6.5, 0.0, -1, -1.0])})
	land.arrive("Jo", Looks.clean({"name": "Jo", "top": "hoodie", "color": "teal"}))
	for change in land.take_changes():
		Session.changed.emit(change)
	t.ok(main._highway._waiting.has(9301), "the stranger waits for their shapes")
	t.ok(main.folks._dressing.has("Jo"), "and so does Jo")
	for frame in 6:
		var before := PersonLook.made
		main._process(1.0 / 60.0)
		t.eq(PersonLook.made - before, 1, "one shape on frame %d" % frame)
	await _end(tree, main, started[2])
