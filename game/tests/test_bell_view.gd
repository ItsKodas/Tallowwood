extends RefCounted

# The service bell as it's seen and used: the outline facing out of a serving window, where to queue and serve shown on the
# ground, and clicking a bell to serve, at the bell or at the counter it's on.

const SAM := "Sam"
# A room from (23, 8) to (25, 9), with a serving window in its south wall at (24, 10).
const HATCH := Vector2i(49, 20)
const ON_LEDGE := Vector3(24.5, 1.05, 10.0)
# Where everyone started when the land was smaller, cleared round so the room is.
const START := Plot.START + preload("res://tests/helper.gd").PLAYS_AT


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, START)
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(START) < 12.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	for x in range(23, 26):
		for y in [8, 9]:
			land.change({"do": "piece", "at": Edges.of_cell(Vector2i(x, y)), "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	land.change({"do": "piece", "at": HATCH, "piece": {"what": "serving_window", "drew": SAM, "built": SAM}})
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
	main._on_joined(START, 0.0)
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _stand(land: Homestead, main: Main, spot: Vector2) -> void:
	land.stand(SAM, spot)
	main.folks.spot = spot


func _bells(land: Homestead) -> Array:
	return land.state.builds.keys().filter(func(id: int) -> bool: return land.state.builds[id].what == "bell")


func test_set_down_in_a_serving_window_facing_out(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_stand(land, main, Vector2(24.5, 11.5))
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, "bell", 1)
	land.set_person(SAM, {"bar": bar})
	_tell(land)
	main.hands.pick_slot(0)
	await tree.process_frame
	main._pointer = main.screen.on_screen(ON_LEDGE)
	main.hands.step(0.016, main._pointer, true)
	t.eq(main.hands._to.get("ledge"), HATCH, "on the ledge: %s" % main.hands._to)
	t.eq(main.hands._to.get("angle"), 180, "the outline faces out, south, though it isn't turned")
	t.eq(main._what_now()[0], {"words": "Click to set it down"}, "")
	main.hands.press(true)
	main.hands.step(0.016, main._pointer, true)
	main.hands.press(false)
	main.hands.step(0.016, main._pointer, true)
	_tell(land)
	var bells := _bells(land)
	t.eq(bells.size(), 1, "set down")
	if bells.size() == 1:
		var bell: Dictionary = land.state.builds[bells[0]]
		t.eq([bell.ledge, bell.angle], [HATCH, 180], "")
		t.near(main._builds._drawn[bells[0]].node.position.y, 1.05, "drawn on the ledge")
		var tiles := SideMarks.tiles_for(bell, land.in_the_way())
		t.eq(tiles.get(Vector2i(24, 10)), SideMarks.COLORS[Things.ANYONE], "the queue outside, green: %s" % tiles)
		t.eq(tiles.get(Vector2i(24, 9)), SideMarks.COLORS[Things.US], "and whoever serves inside, blue")
	await _end(tree, main, started[2])


func test_clicking_a_bell_serves(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Dishes.faced(land.state, Tops.riding("bell", {"ledge": HATCH}, 0)).merged({"left": 0, "by": SAM})})
	land.change({"do": "build", "id": id + 1, "build": {"what": "menu_board", "cell": Vector2i(26, 11), "turn": 0, "left": 0, "by": SAM, "menu": ["garden_salad"], "is_open": true}})
	land.set_build(id, {"ticket": {"id": 123, "dish": "garden_salad"}})
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
	_tell(land)
	await tree.process_frame
	_stand(land, main, Vector2(24.5, 11.5))
	t.eq(main._what_now()[0], {"words": "Stand behind it to serve"}, "from the queue's side")
	_stand(land, main, Vector2(24.5, 9.4))
	t.eq(main.hands.usable(), id, "")
	t.eq(main._what_now(), [{"key": "F"}, {"words": "Serve the garden salad"}], "")
	var money: int = land.state.money
	main.open_build(id)
	_tell(land)
	t.eq(land.state.money, money + 8, "served")
	t.eq(land.state.builds[id].get("ticket"), null, "")
	# A bell on a counter is the counter.
	var counter: int = land.state.next_id
	land.change({"do": "build", "id": counter, "build": {"what": "counter", "cell": Vector2i(28, 12), "turn": 0, "left": 0, "by": SAM}})
	var on_it: int = land.state.next_id
	land.change({"do": "build", "id": on_it, "build": Tops.riding("bell", {"on": counter, "at": Vector2(28.5, 12.5)}, 0).merged({"left": 0, "by": SAM})})
	land.set_build(counter, {"ticket": {"id": 124, "dish": "garden_salad"}})
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
	_tell(land)
	_stand(land, main, Dishes.behind(land.state, land.state.builds[counter]))
	main.open_build(on_it)
	_tell(land)
	t.eq(land.state.money, money + 16, "served at the counter")
	await _end(tree, main, started[2])


# A goods buyer's ticket: the hint offers to serve what they picked up, with no plate in hand, and the ticket over the bell
# draws.
func test_a_goods_ticket_needs_no_plate(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Dishes.faced(land.state, Tops.riding("bell", {"ledge": HATCH}, 0)).merged({"left": 0, "by": SAM})})
	land.set_build(id, {"ticket": {"id": 125, "item": "wood", "many": 4}, "waiting": 1})
	land.state.people[SAM].plates = []
	_tell(land)
	await tree.process_frame
	_stand(land, main, Vector2(24.5, 9.4))
	t.eq(main._what_now(), [{"key": "F"}, {"words": "Serve 4 wood"}], "")
	for frame in 3:
		await tree.process_frame
	await _end(tree, main, started[2])


func test_small_and_brass(t):
	var box := BuildLook.mesh("bell", 0).get_aabb()
	t.ok(box.size.y < 0.3 and box.size.x <= 0.31 and box.size.z <= 0.31, "small: %s" % box)
	t.ok(box.size.y > 0.15, "but big enough to see")
	t.ok(Icons.texture("bell") != null, "an icon for it in hand")



# Standing behind a bell on a crate, a prep table or a picnic table, with the plate it wants: the hint and F are for the bell,
# not the crate, the cooking or a seat.
func test_behind_a_bell_on_a_top(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	for cell in land.state.wild.keys():
		if Rect2i(27, 7, 18, 9).has_point(cell):
			land.change({"do": "wild", "cell": cell, "what": ""})
	# Each with its own board, nearer its front than the others'.
	var tops := [["crate", Vector2i(30, 12), Vector2(30.5, 12.5), Vector2i(29, 10)],
		["prep_table", Vector2i(34, 12), Vector2(35.0, 12.5), Vector2i(36, 10)],
		["picnic_table", Vector2i(39, 11), Vector2(40.0, 12.0), Vector2i(42, 9)]]
	var bells := []
	for one in tops:
		var top: int = land.state.next_id
		land.change({"do": "build", "id": top, "build": {"what": one[0], "cell": one[1], "turn": 0, "left": 0, "by": SAM}.merged({"slots": Bag.empty(4)} if one[0] == "crate" else {})})
		var bell: int = land.state.next_id
		land.change({"do": "build", "id": bell, "build": Tops.riding("bell", {"on": top, "at": one[2]}, 0).merged({"left": 0, "by": SAM})})
		land.change({"do": "build", "id": bell + 1, "build": {"what": "menu_board", "cell": one[3], "turn": 0, "left": 0, "by": SAM, "menu": ["garden_salad"], "is_open": true}})
		land.set_build(bell, {"ticket": {"id": 300 + bell, "dish": "garden_salad"}})
		bells.append(bell)
	# Something to put in the crate, so F would store it if the crate came first.
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, "lettuces", 3)
	land.set_person(SAM, {"bar": bar})
	_tell(land)
	await tree.process_frame
	for i in tops.size():
		var bell: int = bells[i]
		t.eq(Dishes.why_counter_closed(land.state, bell), "", "%s: open" % tops[i][0])
		land.state.people[SAM].plates = Plates.of(["garden_salad"])
		_stand(land, main, Dishes.behind(land.state, land.state.builds[bell]))
		main.folks.facing = -PI / 2.0
		t.eq([main.hands.usable(), main.hands.seat_beside()], [bell, 0], "%s: the bell, not the top" % tops[i][0])
		t.eq(main._what_now(), [{"key": "F"}, {"words": "Serve the garden salad"}], tops[i][0])
		var money: int = land.state.money
		var f := InputEventKey.new()
		f.physical_keycode = KEY_F
		f.pressed = true
		main._hear_key(f)
		_tell(land)
		t.eq(land.state.money, money + 8, "%s: F serves" % tops[i][0])
		t.eq(bar_lettuces(land), 3, "and nothing went in the crate")
		main.close_panel()
	await _end(tree, main, started[2])


func bar_lettuces(land: Homestead) -> int:
	return Bag.count(land.state.people[SAM].bar, "lettuces")


func test_ring_marks_hide_in_build_mode_and_behind_a_panel(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	main._highway.rings = {7: ["garden_salad", 30.0, 90.0]}
	t.eq(main._overlay.ring_marks(), [{"id": 7, "icon": "garden_salad", "share": 30.0 / 90.0, "is_ticketed": false}], "shown")
	main.build_mode.is_on = true
	t.eq(main._overlay.ring_marks(), [], "not in build mode")
	main.build_mode.is_on = false
	main.panel = ChunkyPanel.new([])
	t.eq(main._overlay.ring_marks(), [], "not with a panel open")
	main.panel.free()
	main.panel = null
	await _end(tree, main, started[2])


# While the place is closed, a counter with people queued still serves them, so hovering it from the front says so; only an
# idle one says why it's shut.
func test_a_closed_place_still_says_to_serve_whoever_queues(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Dishes.faced(land.state, Tops.riding("bell", {"ledge": HATCH}, 0)).merged({"left": 0, "by": SAM})})
	land.change({"do": "build", "id": id + 1, "build": {"what": "menu_board", "cell": Vector2i(26, 11), "turn": 0, "left": 0, "by": SAM, "menu": ["garden_salad"], "is_open": true}})
	land.state.is_closed = true
	_tell(land)
	await tree.process_frame
	_stand(land, main, Vector2(24.5, 11.5))
	t.eq(main._what_now()[0], {"words": Dishes.SWITCHED_OFF}, "closed and nobody waiting")
	land.set_build(id, {"waiting": 2})
	t.eq(main._what_now()[0], {"words": "Stand behind it to serve"}, "closed with two queued")
	land.set_build(id, {"waiting": 0, "ticket": {"id": 123, "dish": "garden_salad"}})
	t.eq(main._what_now()[0], {"words": "Stand behind it to serve"}, "closed with a ticket out")
	await _end(tree, main, started[2])


# F at the road sign opens Y on the Sign tab, and the hint says all of that.
func test_the_signs_hint_says_what_f_does(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "sign", "cell": Vector2i(26, 11), "turn": 0, "left": 0, "by": SAM}})
	_tell(land)
	await tree.process_frame
	_stand(land, main, Vector2(26.5, 12.8))
	main.folks.facing = -PI / 2.0
	t.eq(main.hands.usable(), id, "")
	t.eq(main._what_now()[1], {"words": "Pick what it promotes"}, "")
	await _end(tree, main, started[2])
