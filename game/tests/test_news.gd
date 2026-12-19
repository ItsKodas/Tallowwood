extends "res://tests/helper.gd"

# Alerts over the hotbar.


func test_bounces_up_and_settles(t):
	t.ok(News.bounce(0.0) > 20.0, "it comes from below")
	t.ok(range(40).any(func(i): return News.bounce(i * 0.02) < -4.0), "goes over")
	t.ok(absf(News.bounce(1.2)) < 0.5, "and settles")
	t.eq([News.flash(0.0), News.flash(News.FLASH_SECONDS)], [1.0, 0.0], "")


func test_said_again(t):
	var news := News.new()
	news.say("No room", 2.5)
	news._process(1.0)
	news.say("Someone is here")
	news.say("No room", 2.5)
	t.eq([news.showing(), news._lines[0].age], [["No room", "Someone is here"], 0.0], "once, and it bounces again")
	for i in 20:
		news.say("Struggling", 0.3)
		news._process(0.05)
	t.ok(news._lines[-1].age > 0.9, "what's still going on only bounces once")
	for i in 100:
		news._process(0.1)
	t.eq(news.showing(), [], "")
	news.free()


# The phone stands in the middle, so news goes beside it rather than over its Close button.
func test_beside_the_phone(t):
	# The smallest real window, with a unit to each pixel, so words are as big as they would be.
	var root: Window = Engine.get_main_loop().root
	var was := [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	var news := News.new()
	news.set_anchors_preset(Control.PRESET_TOP_LEFT)
	news.size = Vector2(UiSize.LEAST_ROOM)
	news.beside = 730.0
	news.say("Hollow Hill: Rocks are on the way, and here's a good deal more to say so it wraps.")
	var box := news._size_of(news._lines[0])
	var left := news.left_of(box)
	t.ok(left >= 730.0 + News.MARGIN, "right of the phone: %s" % left)
	t.ok(left + box.x <= news.size.x - News.MARGIN, "and still on the screen: %s" % (left + box.x))
	news.beside = 0.0
	t.eq(news.left_of(box), ((news.size.x - box.x) / 2.0), "in the middle with no phone")
	news.free()
	root.size = was[0]
	root.content_scale_size = was[1]


# An open panel covers them, rather than them going over what it shows. A notice still goes over everything.
func test_under_open_panels(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	main.open_crafting()
	await tree.process_frame
	var news := main.around.news
	news.say("Someone is here")
	t.eq(news.get_parent(), main, "beside the panels")
	t.ok(news.get_index() < main.panel.get_index(), "under the crafting panel: %d, %d" % [news.get_index(), main.panel.get_index()])
	t.ok(news.get_index() > main.hud.get_index(), "over the hotbar still")
	t.ok(news.is_visible_in_tree() and news.showing() == ["Someone is here"], "and still said")
	main.close_panel()
	await _end(tree, main, started[2])


# The sideways phone fills most of the window, so news goes over the middle at its usual width, not in a sliver beside it.
func test_full_width_over_the_sideways_phone(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var news := main.around.news
	news.say("Hollow Hill: Rocks are on the way, and here's a good deal more to say so it wraps.")
	news.beside = 0.0
	var usual := news._size_of(news._lines[0])
	main.toggle_phone(PhonePanel.HOME)
	for frame in 3:
		await tree.process_frame
	t.ok(news.beside > 0.0, "beside the upright phone, as before: %s" % news.beside)
	main.panel.phone.show_app(PhonePanel.STORAGE)
	for frame in 3:
		await tree.process_frame
	t.ok(main.panel.phone.is_sideways, "")
	t.eq(news.beside, 0.0, "not beside the sideways phone")
	var box := news._size_of(news._lines[0])
	t.eq(box, usual, "its usual width")
	t.eq(news.left_of(box), (news.size.x - box.x) / 2.0, "in the middle")
	main.close_panel()
	await _end(tree, main, started[2])


func _begin(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}] + Bag.empty(Things.BAR - 2), "pack": [{"item": "gravel", "count": 3}, {"item": "day_pack", "count": 1}] + Bag.empty(6)})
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
	main.get_window().size = Vector2i(1280, 720)
	await tree.process_frame
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func test_goes_with_an_around_never_shown(t):
	var main: Main = load("res://view/main.tscn").instantiate()
	var music := Music.new()
	var sounds := Sounds.new()
	var radio := RadioVolume.new()
	var night := NightBrightness.new()
	var around := Around.new(main, music, sounds, radio, night)
	var news := around.news
	around.free()
	t.ok(not is_instance_valid(news), "")
	for each in [music, sounds, radio, night, main]:
		each.free()
