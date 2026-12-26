extends RefCounted

# The morning card stays up until someone presses Start day, and then it goes for everyone.


func _hear(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _words(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child.text)
		elif child is ChunkyButton:
			for part in child.parts:
				if part.has("words"):
					out.append(part.words)
		out += _words(child)
	return out


func test_the_card_waits_for_start_day(t):
	var tree: SceneTree = Engine.get_main_loop()
	var land := Homestead.start(7, true)
	for name in ["Sam", "Jo"]:
		land.arrive(name, Looks.clean({"name": name}))
		land.stand(name, Plot.START)
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = "Sam"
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
	for frame in 3:
		await tree.process_frame
	t.eq(main.around.showing, "morning", "the first day waits behind the card")
	t.ok(_words(main.around.screen).has(MorningCard.NAMING) and not _words(main.around.screen).has("Start day, Autumn 1"), "for the place to be named first: %s" % [_words(main.around.screen)])
	t.ok(not main._guide.visible, "with no hint to walk anywhere over it")
	land.change({"do": "called", "name": "Glasshouse Rest"})
	_hear(land)
	await tree.process_frame
	t.ok(_words(main.around.screen).has("Start day, Autumn 1"), "then Start day 1: %s" % [_words(main.around.screen)])
	t.ok(not main.folks.keys.are_free(), "nobody walks off meanwhile")
	main.around.press_esc()
	await tree.process_frame
	t.ok(main.around.has_menu() and main.around.showing == "morning", "Esc opens the menu over it, so there's a way out")
	main.around.press_esc()
	await tree.process_frame
	t.eq(main.around.showing, "morning", "and the card's still there after")
	land.request("Jo", "start_day", {})
	_hear(land)
	await tree.process_frame
	t.eq(main.around.showing, "", "a friend started it, so it's gone")
	for frame in 3:
		await tree.process_frame
	t.eq(main.around.showing, "", "and stays gone")
	# The next morning, the report waits the same way.
	land.end_day()
	_hear(land)
	await tree.process_frame
	t.eq(main.around.showing, "morning", "the next morning waits too")
	# With no window the words are huge, so the card's in its short form.
	t.ok(_words(main.around.screen).any(func(words): return words in ["Start day", "Start day, Autumn 2"]), "for day 2")
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
