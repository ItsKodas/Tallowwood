extends RefCounted

# Radios on tabletops and window ledges, as they're seen and pointed at: the outline on the top, the height they're drawn
# at, a top taking a radio before what the table's for, and pointing at a radio that rides.

const SAM := "Sam"
const TABLE := Vector2i(22, 6)
# The serving window, a timber window and a timber glass window, side by side along one wall at z 9.
const W := Vector2i(47, 18)
const W2 := Vector2i(49, 18)
const W3 := Vector2i(51, 18)
# On the top of the picnic table, and on the serving window's ledge.
const ON_TOP := Vector3(23.5, 0.75, 7.0)
const ON_LEDGE := Vector3(23.5, 1.05, 9.0)
# Where everyone started when the land was smaller, cleared round so the tiles here mean what they did.
const START := Plot.START + preload("res://tests/helper.gd").PLAYS_AT


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, START)
	land.traffic._until_next = [1e9, 1e9]
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(START) < 10.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	var table := _put(land, "picnic_table", TABLE)
	for x in range(23, 26):
		for y in [8, 9]:
			_piece(land, Edges.of_cell(Vector2i(x, y)), "timber_floor")
	_piece(land, W, "serving_window")
	_piece(land, W2, "timber_window")
	_piece(land, W3, "timber_glass_window")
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
	return [land, main, was, table]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _put(land: Homestead, what: String, cell: Vector2i, left := 0) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": left, "by": SAM}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build})
	return id


func _piece(land: Homestead, at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# A finished radio on a top ({on, at}) or a ledge ({ledge}).
func _rider(land: Homestead, top: Dictionary, angle := 0) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Tops.riding("wireless", top, angle).merged({"left": 0, "by": SAM}).merged(RadioDial.fields({}))})
	_tell(land)
	return id


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _hold(land: Homestead, item: String) -> void:
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, item, 1)
	land.set_person(SAM, {"bar": bar})
	_tell(land)


func _stand(land: Homestead, main: Main, spot: Vector2) -> void:
	land.stand(SAM, spot)
	main.folks.spot = spot


func _click(main: Main, spot: Vector3) -> void:
	main._pointer = main.screen.on_screen(spot)
	main.hands.press(true)
	main.hands.step(0.016, main._pointer, true)
	main.hands.press(false)
	main.hands.step(0.016, main._pointer, true)


func _hover(main: Main, spot: Vector3) -> void:
	main._pointer = main.screen.on_screen(spot)
	main.hands.step(0.016, main._pointer, true)


func _middle_of(part: MeshInstance3D) -> Vector3:
	return (part.global_transform * part.get_aabb()).get_center()


func _top_of(part: MeshInstance3D) -> Vector3:
	var box := part.global_transform * part.get_aabb()
	return Vector3(box.get_center().x, box.end.y, box.get_center().z)


func _line(spot: Vector3) -> Array:
	return [spot + Iso.camera_basis().z * 20.0, -Iso.camera_basis().z]


func _radios(land: Homestead) -> Array:
	return land.state.builds.keys().filter(func(id: int) -> bool: return land.state.builds[id].what == "wireless")


func _turn_camera(tree: SceneTree, main: Main, by: int) -> void:
	main.turn_camera(by)
	for frame in 900:
		await tree.process_frame
		if not main._is_turning:
			return


func test_top_at(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var state := land.state
	var T: int = started[3]
	var top := Tops.top_at(state, _line(ON_TOP)[0], _line(ON_TOP)[1])
	t.eq(top.get("on"), T, "the picnic table's top: %s" % top)
	t.ok(top.get("at", Vector2.INF).distance_to(Vector2(23.5, 7.0)) < 0.01, "where the line meets the top, not the ground: %s" % top)
	t.eq(Tops.top_at(state, _line(Vector3(25.5, 0.0, 7.0))[0], _line(Vector3(25.5, 0.0, 7.0))[1]), {}, "the ground beside it")
	state.builds[T].left = 1
	t.eq(Tops.top_at(state, _line(ON_TOP)[0], _line(ON_TOP)[1]), {}, "not while it's going up")
	state.builds[T].left = 0
	var ledge := Tops.top_at(state, _line(ON_LEDGE)[0], _line(ON_LEDGE)[1])
	t.eq(ledge.get("ledge"), W, "the serving window's ledge: %s" % ledge)
	t.ok(not ledge.has("on"), "")
	var timber := Tops.top_at(state, _line(Vector3(24.5, 0.755, 9.1))[0], _line(Vector3(24.5, 0.755, 9.1))[1])
	t.eq(timber.get("ledge"), W2, "a timber window's ledge, a little off its middle: %s" % timber)
	t.eq(Tops.top_at(state, _line(Vector3(25.5, 0.755, 9.0))[0], _line(Vector3(25.5, 0.755, 9.0))[1]), {}, "glass has no ledge")
	t.eq(Tops.top_at(state, _line(Vector3(23.5, 0.755, 9.0))[0], _line(Vector3(23.5, 0.755, 9.0))[1]), {}, "below the serving window's ledge is wall")
	# A shallow line down the table and on to a crate: the table's top is met first.
	var crate := _put(land, "crate", Vector2i(23, 8))
	var towards := Vector3(0.0, -0.19 / 1.2, 1.0).normalized()
	var from := Vector3(23.5, 0.75, 7.0) - towards * 2.0
	t.eq(Tops.top_at(state, from, towards).get("on"), T, "the nearer of two tops")
	t.eq(Tops.top_at(state, from + Vector3(0.0, 0.0, 0.6), towards).get("on"), crate, "past the table's top, the crate's")
	t.eq(Tops.top_at(state, from + Vector3(0.0, 0.0, 0.6), -towards), {}, "nothing behind where the line starts")
	# A line so shallow that it meets T's top more than BUILD_REACH + 2 from where it comes down to the ground.
	var shallow := Vector3(1.0, -0.07, 0.0).normalized()
	var near_ground := Vector3(1.0, -0.1, 0.0).normalized()
	t.ok(0.75 / 0.07 > Homestead.BUILD_REACH + 2.0 and 0.75 / 0.1 < Homestead.BUILD_REACH + 2.0, "")
	t.eq(Tops.top_at(state, ON_TOP - near_ground * 2.0, near_ground).get("on"), T, "comes down within reach of it")
	t.eq(Tops.top_at(state, ON_TOP - shallow * 2.0, shallow), {}, "comes down too far from it")
	await _end(tree, started[1], started[2])


func test_real_only(t):
	t.eq(Tops.real_only("wireless"), "Needs 4 planks and 1 pane of glass, or a radio in your hands.", "")


func test_outline_on_a_tabletop(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var T: int = started[3]
	# Review Focus 1: with the camera turned, the outline is still where the mouse is on the top.
	var spots := [ON_TOP, Vector3(22.5, 0.75, 7.1), Vector3(23.0, 0.75, 6.9)]
	for turned in 3:
		var spot: Vector3 = spots[turned]
		_hold(land, "wireless")
		main.hands.pick_slot(0)
		await tree.process_frame
		_hover(main, spot)
		var at := Vector2(spot.x, spot.z)
		t.eq(main.hands._to.get("on"), T, "turn %d: on the table: %s" % [Iso.turn, main.hands._to])
		t.ok(main.hands._to.get("at", Vector2.INF).distance_to(at) < 0.06, "turn %d: under the mouse: %s" % [Iso.turn, main.hands._to])
		t.ok(main.hands._ghost.visible, "")
		t.near(main.hands._ghost.position.y, 0.79, "turn %d: on the top" % Iso.turn)
		t.near(main.hands._mark.position.y, 0.75, "the mark too")
		t.ok(Vector2(main.hands._ghost.position.x, main.hands._ghost.position.z).distance_to(at) < 0.06, "drawn under the mouse")
		t.eq(main.hands._ghost_paint.get_shader_parameter("tint"), Color.WHITE, "")
		t.eq(main._what_now()[0], {"words": "Click to set it down"}, "")
		var before := _radios(land)
		_click(main, spot)
		_tell(land)
		var made := _radios(land).filter(func(id: int) -> bool: return not id in before)
		t.eq(made.size(), 1, "turn %d: set down" % Iso.turn)
		if made.size() == 1:
			var radio: Dictionary = land.state.builds[made[0]]
			t.eq(radio.get("on"), T, "on the table")
			t.near(main._builds._drawn[made[0]].node.position.y, 0.75, "drawn on the top")
			land.change({"do": "build", "id": made[0], "build": null})
			_tell(land)
		t.eq(Session.my_bar()[0], null, "out of my hands")
		if turned < 2:
			await _turn_camera(tree, main, 1)
			t.eq(Iso.turn, turned + 1, "")
	await _turn_camera(tree, main, -2)
	t.eq(Iso.turn, 0, "turned back")
	# On a timber window's ledge, a little off its middle: in the middle of the piece, lined up with the wall.
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	_hover(main, Vector3(24.3, 0.755, 9.05))
	t.eq(main.hands._to.get("ledge"), W2, "on the ledge: %s" % main.hands._to)
	t.eq([main.hands._to.get("at"), main.hands._to.get("angle")], [Vector2(24.5, 9.0), 0], "")
	t.near(main.hands._ghost.position.y, 0.795, "")
	_click(main, Vector3(24.3, 0.755, 9.05))
	_tell(land)
	var on_ledge := _radios(land).filter(func(id: int) -> bool: return land.state.builds[id].get("ledge") == W2)
	t.eq(on_ledge.size(), 1, "set down on the ledge")
	if on_ledge.size() == 1:
		t.near(main._builds._drawn[on_ledge[0]].node.position.y, 0.755, "")
	await _end(tree, main, started[2])


func test_a_plan_never_goes_on_a_top(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	t.ok(not Homestead.can_afford(land.state, SAM, START, "wireless"), "nothing to build one with")
	main.hands.start_placing("wireless")
	await tree.process_frame
	_hover(main, ON_TOP)
	t.eq(main.hands._to.get("on"), started[3], "over the table")
	t.ok(not main.hands.would_plan(), "")
	t.eq(main.hands.why_not(), Tops.real_only("wireless"), "")
	t.eq(main._what_now()[0], {"words": Tops.real_only("wireless")}, "")
	t.eq(main.hands._ghost_paint.get_shader_parameter("tint"), Hands.MARK_OFF, "red")
	_click(main, ON_TOP)
	_tell(land)
	t.eq([land.state.wanted.size(), _radios(land).size()], [0, 0], "no plan and no radio")
	_hover(main, Vector3(25.5, 0.0, 6.5))
	t.ok(not Tops.rides(main.hands._to), "on the ground beside it")
	t.ok(main.hands.would_plan(), "a plan, as ever")
	main.hands.stop()
	await _end(tree, main, started[2])


func test_crate_top_takes_a_radio(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var crate := _put(land, "crate", Vector2i(23, 5))
	_tell(land)
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	var top := _top_of(main._builds._drawn[crate].shape)
	_hover(main, top)
	t.ok(main.hands._ghost.visible, "the outline over the crate")
	t.eq(main.hands._to.get("on"), crate, "on its top")
	_click(main, top)
	_tell(land)
	var made := _radios(land)
	t.eq(made.size(), 1, "set down")
	if made.size() == 1:
		t.eq(land.state.builds[made[0]].get("on"), crate, "")
	t.eq(Session.my_bar()[0], null, "out of my hands")
	t.eq(main.panel, null, "the crate didn't open")
	# Holding a radio over another radio on a top, it's that radio's.
	_hold(land, "wireless")
	await tree.process_frame
	if made.size() == 1:
		_click(main, _middle_of(main._builds._drawn[made[0]].shape))
		t.ok(main.panel is RadioPanel, "the radio on the crate opened")
		t.eq(_radios(land).size(), 1, "and nothing was set down")
		main.close_panel()
		# A move planned from the crate to the table.
		main.hands.start_moving(made[0])
		_hover(main, Vector3(22.6, 0.75, 7.0))
		t.eq(main.hands._to.get("on"), started[3], "over the table's top: %s" % main.hands._to)
		t.near(main.hands._ghost.position.y, 0.79, "")
		_click(main, Vector3(22.6, 0.75, 7.0))
		_tell(land)
		var to: Dictionary = land.state.moves.values()[0].to if land.state.moves.size() == 1 else {}
		t.eq(to.get("on"), started[3], "planned onto the table: %s" % [land.state.moves])
		t.ok(to.get("at", Vector2.INF).distance_to(Vector2(22.6, 7.0)) < 0.06, "where the mouse was")
	await _end(tree, main, started[2])


func test_pointing_at_a_radio_on_a_table(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var radio := _rider(land, {"on": started[3], "at": Vector2(23.5, 7.0)}, 30)
	await tree.process_frame
	_click(main, _middle_of(main._builds._drawn[radio].shape))
	_tell(land)
	t.ok(main.panel is RadioPanel and main.panel.id == radio, "its panel, not a seat at the table")
	t.eq(land.state.people[SAM].seat, {}, "")
	# With no view to go by, only the ground under the pointer, the radio still comes before its table.
	main.hands.line_of = func(_pointer: Vector2) -> Array: return []
	main.hands.ground_under = func(_pointer: Vector2) -> Vector2: return Vector2(23.5, 7.0)
	t.eq(main.hands._build_at_pointer(func(_build: Dictionary) -> bool: return true), radio, "the radio, not the table")
	await _end(tree, main, started[2])


func test_carried_and_drawn_at_height(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var T: int = started[3]
	var radio := _rider(land, {"on": T, "at": Vector2(23.5, 7.0)}, 30)
	await tree.process_frame
	t.near(main._builds._drawn[radio].node.position.y, 0.75, "")
	t.eq(land.request(SAM, "move", {"id": T, "cell": Vector2i(19, 6), "turn": 1}), "", "")
	_tell(land)
	var node: Node3D = main._builds._drawn[radio].node
	t.ok(Vector2(node.position.x, node.position.z).is_equal_approx(land.state.builds[radio].at), "drawn where it went")
	t.ok(Vector2(node.position.x, node.position.z).distance_to(Vector2(23.5, 7.0)) > 1.0, "it went")
	t.near(node.position.y, 0.75, "")
	# On the serving window's ledge, reached from either side.
	var on_ledge := _rider(land, {"ledge": W})
	await tree.process_frame
	t.near(main._builds._drawn[on_ledge].node.position.y, 1.05, "")
	for spot in [Vector2(23.5, 9.6), Vector2(23.5, 8.4)]:
		_stand(land, main, spot)
		main.close_panel()
		await tree.process_frame
		_click(main, _middle_of(main._builds._drawn[on_ledge].shape))
		t.ok(main.panel is RadioPanel and main.panel.id == on_ledge, "from %s, its panel" % spot)
	main.close_panel()
	# Someone joining midway, with the radio's id lower than its table's.
	var table: Dictionary = land.state.builds[T].duplicate(true)
	var rider: Dictionary = land.state.builds[radio].duplicate(true)
	rider.on = 2
	land.state.builds.clear()
	land.state.builds[1] = rider
	land.state.builds[2] = table
	main._builds.show_all(land.state.builds)
	t.near(main._builds._drawn[1].node.position.y, 0.75, "drawn on its table whatever order they come in")
	await _end(tree, main, started[2])


func _roof(land: Homestead, main: Main, cells: Array) -> void:
	land.state.roofs.clear()
	for cell: Vector2i in cells:
		land.state.roofs[cell] = {"what": "hip", "of": "planks", "turn": 0, "by": SAM}
	main._houses.change()


# Under a roof, seen from outside, a table's top can't be pointed at, so the outline stays on the ground.
func test_no_top_under_a_roof(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	_roof(land, main, [Vector2i(22, 6), Vector2i(23, 6), Vector2i(22, 7), Vector2i(23, 7)])
	await tree.process_frame
	t.ok(main._houses.inside.is_empty() and not main._houses.can_point_at(Vector2i(23, 7)), "outside, under the roof")
	_hover(main, ON_TOP)
	t.ok(not Tops.rides(main.hands._to), "on the ground: %s" % main.hands._to)
	t.near(main.hands._ghost.position.y, 0.04, "")
	_roof(land, main, [])
	await tree.process_frame
	_hover(main, ON_TOP)
	t.eq(main.hands._to.get("on"), started[3], "on the top once the roof's off")
	await _end(tree, main, started[2])


# A radio on a ledge is pointed at as its wall is: hidden when the roof hides the wall, whichever cell its middle is in.
func test_pointing_at_a_ledge_under_a_roof(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var radio := _rider(land, {"ledge": W})
	_stand(land, main, Vector2(23.5, 7.4))
	await tree.process_frame
	# Its middle is on the edge, in cell (23, 9) by its floor, so the cell alone would say the other thing each time.
	for roofed: Vector2i in [Vector2i(23, 8), Vector2i(23, 9)]:
		_roof(land, main, [roofed])
		await tree.process_frame
		var can := main._houses.can_point_at_wall(W)
		t.eq(can, roofed == Vector2i(23, 9), "the roof on %s %s the wall" % [roofed, "shows" if can else "hides"])
		t.ok(main._houses.can_point_at(Vector2i(23, 9)) != can, "the cell's answer is the other one")
		t.eq(main.hands._can_point_at(land.state.builds[radio]), can, "the ledge radio goes by its wall")
		main.close_panel()
		_click(main, _middle_of(main._builds._drawn[radio].shape))
		t.eq(main.panel is RadioPanel, can, "a click opens it only when it can be pointed at")
	_roof(land, main, [])
	await _end(tree, main, started[2])


# From the build menu with what it takes, a radio goes up on a top like anywhere else.
func test_building_one_on_a_top(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, "planks", 4)
	Bag.put(bar, "glass", 1)
	land.set_person(SAM, {"bar": bar})
	_tell(land)
	main.hands.start_placing("wireless")
	await tree.process_frame
	_hover(main, ON_TOP)
	t.eq([main.hands._to.get("on"), main.hands.why_not(), main.hands.would_plan()], [started[3], "", false], "")
	_click(main, ON_TOP)
	_tell(land)
	var made := _radios(land)
	t.eq(made.size(), 1, "placed")
	if made.size() == 1:
		var radio: Dictionary = land.state.builds[made[0]]
		t.eq([radio.get("on"), radio.left > 0], [started[3], true], "on the table, still to go up: %s" % radio)
		t.near(main._builds._drawn[made[0]].node.position.y, 0.75, "drawn on the top")
	t.eq(land.state.wanted.size(), 0, "not a plan")
	await _end(tree, main, started[2])
