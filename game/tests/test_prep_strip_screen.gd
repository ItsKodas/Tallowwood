extends RefCounted

# The prep strip in the whole scene as it's played: where it sits, walking off, and being seen chopping.

const SAM := "Sam"
const START := Plot.START + preload("res://tests/helper.gd").PLAYS_AT


func _put(land: Homestead, what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}})
	if Things.BUILDS[what].has("slots"):
		land.set_build(id, {"slots": Bag.empty(Things.BUILDS[what].slots)})
	return id


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	var bar := Bag.empty(Things.BAR)
	for item in ["lettuces", "tomatoes", "radishes"]:
		Bag.put(bar, item, 4)
	land.set_person(SAM, {"bar": bar})
	var table := _put(land, "prep_table", Vector2i(START.floor()) + Vector2i(1, 0))
	_put(land, "fridge", Vector2i(START.floor()) + Vector2i(1, 1))
	land.take_changes()
	var was := [Session.state, Session.me, Session.world, Session.folder]
	Session.folder = "user://prep_tests/"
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
	main._on_joined(START, 0.0)
	await tree.process_frame
	return [land, main, was, table]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	Session.folder = was[3]


func test_the_strip_sits_along_the_bottom(t):
	var tree: SceneTree = Engine.get_main_loop()
	var got := await _start(tree)
	var main: Main = got[1]
	tree.root.size = Vector2i(1280, 720)
	main.open_build(got[3])
	await tree.process_frame
	await tree.process_frame
	t.ok(main.panel is PrepStrip, "it's the strip")
	if main.panel is PrepStrip:
		var bottom: float = main.panel.position.y + main.panel.size.y
		t.ok(bottom <= main.hud.top_of_bar() and bottom >= main.hud.top_of_bar() - 40.0, "just above the hotbar: %s, %s" % [bottom, main.hud.top_of_bar()])
		t.ok(absf(main.panel.position.x + main.panel.size.x * 0.5 - main.size.x * 0.5) <= 2.0, "in the middle")
		t.ok(main.panel.position.y > main.size.y * 0.5, "in the bottom half: %s of %s" % [main.panel.size, main.size])
	await _end(tree, main, got[2])


func test_walking_off_closes_the_strip_quietly(t):
	var tree: SceneTree = Engine.get_main_loop()
	var got := await _start(tree)
	var main: Main = got[1]
	main.open_build(got[3])
	await tree.process_frame
	main.panel.pick("garden_salad")
	t.ok(Session.state.prepping.has(SAM), "making some")
	main.folks.spot = START + Vector2(0.0, 4.0)
	await tree.process_frame
	await tree.process_frame
	t.eq(main.panel, null, "the strip's gone")
	t.eq(Session.state.prepping, {}, "and it said so itself, before the host could say I walked away")
	await _end(tree, main, got[2])


func test_im_seen_chopping(t):
	var tree: SceneTree = Engine.get_main_loop()
	var got := await _start(tree)
	var main: Main = got[1]
	main.open_build(got[3])
	await tree.process_frame
	await tree.process_frame
	t.ok(Session._places.get(SAM, {}).get("work", "") != "knife", "not before I start")
	main.panel.pick("garden_salad")
	await tree.process_frame
	await tree.process_frame
	t.eq(Session._places.get(SAM, {}).get("work", ""), "knife", "chopping while I make it")
	main.panel.stop()
	await tree.process_frame
	await tree.process_frame
	t.ok(Session._places.get(SAM, {}).get("work", "") != "knife", "and not after")
	await _end(tree, main, got[2])
